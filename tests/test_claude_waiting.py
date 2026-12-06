"""Tests for claude-waiting, run on hand-made fixtures with fake claude and gh binaries."""

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "bin/.local/bin/claude-waiting"
FIXTURES = ROOT / "tests/fixtures/claude-waiting"
# The fixture agents started at 1000000000 seconds; the working one an hour later.
NOW = 1000003600 + 7 * 60


def git(*args):
    subprocess.run(["git", *args], check=True, capture_output=True)


def checkout(path, branch, remote):
    """Make a one-commit repository on `branch` whose origin is `remote`."""
    git("init", "-q", "-b", branch, str(path))
    git("-C", str(path), "-c", "user.email=t@t", "-c", "user.name=t", "commit", "-q", "--allow-empty", "-m", "init")
    git("-C", str(path), "remote", "add", "origin", remote)


@pytest.fixture
def world(tmp_path):
    """Build a temporary home, fake claude and gh binaries, and checkouts; return the pieces."""
    data = tmp_path / "data"
    data.mkdir()
    spec = tmp_path / "spec.md"
    shutil.copy(FIXTURES / "spec.md", spec)
    for name in ("agents.json", "search.json", "pr-1.json", "pr-2.json", "pr-3.json"):
        text = (FIXTURES / name).read_text().replace("@TMP@", str(tmp_path)).replace("@SPEC@", str(spec))
        (data / name).write_text(text)
    work = tmp_path / "work"
    checkout(work / "blocked-one", "branch-blocked", "git@example.test:example/alpha.git")
    checkout(work / "branch-alpha", "branch-alpha", "https://example.test/example/alpha")
    checkout(work / "branch-nopr", "branch-nopr", "https://example.test/example/alpha.git")
    projects = tmp_path / "home/.claude/projects/-made-up"
    projects.mkdir(parents=True)
    shutil.copy(FIXTURES / "transcript-blocked.jsonl", projects / "sess-blocked.jsonl")

    calls = tmp_path / "calls.log"
    bins = tmp_path / "bin"
    bins.mkdir()
    (bins / "claude").write_text(f'#!/bin/sh\necho "claude $*" >> {calls}\ncat {data}/agents.json\n')
    (bins / "gh").write_text(
        f'#!/bin/sh\necho "gh $*" >> {calls}\n'
        f'case "$1" in\n search) cat {data}/search.json ;;\n pr) cat {data}/pr-"$3".json ;;\n *) exit 1 ;;\nesac\n'
    )
    for name in ("claude", "gh"):
        (bins / name).chmod(0o755)
    env = {"PATH": f"{bins}:{os.environ['PATH']}", "HOME": str(tmp_path / "home"), "CLAUDE_WAITING_NOW": str(NOW)}
    return {"env": env, "calls": calls, "data": data, "root": tmp_path}


def write_job(world, row_id, **job):
    path = world["root"] / "home/.claude/jobs" / row_id / "state.json"
    path.parent.mkdir(parents=True)
    path.write_text(json.dumps(job))


def edit_row(world, name, drop=(), **changes):
    """Rewrite the fixture row called `name`."""
    path = world["data"] / "agents.json"
    agents = json.loads(path.read_text())
    row = next(a for a in agents if a["name"] == name)
    for key in drop:
        del row[key]
    row.update(changes)
    path.write_text(json.dumps(agents))


def run(world, *args):
    return subprocess.run([sys.executable, "-I", str(SCRIPT), *args], env=world["env"], capture_output=True,
                          text=True, stdin=subprocess.DEVNULL, check=False)


def snapshot(root):
    return sorted((str(p), p.stat().st_mtime_ns, p.stat().st_size) for p in root.rglob("*") if p.is_file())


def test_blocked_session_shows_last_assistant_text(world):
    out = run(world).stdout
    assert "- task-blocked: Which option should I take, red or blue?" in out
    assert "An earlier message." not in out


def test_ended_session_names_its_open_pull_request_once(world):
    out = run(world).stdout
    ended = out.split("## Ended sessions with an open pull request")[1].split("##")[0]
    assert ended.count("example/alpha#1") == 1
    assert "task-alpha (done)" in ended
    assert "task-nopr" not in ended
    assert "task-gone" not in ended


def test_ended_session_matches_by_worktree(world):
    edit_row(world, "task-alpha", cwd=str(world["root"] / "work/branch-nopr"))
    write_job(world, "aaaa0002", worktreePath=str(world["root"] / "work/branch-alpha"))
    ended = run(world).stdout.split("## Ended sessions with an open pull request")[1].split("##")[0]
    assert "- task-alpha (done): example/alpha#1" in ended


def test_corrected_row_is_not_blocked(world):
    edit_row(world, "task-blocked", drop=("pid",))
    write_job(world, "aaaa0001", state="done")
    assert run(world, "--brief").stdout == "Waiting on Geoff: 2 ready pull requests. Run claude-waiting for the lists.\n"


def test_working_sessions_show_minutes_and_skip_interactive(world):
    out = run(world).stdout
    working = out.split("## Working sessions")[1].split("##")[0]
    assert "- task-busy: 7 min" in working
    assert "live-chat" not in working


def test_open_pull_requests_name_ci_tier_and_headings(world):
    out = run(world).stdout
    listed = out.split("## Open pull requests, no drafts")[1]
    first = next(line for line in listed.splitlines() if "example/alpha#1" in line)
    assert "CI failing" in first
    assert "tier ask" in first
    assert "`## For Geoff`" in first
    assert "`## Before merge`" in first
    second = next(line for line in listed.splitlines() if "example/beta#3" in line)
    assert "CI no checks" in second
    assert "tier show" in second
    assert "has `##" not in second
    assert "example/alpha#2" not in listed


def test_missing_spec_line_is_named(world):
    (world["data"] / "pr-3.json").write_text('{"headRefName": "branch-beta", "body": "Nothing.", "statusCheckRollup": []}')
    assert "tier no spec line" in run(world).stdout


def test_brief_counts_in_one_line_with_two_reads(world):
    result = run(world, "--brief")
    assert result.returncode == 0
    assert result.stdout == (
        "Waiting on Geoff: 1 blocked session, 2 ready pull requests. Run claude-waiting for the lists.\n"
    )
    assert world["calls"].read_text().splitlines() == [
        "claude agents --json --all",
        "gh search prs --owner glw907 --state open --json repository,number,isDraft,title,url --limit 200",
    ]


def test_brief_prints_nothing_when_nothing_waits(world):
    (world["data"] / "agents.json").write_text("[]")
    (world["data"] / "search.json").write_text('[{"isDraft": true, "number": 2, "repository": {"nameWithOwner": "e/a"}}]')
    result = run(world, "--brief")
    assert (result.returncode, result.stdout) == (0, "")


def test_brief_prints_nothing_when_a_read_fails(world):
    (world["data"] / "agents.json").write_text("not json")
    result = run(world, "--brief")
    assert (result.returncode, result.stdout) == (0, "")


@pytest.mark.parametrize("args", [[], ["--brief"]])
def test_neither_form_writes(world, args):
    before = snapshot(world["root"] / "home"), snapshot(world["root"] / "work"), snapshot(world["data"])
    run(world, *args)
    after = snapshot(world["root"] / "home"), snapshot(world["root"] / "work"), snapshot(world["data"])
    assert before == after


def test_full_form_fails_when_a_read_fails(world):
    (world["data"] / "search.json").write_text("not json")
    result = run(world)
    assert result.returncode == 1
    assert result.stdout == ""


def test_unknown_argument_exits_two(world):
    assert run(world, "--other").returncode == 2


def test_tier_ignores_a_fenced_example_and_a_second_tier_line(world):
    spec = world["root"] / "spec.md"
    spec.write_text(spec.read_text().replace(
        "Tier: show\n", "Tier: show\n\n```\nTier: show\n```\n").replace("Name: alpha", "Name: alpha\n\nTier: show"))
    out = run(world).stdout
    first = next(line for line in out.splitlines() if "example/alpha#1" in line and "tier" in line)
    second = next(line for line in out.splitlines() if "example/beta#3" in line)
    assert "tier ask" in first
    assert "tier show" in second
