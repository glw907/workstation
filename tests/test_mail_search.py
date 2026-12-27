"""Tests for mail-search, the search over a local copy of Geoff's mailbox.

mbsync and notmuch are stubs on PATH, so nothing reaches the mail server or a real index.
"""

import importlib.machinery
import importlib.util
from email import policy
from email.message import EmailMessage
from email.parser import BytesParser
import io
from pathlib import Path
import zipfile

import pytest

SCRIPT = Path(__file__).resolve().parent.parent / "bin/.local/bin/mail-search"
loader = importlib.machinery.SourceFileLoader("mail_search", str(SCRIPT))
spec = importlib.util.spec_from_loader("mail_search", loader)
ms = importlib.util.module_from_spec(spec)
loader.exec_module(ms)


@pytest.fixture
def stubs(tmp_path, monkeypatch):
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    for name in ("mbsync", "notmuch"):
        stub = bin_dir / name
        stub.write_text(f'#!/bin/sh\necho "{name} $*" >>"{tmp_path}/calls"\nexit ${{{name}_exit:-0}}\n')
        stub.chmod(0o755)
    monkeypatch.setenv("PATH", f"{bin_dir}:/usr/bin:/bin")
    monkeypatch.setattr(ms, "ROOT", tmp_path / "mail")
    return tmp_path / "calls"


def parse(raw):
    return BytesParser(policy=policy.default).parsebytes(raw)


def test_config_only_pulls_and_holds_no_secret():
    lines = ms.MBSYNCRC.splitlines()
    assert "Sync Pull" in lines
    assert "Create Near" in lines
    assert "Expunge Near" in lines
    assert not [x for x in lines if x.startswith("Pass ")]


def test_refresh_runs_once_while_fresh(stubs):
    assert ms.refresh(300)
    assert ms.refresh(300)
    assert stubs.read_text().count("mbsync -q") == 1
    assert ms.ROOT.stat().st_mode & 0o777 == 0o700


def test_failed_pull_reports_and_retries(stubs, monkeypatch):
    monkeypatch.setenv("mbsync_exit", "1")
    assert not ms.refresh(300)
    assert not ms.refresh(300)
    assert stubs.read_text().count("mbsync -q") == 2


def test_first_search_starts_one_background_copy(stubs, monkeypatch, capsys):
    started = []
    monkeypatch.setattr(ms.subprocess, "Popen", lambda *a, **k: started.append((a, k)))
    monkeypatch.setattr(ms.sys, "argv", ["mail-search", "find", "lenovo"])
    with pytest.raises(SystemExit) as stop:
        ms.main()
    assert stop.value.code == ms.FIRST_COPY
    assert started[0][0][0][-1] == "sync" and started[0][1]["start_new_session"]
    assert "nothing was searched" in capsys.readouterr().err
    assert not stubs.exists()
    with open(ms.ROOT / "lock", "w") as lock:
        ms.fcntl.flock(lock, ms.fcntl.LOCK_EX)
        ms.start_first_copy()
    assert len(started) == 1


def test_body_falls_back_to_html_without_markup():
    m = parse(b"Content-Type: text/html\n\n<style>x{}</style><p>HP&nbsp;Envy</p><p>x360</p>")
    assert ms.body(m).split() == ["HP", "Envy", "x360"]


def test_body_survives_an_unknown_charset():
    assert ms.body(parse(b'Content-Type: text/plain; charset="nope"\n\nhello')) == "hello"


def test_control_characters_are_dropped():
    assert ms.printable("a\x1b[31mb\x07") == "a[31mb"


def test_saved_attachment_stays_in_the_folder(tmp_path, monkeypatch, capsys):
    raw = tmp_path / "m"
    raw.write_bytes(
        b'Subject: s\nContent-Type: multipart/mixed; boundary=B\n\n--B\nContent-Type: text/plain\n\nhi\n--B\n'
        b'Content-Type: application/pdf\nContent-Disposition: attachment; filename="../../evil.pdf"\n\nPDF\n--B--\n'
    )
    monkeypatch.setattr(ms, "notmuch", lambda *a: f"{raw}\n")
    out = tmp_path / "out"
    out.mkdir()
    ms.show("x@y", str(out))
    saved = list(out.iterdir())
    assert len(saved) == 1 and saved[0].read_bytes().startswith(b"PDF")
    assert not (tmp_path.parent / "evil.pdf").exists()
    with pytest.raises(FileExistsError):
        ms.show("x@y", str(out))


def docx_message(xml):
    data = io.BytesIO()
    with zipfile.ZipFile(data, "w") as z:
        z.writestr("word/document.xml", xml)
    m = EmailMessage()
    m["From"] = "shop@example.com"
    m.set_content("see attached")
    m.add_attachment(data.getvalue(), maintype="application", subtype="octet-stream", filename="r.docx")
    return m


def test_companion_carries_the_attachment_text_under_the_same_id(tmp_path, monkeypatch):
    raw = tmp_path / "geoff/Records/cur/m"
    raw.parent.mkdir(parents=True)
    raw.write_bytes(docx_message("<w:p>Lenovo</w:p><w:p>A &amp; B</w:p>").as_bytes())
    (tmp_path / "geoff" / ms.TEXT).mkdir()
    monkeypatch.setattr(ms, "ROOT", tmp_path)
    monkeypatch.setattr(ms, "notmuch", lambda *a: f"{raw}\n")
    ms.write_companion("x@y")
    (companion,) = (tmp_path / "geoff" / ms.TEXT).iterdir()
    m = parse(companion.read_bytes())
    assert m["Message-ID"] == "<x@y>"
    assert ms.body(m) == "Lenovo\nA & B"


def test_unreadable_document_gives_no_text():
    m = EmailMessage()
    m.set_content(b"PK junk", maintype="application", subtype="zip", filename="r.docx")
    assert ms.document_text(m) == ""


def test_companion_goes_when_its_message_does(tmp_path, monkeypatch):
    (tmp_path / "geoff/Records/cur").mkdir(parents=True)
    folder = tmp_path / "geoff" / ms.TEXT
    folder.mkdir()
    orphan = folder / "abc"
    orphan.write_text("x")
    monkeypatch.setattr(ms, "ROOT", tmp_path)
    monkeypatch.setattr(ms, "notmuch", lambda *a: "[]" if "--format=json" in a else f"{orphan}\n")
    assert ms.index_attachments()
    assert not orphan.exists()
