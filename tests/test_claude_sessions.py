"""Tests for claude-sessions, run against a fake claude, a fixture jobs folder, and a fixed clock."""

import json
import os
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "bin/.local/bin/claude-sessions"
NOW = 1796400000
STARTED_MS = (NOW - 100 * 60) * 1000


@pytest.fixture
def world(tmp_path):
    """Build a fake claude that prints rows.json and logs its arguments, an empty jobs folder, and a state home."""
    bins = tmp_path / "bin"
    bins.mkdir()
    (tmp_path / "jobs").mkdir()
    claude = bins / "claude"
    claude.write_text(
        f'#!/bin/sh\necho "$*" >> {tmp_path}/calls\n'
        f'[ "$1" = --version ] && {{ echo "9.8.7 (Claude Code)"; exit 0; }}\n'
        f'[ -f {tmp_path}/fail ] && exit 1\ncat {tmp_path}/rows.json\n'
    )
    claude.chmod(0o755)
    env = {
        "PATH": f"{bins}:{os.environ['PATH']}",
        "HOME": str(tmp_path / "home"),
        "CLAUDE_SESSIONS_JOBS": str(tmp_path / "jobs"),
        "CLAUDE_SESSIONS_NOW": str(NOW),
        "XDG_STATE_HOME": str(tmp_path / "state"),
    }
    return {"root": tmp_path, "env": env, "log": tmp_path / "state/claude-sessions.jsonl"}


def rows(world, *items):
    (world["root"] / "rows.json").write_text(json.dumps(list(items)))


def job(world, row_id, **values):
    folder = world["root"] / "jobs" / row_id
    folder.mkdir(exist_ok=True)
    (folder / "state.json").write_text(json.dumps(values))


def bg(row_id, state="working", **extra):
    """Return a background row shaped like `claude agents --json`, with no pid unless given one."""
    return {"id": row_id, "cwd": "/x/repo", "kind": "background", "startedAt": STARTED_MS,
            "sessionId": f"{row_id}-s", "name": row_id, "state": state, **extra}


def run(world, *args):
    return subprocess.run([str(SCRIPT), *args], env=world["env"], capture_output=True,
                          text=True, stdin=subprocess.DEVNULL, check=False)


def listed(world, *args):
    proc = run(world, *args)
    assert proc.returncode == 0, proc.stderr
    return json.loads(proc.stdout)


@pytest.fixture
def child():
    """Start a process that exits by itself, as a live session's pid; its parent is the test process."""
    proc = subprocess.Popen(["sleep", "20"])
    yield proc.pid
    proc.kill()
    proc.wait()


def test_dead_working_row_takes_its_finished_file_state(world):
    rows(world, bg("dead0001"))
    job(world, "dead0001", state="done")
    row = listed(world)[0]
    assert (row["state"], row["listed"], row["alive"]) == ("done", "working", False)


@pytest.mark.parametrize("file_state", ["stopped", "failed"])
def test_dead_blocked_row_takes_each_finished_state(world, file_state):
    rows(world, bg("dead0001", state="blocked"))
    job(world, "dead0001", state=file_state)
    row = listed(world)[0]
    assert (row["state"], row["listed"]) == (file_state, "blocked")


def test_live_row_keeps_its_listed_state(world, child):
    rows(world, bg("live0001", pid=child, status="busy"))
    job(world, "live0001", state="done")
    row = listed(world)[0]
    assert (row["state"], row["listed"], row["alive"]) == ("working", None, True)


def test_dead_row_whose_file_still_reads_working_is_kept(world):
    rows(world, bg("dead0001"))
    job(world, "dead0001", state="working")
    row = listed(world)[0]
    assert (row["state"], row["listed"], row["alive"]) == ("working", None, False)


def test_row_with_no_job_folder_keeps_its_state_and_nulls(world):
    rows(world, bg("gone0001"))
    row = listed(world)[0]
    assert row["state"] == "working"
    assert [row[k] for k in ("listed", "clauseMin", "worktree", "detail", "apiError")] == [None] * 5


def test_unchanged_keys_and_order_pass_through(world, child):
    given = [bg("one00001", state="done"), {"pid": child, "cwd": "/y", "kind": "interactive", "startedAt": STARTED_MS,
                                            "sessionId": "two-s", "name": "two", "status": "idle"}]
    rows(world, *given)
    out = listed(world)
    for want, got in zip(given, out):
        assert {k: got[k] for k in want} == want


def test_age_counts_whole_minutes_since_start(world):
    rows(world, bg("a0000001"), {**bg("a0000002"), "startedAt": (NOW - 90) * 1000}, {**bg("a0000003"), "startedAt": None})
    assert [r["ageMin"] for r in listed(world)] == [100, 1, None]


def test_clause_reads_the_goal_stop_minutes(world):
    rows(world, bg("a0000001"), bg("a0000002"))
    job(world, "a0000001", state="working", intent="/goal Build it. The goal is met when ..., or stop after 150 minutes.")
    job(world, "a0000002", state="working", intent="/goal no clause here")
    assert [r["clauseMin"] for r in listed(world)] == [150, None]


def test_worktree_and_detail_come_from_the_job_file(world):
    rows(world, bg("a0000001"))
    job(world, "a0000001", state="working", detail="PR ready", worktreePath="/x/repo/.claude/worktrees/a")
    row = listed(world)[0]
    assert (row["worktree"], row["detail"]) == ("/x/repo/.claude/worktrees/a", "PR ready")


def transcript(world, name, *records):
    path = world["root"] / name
    path.write_text("".join(json.dumps(r) + "\n" for r in records))
    return str(path)


def test_api_error_reads_the_last_message_past_bookkeeping_records(world):
    error = transcript(world, "err.jsonl", {"type": "user"},
                       {"type": "assistant", "isApiErrorMessage": True, "error": "server_error"},
                       {"type": "system"}, {"type": "cost-state"}, {"type": "last-prompt"})
    fine = transcript(world, "ok.jsonl", {"type": "assistant", "isApiErrorMessage": True},
                      {"type": "user"}, {"type": "assistant"}, {"type": "cost-state"})
    empty = transcript(world, "none.jsonl", {"type": "cost-state"})
    rows(world, bg("a0000001", state="stopped"), bg("a0000002", state="stopped"), bg("a0000003", state="stopped"),
         bg("a0000004", state="stopped"))
    job(world, "a0000001", state="stopped", linkScanPath=error)
    job(world, "a0000002", state="stopped", linkScanPath=fine)
    job(world, "a0000003", state="stopped", linkScanPath=empty)
    job(world, "a0000004", state="stopped", linkScanPath=str(world["root"] / "missing.jsonl"))
    assert [r["apiError"] for r in listed(world)] == [True, False, None, None]


def test_api_error_found_before_a_long_tail(world):
    filler = [{"type": "progress", "pad": "x" * 2000} for _ in range(400)]
    path = transcript(world, "long.jsonl", {"type": "assistant", "isApiErrorMessage": True}, *filler)
    rows(world, bg("a0000001", state="stopped"))
    job(world, "a0000001", state="stopped", linkScanPath=path)
    assert listed(world)[0]["apiError"] is True


def test_parent_names_the_row_whose_process_is_an_ancestor(world, child):
    rows(world, bg("self0001", pid=os.getpid(), status="busy"),
         {"pid": child, "cwd": "/x", "kind": "interactive", "startedAt": STARTED_MS, "sessionId": "kid-s", "status": "busy"})
    out = listed(world)
    assert [r["parent"] for r in out] == [None, "self0001"]
    assert [r["alive"] for r in out] == [True, True]


def test_parent_falls_back_to_the_session_id_of_an_interactive_row(world, child):
    rows(world, {"pid": os.getpid(), "cwd": "/x", "kind": "interactive", "startedAt": STARTED_MS, "sessionId": "top-s"},
         bg("kid00001", pid=child, status="busy"))
    assert listed(world)[1]["parent"] == "top-s"


def test_first_correction_logs_one_line_per_row(world):
    rows(world, bg("dead0001"), bg("dead0002", state="blocked"), bg("keep0003"))
    job(world, "dead0001", state="done")
    job(world, "dead0002", state="failed")
    for _ in range(3):
        listed(world)
    lines = [json.loads(line) for line in world["log"].read_text().splitlines()]
    assert [(e["id"], e["listed"], e["state"], e["version"]) for e in lines] == [
        ("dead0001", "working", "done", "9.8.7"), ("dead0002", "blocked", "failed", "9.8.7")]
    assert lines[0]["time"] == "2026-12-04T16:00:00Z"


def test_no_correction_writes_no_log(world):
    rows(world, bg("keep0001"))
    listed(world)
    assert not world["log"].exists()


def test_all_passes_through_to_claude(world):
    rows(world)
    listed(world, "--all")
    listed(world)
    assert (world["root"] / "calls").read_text().splitlines() == ["agents --json --all", "agents --json"]


@pytest.mark.parametrize("output", [None, "not json", '{"a": 1}', "[1, 2]"])
def test_unreadable_list_exits_2(world, output):
    if output is None:
        (world["root"] / "fail").touch()
    else:
        (world["root"] / "rows.json").write_text(output)
    proc = run(world)
    assert (proc.returncode, proc.stdout) == (2, "")
    assert "can't read" in proc.stderr


def test_job_values_are_data_and_never_run(world):
    marker = world["root"] / "ran"
    rows(world, bg("a0000001"))
    job(world, "a0000001", state="done", detail=f"$(touch {marker})", intent=f"`touch {marker}`; stop after 5 minutes",
        worktreePath=f"; touch {marker}")
    row = listed(world)[0]
    assert row["detail"] == f"$(touch {marker})"
    assert row["clauseMin"] == 5
    assert not marker.exists()


@pytest.mark.parametrize("row_id", ["../escape", ".hidden", None])
def test_an_id_that_leaves_the_jobs_folder_reads_no_file(world, row_id):
    (world["root"] / "escape").mkdir()
    (world["root"] / "escape/state.json").write_text('{"state": "done", "detail": "outside"}')
    (world["root"] / "jobs/.hidden").mkdir()
    (world["root"] / "jobs/.hidden/state.json").write_text('{"state": "done", "detail": "outside"}')
    rows(world, {**bg("x"), "id": row_id})
    row = listed(world)[0]
    assert (row["state"], row["detail"]) == ("working", None)


@pytest.mark.parametrize("content", ["not json", "[1]", '{"state": 3, "detail": ["x"], "intent": 7}'])
def test_a_malformed_job_file_gives_nulls(world, content):
    rows(world, bg("a0000001"))
    (world["root"] / "jobs/a0000001").mkdir()
    (world["root"] / "jobs/a0000001/state.json").write_text(content)
    row = listed(world)[0]
    assert (row["state"], row["listed"], row["detail"], row["clauseMin"]) == ("working", None, None, None)


def test_help_exits_0(world):
    proc = run(world, "--help")
    assert proc.returncode == 0
    assert "--all" in proc.stdout


def test_a_deeply_nested_job_file_or_transcript_gives_nulls(world):
    deep = "[" * 200000
    path = world["root"] / "deep.jsonl"
    path.write_text(deep + "\n")
    rows(world, bg("a0000001"), bg("a0000002", state="stopped"))
    (world["root"] / "jobs/a0000001").mkdir()
    (world["root"] / "jobs/a0000001/state.json").write_text(deep)
    job(world, "a0000002", state="stopped", linkScanPath=str(path))
    out = listed(world)
    assert (out[0]["state"], out[0]["detail"], out[0]["clauseMin"]) == ("working", None, None)
    assert out[1]["apiError"] is None


def test_an_unreadable_log_line_is_passed_over(world):
    world["log"].parent.mkdir(parents=True)
    world["log"].write_text('{"id": ["not", "hashable"]}\n' + "[" * 200000 + "\nnot json\n")
    rows(world, bg("dead0001"))
    job(world, "dead0001", state="done")
    listed(world)
    assert world["log"].read_text().splitlines()[-1].startswith('{"time"')
