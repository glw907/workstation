"""Tests for claude-respawn-idle, run against a fake host, a fixture cgroup tree, and a fake clock.

The spec is docs/specs/2026-12-10-runaway-process-tooling-design.md, task respawn-timer. The
module tests pass a fake Host, so nothing here talks to a real daemon or respawns a session.
Two subprocess tests run the script with a fake `claude` on PATH.
"""

import importlib.machinery
import importlib.util
import json
import os
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "bin/.local/bin/claude-respawn-idle"
TAB = "/user.slice/app.slice/ptyxis-spawn-abc.scope"


def load():
    loader = importlib.machinery.SourceFileLoader("claude_respawn_idle", str(SCRIPT))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


cri = load()


def done(code=0, out="", err=""):
    return subprocess.CompletedProcess([], code, out, err)


def row(row_id, state="working", status="idle", kind="background"):
    """Return a row shaped like `claude agents --json`; status None leaves the key out."""
    r = {"id": row_id, "name": f"n-{row_id}", "kind": kind, "state": state, "sessionId": f"{row_id}-s"}
    if status is not None:
        r["status"] = status
    return r


def quiet_job(**extra):
    """Return the job state of a `/loop` session between ticks."""
    job = {"state": "working", "inFlight": {"tasks": 1, "queued": 0, "kinds": ["session_cron"],
                                            "drainableMonitors": 0}, "fan": []}
    job.update(extra)
    return job


class FakeHost(cri.Host):
    """A host whose daemon, roster, jobs, and clock are scripted by the test."""

    def __init__(self, tmp_path, rows, jobs=None, statuses=None, after_respawn=None):
        self.rows = rows
        self.jobs = jobs if jobs is not None else {r["id"]: quiet_job() for r in rows}
        self.statuses = list(statuses or [])
        self.after_respawn = after_respawn or (lambda host, row_id: None)
        self.respawned = []
        # How many roster reads after a respawn still show the old pid.
        self.lag = 0
        self.pending = None
        self.clock = 0.0
        self.slept = []
        self.proc = tmp_path / "proc"
        self.cgroup_root = tmp_path / "cgroup"
        build_tab(tmp_path)

    def daemon_status(self):
        code = self.statuses.pop(0) if self.statuses else 0
        return done(code, "pid:     4242\nversion: 9\n" if code == 0 else "not running\n")

    def agents(self):
        if self.pending:
            row_id, reads = self.pending
            if reads >= self.lag:
                for r in self.rows:
                    if r["id"] == row_id:
                        r["pid"] = r.get("pid", 100) + 1
                self.pending = None
            else:
                self.pending = (row_id, reads + 1)
        return [dict(r) for r in self.rows]

    def job(self, row_id):
        return self.jobs.get(row_id)

    def respawn(self, row_id):
        self.respawned.append(row_id)
        self.pending = (row_id, 0)
        self.after_respawn(self, row_id)
        return done()

    def now(self):
        return self.clock

    def sleep(self, seconds):
        self.slept.append(seconds)
        self.clock += seconds


def write_proc(proc, pid, name, rss, swap, session=None):
    folder = proc / str(pid)
    folder.mkdir(parents=True)
    (folder / "status").write_text(f"Name:\t{name}\nVmRSS:\t{rss} kB\nVmSwap:\t{swap} kB\n")
    env = b"HOME=/h\0" + (f"CLAUDE_CODE_SESSION_ID={session}\0".encode() if session else b"")
    (folder / "environ").write_bytes(env)
    (folder / "cgroup").write_text(f"0::{TAB}\n")


def build_tab(tmp_path):
    """Lay out the daemon's tab: memory files, two cgroups of processes, and their /proc rows."""
    proc, root = tmp_path / "proc", tmp_path / "cgroup"
    if (root).exists():
        return
    tab = root / TAB.lstrip("/")
    (tab / "child").mkdir(parents=True)
    (tab / "memory.stat").write_text("anon 1000\nfile 2000\nkernel 7\n")
    (tab / "memory.swap.current").write_text("300\n")
    (tab / "cgroup.procs").write_text("4242\n11\n12\n13\n")
    (tab / "child/cgroup.procs").write_text("14\n15\n16\n")
    write_proc(proc, 4242, "claude", 100, 0)
    sizes = {11: (900, 0), 12: (50, 10), 13: (700, 500), 14: (10, 0), 15: (400, 0), 16: (5, 0)}
    for pid, (rss, swap) in sizes.items():
        write_proc(proc, pid, f"p{pid}", rss, swap, session=f"sess-{pid}")


# Verdicts, one rule at a time.

def test_idle_working_loop_session_is_chosen():
    assert cri.verdict(row("a"), quiet_job()) == (True, "idle")


@pytest.mark.parametrize("state", ["blocked", "done", "failed", "stopped"])
def test_each_other_state_is_skipped(state):
    assert cri.verdict(row("a", state=state), quiet_job()) == (False, f"state-{state}")


@pytest.mark.parametrize("status", ["busy", "waiting"])
def test_busy_and_waiting_are_skipped(status):
    assert cri.verdict(row("a", status=status), quiet_job()) == (False, f"status-{status}")


def test_missing_status_is_skipped():
    assert cri.verdict(row("a", status=None), quiet_job()) == (False, "no-status")


def test_interactive_row_is_skipped():
    assert cri.verdict(row("a", kind="interactive"), quiet_job()) == (False, "not-background")


def test_missing_job_state_is_skipped():
    assert cri.verdict(row("a"), None) == (False, "no-job-state")


@pytest.mark.parametrize(
    ("job", "reason"),
    [
        (quiet_job(inFlight={"kinds": ["local_bash", "session_cron"]}, fan=[{"kind": "shell"}]),
         "in-flight:local_bash"),
        (quiet_job(inFlight={"kinds": ["local_agent"]}), "in-flight:local_agent"),
        (quiet_job(inFlight={"kinds": ["local_workflow"]}), "in-flight:local_workflow"),
        (quiet_job(inFlight={"kinds": ["monitor"]}), "in-flight:monitor"),
        (quiet_job(inFlight={"kinds": [], "drainableMonitors": 1}), "in-flight:monitor"),
        (quiet_job(inFlight={"kinds": [], "queued": 2}), "in-flight:queued"),
        (quiet_job(inFlight={"kinds": []}, fan=[{"kind": "shell"}]), "fan:shell"),
        (quiet_job(inFlight={"kinds": []}, fan=[{"kind": "agent"}]), "fan:agent"),
        (quiet_job(inFlight={"kinds": []}, fan=[{"kind": "workflow"}]), "fan:workflow"),
        (quiet_job(inFlight={"kinds": []}, fan=[{"kind": "monitor"}]), "fan:monitor"),
    ],
    ids=["shell", "subagent", "workflow", "monitor", "drainable-monitor", "queued",
         "fan-shell", "fan-agent", "fan-workflow", "fan-monitor"],
)
def test_each_background_work_signal_is_skipped(job, reason):
    assert cri.verdict(row("a"), job) == (False, reason)


def test_cron_alone_is_not_background_work():
    assert cri.background_work(quiet_job()) is None


def test_finished_fan_entry_is_not_background_work():
    """The probe's job state kept its ended `sleep 100` in fan, with doneAt set."""
    job = quiet_job(fan=[{"id": "beocycy4o", "kind": "shell", "label": "sleep 100",
                          "startedAt": 1796947903721, "doneAt": 1796948003727}])
    assert cri.verdict(row("a"), job) == (True, "idle")


# Runs.

def test_daemon_down_before_the_run_does_nothing(tmp_path):
    host = FakeHost(tmp_path, [row("a")], statuses=[1])
    record = cri.respawn_idle(host, dry_run=False)
    assert record["stopped"] == "daemon-down:1"
    assert host.respawned == [] and "sessions" not in record


def test_daemon_down_mid_run_stops_at_that_exit(tmp_path):
    host = FakeHost(tmp_path, [row("a"), row("b"), row("c")], statuses=[0, 0, 1])
    record = cri.respawn_idle(host, dry_run=False)
    assert host.respawned == ["a"]
    assert record["stopped"] == "daemon-down-mid-run:1"
    assert record["after"] is not None


def test_respawns_run_one_at_a_time(tmp_path):
    """Each respawn starts only after the one before it reads idle again."""
    events = []

    def flip_busy(host, row_id):
        events.append(("respawn", row_id, [r["status"] for r in host.rows]))
        for r in host.rows:
            if r["id"] == row_id:
                r["status"] = "busy"

    host = FakeHost(tmp_path, [row("a"), row("b")], after_respawn=flip_busy)
    real_sleep = host.sleep

    def sleep_then_settle(seconds):
        real_sleep(seconds)
        for r in host.rows:
            r["status"] = "idle"

    host.sleep = sleep_then_settle
    record = cri.respawn_idle(host, dry_run=False)
    assert host.respawned == ["a", "b"]
    assert events == [("respawn", "a", ["idle", "idle"]), ("respawn", "b", ["idle", "idle"])]
    assert [s["result"] for s in record["sessions"]] == ["idle", "idle"]


def test_wait_ends_at_120_seconds_on_a_fake_clock(tmp_path):
    def stay_busy(host, row_id):
        host.rows[0]["status"] = "busy"

    host = FakeHost(tmp_path, [row("a")], after_respawn=stay_busy)
    record = cri.respawn_idle(host, dry_run=False)
    entry = record["sessions"][0]
    assert (entry["result"], entry["waited"]) == ("timeout", 120)
    assert host.clock == 120 and set(host.slept) == {cri.POLL_SECONDS}


def test_an_idle_read_under_the_old_pid_does_not_end_the_wait(tmp_path):
    """The roster still shows the old process for the first two polls after the respawn."""
    host = FakeHost(tmp_path, [{**row("a"), "pid": 100}])
    host.lag = 2
    record = cri.respawn_idle(host, dry_run=False)
    assert (record["sessions"][0]["result"], record["sessions"][0]["waited"]) == ("idle", 15)


def test_wait_returns_once_the_row_reads_idle(tmp_path):
    host = FakeHost(tmp_path, [row("a")])
    record = cri.respawn_idle(host, dry_run=False)
    assert (record["sessions"][0]["result"], record["sessions"][0]["waited"]) == ("idle", 5)


def test_row_that_turns_busy_before_its_turn_is_rechecked_and_skipped(tmp_path):
    def busy_b(host, row_id):
        host.rows[1]["status"] = "busy"

    host = FakeHost(tmp_path, [row("a"), row("b")], after_respawn=busy_b)
    real_sleep = host.sleep

    def sleep_keep_a_idle(seconds):
        real_sleep(seconds)
        host.rows[0]["status"] = "idle"

    host.sleep = sleep_keep_a_idle
    record = cri.respawn_idle(host, dry_run=False)
    assert host.respawned == ["a"]
    assert record["sessions"][1]["reason"] == "recheck:status-busy"


def test_dry_run_logs_verdicts_and_respawns_nothing(tmp_path):
    rows = [row("a"), row("b", status="busy"), row("c", status=None), row("d", state="blocked")]
    host = FakeHost(tmp_path, rows)
    record = cri.respawn_idle(host, dry_run=True)
    assert host.respawned == [] and host.slept == []
    assert [(s["id"], s["chosen"], s["reason"]) for s in record["sessions"]] == [
        ("a", True, "idle"), ("b", False, "status-busy"), ("c", False, "no-status"),
        ("d", False, "state-blocked")]


def test_tab_memory_reads_anon_file_swap_and_the_top_five(tmp_path):
    host = FakeHost(tmp_path, [])
    record = cri.respawn_idle(host, dry_run=True)
    assert record["tab"] == TAB and record["daemonPid"] == 4242
    for side in ("before", "after"):
        mem = record[side]
        assert (mem["anon"], mem["file"], mem["swap"]) == (1000, 2000, 300)
        assert [p["pid"] for p in mem["top"]] == [13, 11, 15, 4242, 12]
        assert mem["top"][0] == {"pid": 13, "comm": "p13", "rssKiB": 700, "swapKiB": 500,
                                 "sessionId": "sess-13"}


def test_a_claude_process_takes_its_session_id_from_the_roster(tmp_path):
    host = FakeHost(tmp_path, [{**row("d", status="busy"), "pid": 4242, "sessionId": "daemon-row"}])
    record = cri.respawn_idle(host, dry_run=True)
    tops = {p["pid"]: p["sessionId"] for p in record["before"]["top"]}
    assert tops[4242] == "daemon-row" and tops[13] == "sess-13"


# The script end to end, with a fake claude.

@pytest.fixture
def world(tmp_path):
    bins = tmp_path / "bin"
    bins.mkdir()
    claude = bins / "claude"
    claude.write_text(
        f'#!/bin/sh\necho "$*" >> {tmp_path}/calls\n'
        f'if [ "$1 $2" = "daemon status" ]; then [ -f {tmp_path}/down ] && exit 1; echo "pid: 999999999"; exit 0; fi\n'
        f'if [ "$1" = agents ]; then cat {tmp_path}/rows.json; exit 0; fi\nexit 3\n'
    )
    claude.chmod(0o755)
    (tmp_path / "rows.json").write_text(json.dumps([row("a"), row("b", status="busy")]))
    env = {**os.environ, "PATH": f"{bins}:{os.environ['PATH']}", "XDG_STATE_HOME": str(tmp_path / "state"),
           "HOME": str(tmp_path)}
    env.pop("CLAUDE_RESPAWN_DRY_RUN", None)
    (tmp_path / ".claude/jobs/a").mkdir(parents=True)
    (tmp_path / ".claude/jobs/a/state.json").write_text(json.dumps(quiet_job()))
    return {"root": tmp_path, "env": env, "log": tmp_path / "state/claude-respawn-idle.jsonl"}


def last_row(world):
    return json.loads(world["log"].read_text().splitlines()[-1])


def test_script_with_the_daemon_down_logs_and_calls_nothing_else(world):
    (world["root"] / "down").touch()
    proc = subprocess.run([str(SCRIPT)], env=world["env"], capture_output=True, text=True)
    assert proc.returncode == 0, proc.stderr
    assert last_row(world)["stopped"] == "daemon-down:1"
    assert (world["root"] / "calls").read_text().splitlines() == ["daemon status"]


def test_script_dry_run_from_the_environment(world):
    proc = subprocess.run([str(SCRIPT)], env={**world["env"], "CLAUDE_RESPAWN_DRY_RUN": "1"},
                          capture_output=True, text=True)
    assert proc.returncode == 0, proc.stderr
    rec = last_row(world)
    assert rec["dryRun"] is True
    assert [(s["id"], s["chosen"], s["reason"]) for s in rec["sessions"]] == [
        ("a", True, "idle"), ("b", False, "status-busy")]
    assert "respawn" not in (world["root"] / "calls").read_text()
