"""Tests for claude-chain-stops, run by subprocess on specs written to a temporary folder."""

import subprocess
import sys
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parent.parent / "bin/.local/bin/claude-chain-stops"
REPO = "glw907/workstation"
CLEAR = "Files: `docs/notes.md`"
LISTED = "Files: `docs/notes.md`, `scripts/gate.sh`"


def task(name, *lines):
    return "\n".join([f"### Task: {name}", "", f"Name: {name}", *lines, "", "Prose.", ""])


def run(spec, repo=REPO):
    return subprocess.run([sys.executable, "-I", str(SCRIPT), str(spec), "--repo", repo],
                          capture_output=True, text=True, check=False)


def stops(tmp_path, *tasks, repo=REPO):
    spec = tmp_path / "spec.md"
    spec.write_text("# A spec\n\nStatus: proposed\n\n## Tasks\n\n" + "\n".join(tasks))
    return run(spec, repo)


def tier_of(result):
    """Return the tier the output gives a spec's only task, `only`."""
    assert result.returncode == 0, result.stderr
    if result.stdout:
        assert (result.stdout, result.stderr) == ("only: Ask, then nothing\n", "")
        return "Ask"
    if result.stderr:
        assert result.stderr.startswith("only: unknown")
        return "unknown"
    return "Show"


@pytest.mark.parametrize(("lines", "want"), [
    pytest.param(["Tier: ask", CLEAR], "Ask", id="tier-ask"),
    pytest.param([LISTED], "Ask", id="listed-glob-no-tier"),
    pytest.param(["Files: `scripts/checks/*.sh`"], "Ask", id="wildcard-under-a-listed-glob"),
    pytest.param(["Tier: show", LISTED], "Ask", id="tier-show-listed-glob"),
    pytest.param([CLEAR], "Show", id="clear-files-no-tier"),
    pytest.param(["Tier: show"], "Show", id="tier-show-no-files"),
    pytest.param(["Tier: show", CLEAR], "Show", id="tier-show-clear-files"),
    pytest.param(["Parent: none"], "unknown", id="neither-line"),
    pytest.param(["Files: `bin/**`"], "unknown", id="wide-glob-no-tier"),
    pytest.param(["Tier: show", CLEAR, LISTED], "unknown", id="two-files-lines"),
    pytest.param(["Tier: show", "Files: scripts/gate.sh"], "unknown", id="files-not-in-backticks"),
    pytest.param(["Tier: maybe", CLEAR], "unknown", id="misspelled-tier"),
    pytest.param(["Tier: show", "Tier: ask", CLEAR], "unknown", id="two-tier-lines"),
])
def test_tier(tmp_path, lines, want):
    assert tier_of(stops(tmp_path, task("only", *lines))) == want


def test_repo_with_no_list_is_ask(tmp_path):
    result = stops(tmp_path, task("only", "Tier: show", CLEAR), repo="glw907/initiatives")
    assert tier_of(result) == "Ask"


def test_waiting_tasks_by_parent_and_hold(tmp_path):
    result = stops(tmp_path,
                   task("store", "Tier: ask", "Parent: none"),
                   task("web", "Tier: show", "Parent: store"),
                   task("cli", "Tier: show", "Parent: none", "Hold: web, `store`"),
                   task("docs", "Tier: show", "Parent: web"))
    assert result.stdout == "store: Ask, then web, cli\n"


def test_stops_print_in_merge_order(tmp_path):
    result = stops(tmp_path,
                   task("last", "Tier: ask", "Parent: middle"),
                   task("middle", "Tier: ask", "Parent: none", "Hold: first"),
                   task("first", "Tier: ask", "Parent: none"))
    assert result.stdout == ("first: Ask, then middle\n"
                             "middle: Ask, then last\n"
                             "last: Ask, then nothing\n")


def test_tasks_that_wait_on_each_other_still_print(tmp_path):
    result = stops(tmp_path, task("a", "Tier: ask", "Parent: b"), task("b", "Tier: ask", "Parent: a"))
    assert result.stdout == "a: Ask, then b\nb: Ask, then a\n"


def test_fenced_lines_and_deeper_headings(tmp_path):
    fenced = "```text\nName: example\nTier: ask\nParent: real\n```\n"
    real = task("real", "Tier: ask") + "\n#### Notes\n\nHold: other\n\n" + fenced
    result = stops(tmp_path, real, task("other", "Tier: ask"))
    assert result.stdout == "other: Ask, then real\nreal: Ask, then nothing\n"


def test_unreadable_spec_and_spec_with_no_task_exit_1(tmp_path):
    empty = stops(tmp_path)
    assert (empty.returncode, empty.stdout) == (1, "")
    assert "no `Name:` line" in empty.stderr
    missing = run(tmp_path / "none.md")
    assert (missing.returncode, missing.stdout) == (1, "")
    assert "none.md" in missing.stderr


def rule_stops(tmp_path, *tasks, repo=REPO):
    spec = tmp_path / "spec.md"
    spec.write_text("# A spec\n\nStatus: proposed\nMerge rule: deviation\n\n## Tasks\n\n"
                    + "\n".join(tasks))
    return run(spec, repo)


@pytest.mark.parametrize(("lines", "want"), [
    pytest.param(["Wait: the new screen", CLEAR], "Ask", id="wait-line"),
    pytest.param(["Files: `bin/.local/bin/claude-show-merge`"], "Ask", id="merge-script"),
    pytest.param(["Files: `.claude/settings.json`"], "Ask", id="settings-file"),
    pytest.param(["Tier: ask", CLEAR], "Show", id="tier-ask"),
    pytest.param([LISTED], "Show", id="ask-only-path"),
    pytest.param(["Wait: none", CLEAR], "Show", id="wait-none"),
    pytest.param(["Files: `bin/**`"], "unknown", id="wide-glob"),
    pytest.param(["Tier: show"], "unknown", id="no-files-line"),
])
def test_deviation_rule(tmp_path, lines, want):
    assert tier_of(rule_stops(tmp_path, task("only", *lines))) == want


def test_deviation_rule_prints_only_the_tasks_that_stop(tmp_path):
    result = rule_stops(tmp_path,
                        task("screen", "Wait: the new screen", CLEAR),
                        task("docs", "Tier: ask", CLEAR, "Parent: screen"),
                        repo="glw907/initiatives")
    assert (result.stdout, result.stderr) == ("screen: Ask, then docs\n", "")
