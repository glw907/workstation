"""Tests for claude-waiting, run on hand-made fixtures with fake claude and gh binaries."""

import fcntl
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
# A repo claude-show-merge keeps an Ask-only list for.
LISTED = "glw907/cc-desk-scratch"


def git(*args, date=None):
    dates = {"GIT_AUTHOR_DATE": date, "GIT_COMMITTER_DATE": date} if date else {}
    subprocess.run(["git", *args], check=True, capture_output=True, env=os.environ | dates)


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
        f'case "$1" in\n search) cat {data}/search.json ;;\n pr) cat {data}/pr-"$3".json ;;\n api) cat {data}/files.json ;;\n *) exit 1 ;;\nesac\n'
    )
    for name in ("claude", "gh"):
        (bins / name).chmod(0o755)
    env = {"PATH": f"{bins}:{os.environ['PATH']}", "HOME": str(tmp_path / "home"), "CLAUDE_WAITING_NOW": str(NOW)}
    return {"env": env, "calls": calls, "data": data, "root": tmp_path}


@pytest.fixture
def listed(world):
    """Move pull request 3 to a repo with an Ask-only list and its spec to a repository."""
    search = world["data"] / "search.json"
    search.write_text(search.read_text().replace("example/beta", LISTED))
    specs = world["root"] / "specs"
    specs.mkdir()
    git("init", "-q", "-b", "main", str(specs))
    world.update(specs=specs, spec=specs / "spec.md")
    commit_spec(world, (FIXTURES / "spec.md").read_text())
    body = world["data"] / "pr-3.json"
    pr = json.loads(body.read_text().replace(str(world["root"] / "spec.md"), str(world["spec"])))
    body.write_text(json.dumps(pr | {"createdAt": "2027-01-10T00:00:00Z"}))
    change_files(world, "b.txt")
    return world


def commit_spec(world, text, date="2026-12-21T12:00:00Z"):
    world["spec"].write_text(text)
    git("-C", str(world["specs"]), "add", "spec.md")
    git("-C", str(world["specs"]), "-c", "user.email=t@t", "-c", "user.name=t",
        "commit", "-q", "-m", "spec", date=date)


def change_files(world, *paths):
    (world["data"] / "files.json").write_text(json.dumps([{"filename": path} for path in paths]))


def line_for(world, name):
    out = run(world).stdout.split("## Open pull requests, no drafts")[1]
    return next(line for line in out.splitlines() if name in line)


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


def test_open_pull_requests_name_ci_tier_and_headings(listed):
    out = run(listed).stdout
    section = out.split("## Open pull requests, no drafts")[1]
    first = next(line for line in section.splitlines() if "example/alpha#1" in line)
    assert "CI failing" in first
    assert "tier ask" in first
    assert "`## For Geoff`" in first
    assert "`## Before merge`" in first
    second = next(line for line in section.splitlines() if f"{LISTED}#3" in line)
    assert "CI no checks" in second
    assert "tier show" in second
    assert "has `##" not in second
    assert "example/alpha#2" not in section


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


def test_tier_ignores_a_fenced_example_and_a_second_tier_line(listed):
    text = listed["spec"].read_text()
    commit_spec(listed, text.replace("Tier: show\n", "Tier: show\n\n```\nTier: ask\n```\n"))
    assert "tier show" in line_for(listed, f"{LISTED}#3")
    commit_spec(listed, text.replace("Tier: show\n", "Tier: show\nTier: show\n"))
    assert "tier ask" in line_for(listed, f"{LISTED}#3")


def without_tier(world):
    return world["spec"].read_text().replace("Tier: show\n\nFiles: `b.txt`\n", "")


def test_inferred_tier_follows_the_changed_files(listed):
    commit_spec(listed, without_tier(listed))
    assert "tier show" in line_for(listed, f"{LISTED}#3")
    change_files(listed, "b.txt", "scripts/a.sh")
    assert "tier ask" in line_for(listed, f"{LISTED}#3")


def test_inferred_tier_is_ask_when_the_stops_line_names_the_task(listed):
    text = without_tier(listed)
    commit_spec(listed, text.replace("### Task 1", "Stops: `beta`, Geoff's merge.\n\n### Task 1"))
    assert "tier ask" in line_for(listed, f"{LISTED}#3")
    commit_spec(listed, text.replace("### Task 1", "Stops: `alpha`, Geoff's merge.\n\n### Task 1"))
    assert "tier show" in line_for(listed, f"{LISTED}#3")


def test_inferred_tier_is_ask_when_the_files_read_fails(listed):
    commit_spec(listed, without_tier(listed))
    (listed["data"] / "files.json").write_text("not json")
    assert "tier ask" in line_for(listed, f"{LISTED}#3")


def test_no_list_reads_ask_even_for_tier_show(world):
    assert "tier ask" in line_for(world, "example/beta#3")


def test_before_infer_from_a_missing_tier_line_reads_ask(listed):
    text = without_tier(listed)
    shutil.rmtree(listed["specs"] / ".git")
    git("init", "-q", "-b", "main", str(listed["specs"]))
    commit_spec(listed, text, "2026-12-20T12:00:00Z")
    assert "tier ask" in line_for(listed, f"{LISTED}#3")


def test_resolved_spec_path_is_read_from_the_initiatives_repo(listed):
    projects = Path(listed["env"]["HOME"]) / "Projects"
    projects.mkdir()
    (projects / "initiatives").symlink_to(listed["specs"])
    pr = listed["data"] / "pr-3.json"
    pr.write_text(pr.read_text().replace(str(listed["spec"]), "spec.md"))
    assert "tier show" in line_for(listed, f"{LISTED}#3")


def at_head(world, head):
    """Give pull request 3 a head commit, and return the folder the merge script keeps its state in."""
    path = world["data"] / "pr-3.json"
    path.write_text(json.dumps(json.loads(path.read_text()) | {"headRefOid": head}))
    state = world["root"] / "state"
    (state / "claude-show-merge").mkdir(parents=True, exist_ok=True)
    world["env"]["XDG_STATE_HOME"] = str(state)
    return state


def test_a_running_review_is_shown_only_while_it_holds_the_lock(listed):
    lock = at_head(listed, "a" * 40) / "claude-show-merge/lock"
    lock.write_text(f"{LISTED.replace('/', '-')}-3-{'a' * 40}")
    with lock.open() as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        assert "review running" in line_for(listed, f"{LISTED}#3")
        assert "review running" not in line_for(listed, "example/alpha#1")
    assert "review running" not in line_for(listed, f"{LISTED}#3")


@pytest.mark.parametrize(("result", "words"), [("ask", "stopped by"), ("sent-back", "sent back by")])
def test_a_stop_or_send_back_shows_its_reason_at_that_head(listed, result, words):
    state = at_head(listed, "a" * 40)
    row = {"repo": LISTED, "number": 3, "head": "a" * 40, "result": result,
           "failed": [{"check": "verdict", "reason": "goal item unfinished"}]}
    (state / "claude-show-merge.jsonl").write_text(json.dumps(row) + "\n")
    assert f"{words} verdict: goal item unfinished" in line_for(listed, f"{LISTED}#3")
    at_head(listed, "b" * 40)
    assert "goal item unfinished" not in line_for(listed, f"{LISTED}#3")
