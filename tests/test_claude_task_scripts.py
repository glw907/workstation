"""Tests for claude-task-watch and claude-task-close, run with fake gh, git, claude, and claude-sessions on PATH.

The fakes keep one repo in a JSON file: a command that removes something removes it there, so a second run sees it gone.
"""

import json
import os
import subprocess
from pathlib import Path

import pytest

BIN = Path(__file__).resolve().parent.parent / "bin/.local/bin"
REPO = "glw907/scratch"
MAIN = "/repo"
TREE = "/repo/.claude/worktrees/demo"
BRANCH = "worktree-demo"
HEAD = "a" * 40
OTHER = "b" * 40

FAKE = r'''#!/usr/bin/env python3
import json, os, sys
path = os.environ["FAKE_STATE"]
state = json.load(open(path))
tool, argv = os.path.basename(sys.argv[0]), sys.argv[1:]
if argv[:1] == ["-C"]:
    where, argv = argv[1], argv[2:]
call = " ".join([tool, *argv])
state["calls"].append(call)
for prefix, change in state["after"].items():
    state.update(change if call.startswith(prefix) else {})
out, code = "", 0
if state["fail"] and call.startswith(state["fail"]):
    code = 1
elif tool == "claude-sessions":
    out = json.dumps(state["reads"].pop(0) if state["reads"] else state["rows"])
elif tool == "gh":
    out = f"{state['pr']} worktree-demo {'a' * 40}"
elif call.startswith("claude rm"):
    state["rows"] = [r for r in state["rows"] if r["id"] != argv[1]]
elif call.startswith("git remote get-url"):
    out = "https://github.com/glw907/scratch.git"
elif call.startswith("git worktree list"):
    out = "worktree /repo\nHEAD 0\nbranch refs/heads/main\n"
    if state["tree"]:
        out += f"\nworktree /repo/.claude/worktrees/demo\nHEAD 0\n{state['tree']}\n"
        out += "locked claude session\n" if state["locked"] else ""
elif call.startswith("git worktree unlock"):
    state["locked"] = False
elif call.startswith("git worktree remove"):
    code = 1 if state["locked"] else 0
    state["tree"] = state["tree"] if code else None
elif call.startswith("git show-ref"):
    code = 0 if state["branch"] else 1
elif call.startswith("git rev-parse"):
    out = state["branch"]
elif call.startswith("git branch -d"):
    state["branch"] = None
elif call.startswith("git ls-remote"):
    out = f"{state['remote']}\trefs/heads/worktree-demo" if state["remote"] else ""
elif call.startswith("git push origin --delete"):
    state["remote"] = None
elif call.startswith("git status"):
    out = state["dirty"] if where.endswith("/demo") and argv == ["status", "--porcelain"] else ""
json.dump(state, open(path, "w"))
print(out, end="\n" if out else "")
sys.exit(code)
'''

STOP, RM = "claude stop abc123", "claude rm abc123"
UNLOCK, REMOVE = f"git worktree unlock {TREE}", f"git worktree remove {TREE}"
BRANCH_D, PUSH = f"git branch -d {BRANCH}", f"git push origin --delete {BRANCH}"
CHANGES = ("claude ", "git worktree unlock", "git worktree remove", "git branch", "git push")


def row(state="done", alive=True, **extra):
    """Return one claude-sessions row for the demo task."""
    return {"id": "abc123", "name": "demo", "state": state, "alive": alive, "worktree": TREE, "startedAt": 2} | extra


class Fake:
    def __init__(self, tmp_path):
        self.bin, self.path, self.home = tmp_path / "bin", tmp_path / "state.json", tmp_path
        self.bin.mkdir()
        for tool in ("gh", "git", "claude", "claude-sessions", "sleep"):
            (self.bin / tool).write_text(FAKE)
            (self.bin / tool).chmod(0o755)
        self.set(calls=[], reads=[], rows=[row()], pr="MERGED", tree=f"branch refs/heads/{BRANCH}", locked=True,
                 branch=HEAD, remote=HEAD, dirty="", fail="", after={})

    def state(self):
        return json.loads(self.path.read_text())

    def set(self, **values):
        """Change the shared state."""
        old = self.state() if self.path.exists() else {}
        self.path.write_text(json.dumps(old | values))

    def run(self, script, *args):
        """Run a script with the fakes first on PATH."""
        env = os.environ | {"PATH": f"{self.bin}:{os.environ['PATH']}", "FAKE_STATE": str(self.path),
                            "HOME": str(self.home)}
        return subprocess.run([str(BIN / script), *args], capture_output=True, text=True, env=env, timeout=60)

    def close(self, *flags):
        return self.run("claude-task-close", REPO, "7", *flags)

    def changes(self):
        """Return the calls that change something, in order."""
        return [call for call in self.state()["calls"] if call.startswith(CHANGES)]


@pytest.fixture
def fake(tmp_path):
    return Fake(tmp_path)


def test_close_runs_every_step_in_order_and_prints_each(fake):
    done = fake.close()
    assert done.returncode == 0, done.stderr
    assert fake.changes() == [STOP, RM, UNLOCK, REMOVE, BRANCH_D, PUSH]
    assert [line.replace(f"git -C {MAIN} ", "git ") for line in done.stdout.splitlines()] == [
        f"+ {call}" for call in fake.changes()]


@pytest.mark.parametrize(("change", "reason"), [
    ({"pr": "OPEN"}, "is OPEN, not MERGED"),
    ({"pr": "CLOSED"}, "is CLOSED, not MERGED"),
    ({"remote": OTHER}, "isn't at"),
    ({"fail": "git merge-base"}, "isn't part of the merged head"),
    ({"tree": "detached"}, f"isn't on {BRANCH}"),
])
def test_close_refuses_an_unmerged_pull_request_or_work_past_it(fake, change, reason):
    fake.set(**change)
    done = fake.close()
    assert done.returncode == 1 and reason in done.stderr
    assert fake.changes() == []


def test_close_keeps_a_remote_branch_the_session_pushed_to_before_its_stop(fake):
    fake.set(after={STOP: {"remote": OTHER}})
    done = fake.close()
    assert done.returncode == 1 and "isn't at" in done.stderr
    assert PUSH not in fake.changes() and "push origin" not in done.stderr


def test_send_back_keeps_the_remote_branch(fake):
    fake.set(pr="OPEN")
    assert fake.close("--send-back").returncode == 0
    assert fake.changes() == [STOP, RM, UNLOCK, REMOVE, BRANCH_D]
    assert fake.state()["remote"] == HEAD


@pytest.mark.parametrize("change", [{"dirty": " M a.py"}, {"branch": OTHER}, {"remote": None}])
def test_send_back_refuses_work_the_remote_lacks(fake, change):
    fake.set(pr="OPEN", **change)
    assert fake.close("--send-back").returncode == 1
    assert fake.changes() == []


def test_a_failing_step_stops_and_prints_the_steps_left(fake):
    fake.set(fail="git worktree remove")
    done = fake.close()
    assert done.returncode == 1
    assert fake.changes() == [STOP, RM, UNLOCK, REMOVE]
    left = done.stderr.split("pass their check:")[1]
    assert [line.strip().replace(f"git -C {MAIN} ", "git ") for line in left.strip().splitlines()] == [
        REMOVE, BRANCH_D, PUSH]


def test_dry_run_prints_the_steps_and_runs_nothing(fake):
    done = fake.close("--dry-run")
    assert done.returncode == 0 and done.stdout.count("would run: ") == 6
    assert fake.changes() == []


def test_a_second_run_is_safe(fake):
    fake.close()
    done = fake.close()
    assert done.returncode == 0 and "nothing left to close" in done.stdout
    assert len(fake.changes()) == 6


def test_close_skips_what_claude_rm_removed_and_a_dead_session_stop(fake):
    fake.set(after={RM: {"tree": None, "branch": None}}, rows=[row(alive=False, worktree="/repo/.claude/worktrees/other", id="zzz"),
                                      row(alive=False)])
    assert fake.close().returncode == 0
    assert fake.changes() == [RM, PUSH]


def test_watch_exits_0_when_the_newest_row_stops_working(fake):
    old = row(id="old", startedAt=1)
    fake.set(reads=[[], [old, row("working")], [old, row("blocked")]])
    done = fake.run("claude-task-watch", "demo", "5")
    assert (done.returncode, done.stdout) == (0, "")
    assert fake.state()["calls"].count("sleep 60") == 2


def test_watch_exits_3_with_the_id_once_the_clause_passed_and_never_stops(fake):
    fake.set(rows=[row("done", id="old", startedAt=1), row("working")])
    done = fake.run("claude-task-watch", "demo", "0")
    assert (done.returncode, done.stdout) == (3, "abc123\n")
    assert fake.changes() == []


@pytest.mark.parametrize("args", [("claude-task-watch", "demo"), ("claude-task-watch", "demo", "soon"),
                                  ("claude-task-close", REPO), ("claude-task-close", REPO, "7", "--now")])
def test_a_usage_error_exits_2(fake, args):
    assert fake.run(*args).returncode == 2
    assert fake.changes() == []
