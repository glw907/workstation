"""Tests for claude-kill: the decision runs on fixture proc trees, and the command runs only on harmless pids."""

import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "bin/.local/bin/claude-kill"
_loader = importlib.machinery.SourceFileLoader("claude_kill", str(SCRIPT))
_spec = importlib.util.spec_from_loader("claude_kill", _loader)
ck = importlib.util.module_from_spec(_spec)
sys.modules["claude_kill"] = ck
_loader.exec_module(ck)

UID = 1000
ME = "aaaaaaaa-1111"
OTHER = "bbbbbbbb-2222"
GIB = 1024 * 1024
TAB = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/ptyxis-spawn-tab1.scope"
TAB2 = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/ptyxis-spawn-tab2.scope"
GATE = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/run-p1-i2.scope"
CLAUDE_EXE = "/home/linuxbrew/.linuxbrew/Caskroom/claude-code@latest/2.1.341/claude"


def world(*extra):
    """Return a proc table: a Claude process (10), its Bash shell (20), and claude-kill (30), plus extra rows."""
    rows = [
        ck.Proc(pid=10, ppid=1, uid=UID, comm="claude", exe=CLAUDE_EXE, cgroup=TAB),
        ck.Proc(pid=20, ppid=10, uid=UID, comm="bash", exe="/usr/bin/bash", session=ME, cgroup=TAB),
        ck.Proc(pid=30, ppid=20, uid=UID, comm="python3", exe="/usr/bin/python3.14", session=ME, cgroup=TAB),
        *extra,
    ]
    procs = {p.pid: p for p in rows}
    for p in procs.values():
        if p.ppid in procs:
            procs[p.ppid].children.append(p.pid)
    return procs


def proc(pid, ppid=1, session=ME, cgroup=TAB, rss_gib=0.1, swap_gib=0.0, **kw):
    return ck.Proc(
        pid=pid,
        ppid=ppid,
        uid=kw.pop("uid", UID),
        comm=kw.pop("comm", "node"),
        exe=kw.pop("exe", "/usr/bin/node"),
        session=session,
        cgroup=cgroup,
        rss_kb=int(rss_gib * GIB),
        swap_kb=int(swap_gib * GIB),
    )


def decide(procs, target, self_pid=30):
    return ck.decide(procs, self_pid, UID, target)


def test_caller_id_comes_from_parent_shell():
    v = decide(world(proc(100, ppid=1)), 100)
    assert (v.ok, v.check, v.caller, v.caller_session) == (True, 4, 20, ME)


def test_caller_id_comes_from_parent_shell_through_a_wrapper():
    procs = world(
        proc(25, ppid=20, comm="bash", session=OTHER),
        ck.Proc(pid=31, ppid=25, uid=UID, comm="python3", session=OTHER, cgroup=TAB),
        proc(100, ppid=1, session=OTHER),
    )
    v = decide(procs, 100, self_pid=31)
    assert v.caller == 20
    assert (v.ok, v.code) == (False, "not-owner")


def test_spoofing_prefix_is_ignored():
    procs = world(proc(100, ppid=1, session=OTHER))
    procs[30].session = OTHER
    v = decide(procs, 100)
    assert v.caller_session == ME
    assert (v.ok, v.code) == (False, "not-owner")


def test_rss_plus_swap_crosses_the_limit():
    v = decide(world(proc(100, session=OTHER, rss_gib=5, swap_gib=3.5)), 100)
    assert (v.ok, v.check) == (True, 5)
    assert v.tree_kb > ck.LIMIT_KB


def test_rss_alone_under_the_limit_is_refused():
    v = decide(world(proc(100, session=OTHER, rss_gib=5, swap_gib=2.9)), 100)
    assert (v.ok, v.code) == (False, "not-owner")


def test_summed_subtree_crosses_the_limit():
    procs = world(
        proc(100, session=OTHER, rss_gib=3),
        proc(101, ppid=100, session=OTHER, rss_gib=3),
        proc(102, ppid=101, session=OTHER, rss_gib=2.5),
    )
    v = decide(procs, 100)
    assert (v.ok, v.check) == (True, 5)
    assert sorted(v.tree) == [100, 101, 102]


def test_owned_tree_with_one_foreign_child_falls_to_check_5():
    procs = world(proc(100, rss_gib=0.1), proc(101, ppid=100, session=OTHER, rss_gib=0.1))
    v = decide(procs, 100)
    assert (v.ok, v.code) == (False, "not-owner")


def test_claude_process_inside_a_tree_is_refused():
    procs = world(
        proc(100, rss_gib=9),
        proc(101, ppid=100, comm="claude", exe=CLAUDE_EXE),
    )
    assert decide(procs, 100).code == "claude-process"


def test_claude_by_exe_name_is_refused():
    procs = world(proc(100, comm="node", exe="/opt/claude/claude"))
    assert decide(procs, 100).code == "claude-process"


def test_claude_with_a_deleted_exe_is_refused():
    procs = world(proc(100, comm="2.1.341", exe=CLAUDE_EXE + " (deleted)"))
    assert decide(procs, 100).code == "claude-process"


def test_command_rejects_a_non_ascii_pid(tmp_path):
    assert run("--dry-run", "١٢", tmp_path=tmp_path).returncode == 2


def test_the_callers_own_claude_process_is_refused():
    assert decide(world(), 10).code == "claude-process"


def test_gate_scope_process_inside_a_tree_is_refused():
    procs = world(proc(100), proc(101, ppid=100, cgroup=GATE))
    assert decide(procs, 100).code == "gate-scope"


def test_gate_scope_process_alone_is_refused():
    assert decide(world(proc(100, cgroup=GATE)), 100).code == "gate-scope"


def test_small_same_tab_process_with_another_id_is_refused():
    v = decide(world(proc(100, session=OTHER, rss_gib=2)), 100)
    assert (v.ok, v.code) == (False, "not-owner")


def test_large_process_in_another_tab_is_refused():
    v = decide(world(proc(100, session=OTHER, cgroup=TAB2, rss_gib=9)), 100)
    assert (v.ok, v.code) == (False, "other-tab")


def test_large_tree_reaching_another_tab_is_refused():
    procs = world(proc(100, session=OTHER, rss_gib=9), proc(101, ppid=100, session=OTHER, cgroup=TAB2))
    assert decide(procs, 100).code == "other-tab"


def test_large_process_in_a_test_scope_is_another_tab():
    test_scope = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/ptyxis-spawn-test-7.scope"
    v = decide(world(proc(100, session=OTHER, cgroup=test_scope, rss_gib=8.5)), 100)
    assert v.code == "other-tab"


APP_SLICE = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/"


def in_unit(unit, *extra):
    """Return world(*extra) with every process moved into one unit of the user's app.slice."""
    procs = world(*extra)
    for p in procs.values():
        p.cgroup = APP_SLICE + unit
    return procs


def test_large_tree_in_the_callers_ghostty_tab_is_stopped_by_check_5():
    v = decide(in_unit("app-ghostty-surface-transient-123.scope", proc(100, session=OTHER, rss_gib=8.5)), 100)
    assert (v.ok, v.check) == (True, 5)


def test_large_tree_in_ghosttys_main_service_is_another_tab():
    v = decide(in_unit("app-com.mitchellh.ghostty.service", proc(100, session=OTHER, rss_gib=8.5)), 100)
    assert (v.ok, v.code) == (False, "other-tab")


def test_own_process_in_another_tab_is_stopped_by_check_4():
    v = decide(world(proc(100, cgroup=TAB2)), 100)
    assert (v.ok, v.check) == (True, 4)


def test_other_users_process_is_refused():
    assert decide(world(proc(100, uid=0, rss_gib=9)), 100).code == "other-user"


def test_missing_process_is_refused():
    assert decide(world(), 4242).code == "no-such-process"


def test_callers_shell_is_refused():
    assert decide(world(), 20).code == "caller"

def run(*args, tmp_path):
    env = {**os.environ, "XDG_STATE_HOME": str(tmp_path)}
    return subprocess.run([str(SCRIPT), *args], capture_output=True, text=True, env=env)


def test_command_rejects_a_non_numeric_pid(tmp_path):
    r = run("--dry-run", "node", tmp_path=tmp_path)
    assert r.returncode == 2


def test_command_refuses_and_logs_a_missing_pid(tmp_path):
    r = run("--dry-run", "999999999", tmp_path=tmp_path)
    assert (r.returncode, r.stdout.strip()) == (1, "refused: no-such-process (pid 999999999)")
    row = json.loads((tmp_path / "claude-kill.jsonl").read_text().splitlines()[-1])
    assert row["refused"] == "no-such-process"
    assert row["dryRun"] is True


def test_reader_fills_the_target_tree_from_proc():
    env = {"PATH": os.environ["PATH"], "A_CLAUDE_CODE_SESSION_ID": "decoy", "CLAUDE_CODE_SESSION_ID": "from-environ"}
    sleeper = subprocess.Popen(["sleep", "30"], env=env)
    try:
        procs = ck.read_all(os.getpid(), [sleeper.pid])
        p = procs[sleeper.pid]
        assert (p.session, p.uid, p.comm) == ("from-environ", os.getuid(), "sleep")
        assert p.rss_kb > 0 and "/" in p.cgroup
        assert procs[os.getpid()].uid == os.getuid()
    finally:
        sleeper.kill()
        sleeper.wait()


def test_command_stops_nothing_when_one_target_is_refused(tmp_path):
    sleeper = subprocess.Popen(["sleep", "30"])
    try:
        r = run(str(sleeper.pid), "999999999", tmp_path=tmp_path)
        assert r.returncode == 1
        assert sleeper.poll() is None
    finally:
        sleeper.kill()
        sleeper.wait()
