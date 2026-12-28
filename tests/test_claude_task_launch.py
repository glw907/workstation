"""Tests for claude-task-launch, run on a real git checkout with fake gh, claude, and claude-sessions on PATH."""

import json
import os
import shlex
import subprocess
import sys
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parent.parent / "bin/.local/bin/claude-task-launch"
REPO = "glw907/scratch"
OPENER = "Load `building-from-specs` first."
WORKFLOW = """\
name: CI
on:
  push:
  pull_request:
jobs:
  # the slow one
  build:
    name: "build: all" # shown
    timeout-minutes: 20
    steps:
      - timeout-minutes: 5
  lint:
    runs-on: ubuntu-latest
"""
FAKE = r'''#!/usr/bin/env python3
import json, os, sys
state = json.load(open(os.environ["FAKE_STATE"]))
tool, argv = os.path.basename(sys.argv[0]), sys.argv[1:]
with open(os.environ["FAKE_STATE"] + ".calls", "a") as log:
    log.write(json.dumps([tool, os.getcwd(), *argv]) + "\n")
if tool == "claude":
    sys.exit(state["claude"])
if tool == "claude-sessions":
    print(json.dumps(state["rows"])) or sys.exit(state["sessions"])
if argv[0] == "repo":
    print(json.dumps({"defaultBranchRef": {"name": "main"}}))
elif "--workflow" in argv:
    print(json.dumps([{"databaseId": 7}])) if "ci.yml" in argv else sys.exit("no pull request runs it")
elif argv[0] == "run":
    print(json.dumps([{"workflowName": n, "conclusion": c} for n, c in state["runs"]]))
else:
    print(json.dumps({"jobs": [{"name": n, "started_at": "2026-12-21T10:00:00Z",
                                "completed_at": f"2026-12-21T10:{m:02}:00Z"}
                               for n, m in state["jobs"]]}))
'''


def git(cwd, *args):
    subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.com", "-C", str(cwd), *args],
                   check=True, capture_output=True)


@pytest.fixture
def launch(tmp_path):
    """Return a function that launches with the given fake state, giving the result and the claude calls."""
    fakes, origin, repo = tmp_path / "fakes", tmp_path / REPO, tmp_path / "home/Projects/scratch"
    flows = repo / ".github/workflows"
    for folder in (fakes, origin, flows):
        folder.mkdir(parents=True)
    for tool in ("gh", "claude", "claude-sessions"):
        (fakes / tool).write_text(FAKE)
        (fakes / tool).chmod(0o755)
    git(origin, "init", "--bare", "-b", "main")
    git(repo, "init", "-b", "main")
    git(repo, "remote", "add", "origin", str(origin))
    (flows / "ci.yml").write_text(WORKFLOW)
    (flows / "nightly.yml").write_text(WORKFLOW.replace("  pull_request:\n", ""))
    git(repo, "add", ".github")
    git(repo, "commit", "-m", "Start")
    git(repo, "push", "-u", "origin", "main")
    state_file, log = tmp_path / "state.json", tmp_path / "state.json.calls"
    env = {**os.environ, "PATH": f"{fakes}:{os.environ['PATH']}", "HOME": str(tmp_path / "home"),
           "FAKE_STATE": str(state_file)}

    def run(*flags, goal="Build it.", spec="# Spec\n", host="thinkpad-x1", ahead=False, **state):
        state_file.write_text(json.dumps({"rows": [], "sessions": 0, "claude": 0, "runs": [["CI", "success"]],
                                          "jobs": [["build: all", 16]], **state}))
        (tmp_path / "goal").write_text(goal + "\n")
        (tmp_path / "spec.md").write_text(spec)
        log.write_text("")
        if ahead:
            git(repo, "commit", "--allow-empty", "-m", "Local")
        result = subprocess.run(
            [sys.executable, "-I", str(SCRIPT), "--name", "demo", "--model", "opus", "--effort", "medium",
             "--goal-file", str(tmp_path / "goal"), "--spec", str(tmp_path / "spec.md"), "--repo", REPO, *flags],
            capture_output=True, text=True, check=False, cwd=tmp_path, env={**env, "WS_HOST": host})
        calls = [json.loads(line) for line in log.read_text().splitlines()]
        run.tools = [call[0] for call in calls]
        return result, [call[1:] for call in calls if call[0] == "claude"]
    run.repo = repo
    return run


def refused(launched, number, *read):
    """Assert that one check failed with exit 1, printed its number and what it read, and launched nothing."""
    result, calls = launched
    assert (result.returncode, calls, result.stdout) == (1, [], "")
    assert result.stderr.startswith(f"check {number}: ")
    assert [text for text in read if text not in result.stderr] == []


def test_launches_the_skill_line_from_the_main_checkout(launch):
    result, [[cwd, *line]] = launch(goal=f"/goal {OPENER} Build `it`,\nfor $5.", claude=5)
    skill = SCRIPT.parents[3] / "claude/.claude/skills/building-from-specs/SKILL.md"
    settings = line[line.index("--settings") + 1]
    assert result.returncode == 5, "the exit code is claude's"
    assert Path(cwd).samefile(launch.repo)
    assert f"--settings '{settings}'" in skill.read_text()
    assert line == ["--bg", "--name", "demo", "--model", "opus", "--effort", "medium", "--permission-mode", "auto",
                    "--settings", settings, f"/goal {OPENER} Build `it`,\nfor $5."]


def test_check_3_newest_run_is_red(launch):
    refused(launch(runs=[["CI", "success"], ["e2e", "timed_out"], ["CI", "failure"]]), 3, "e2e timed_out", "main")


@pytest.mark.parametrize("job", ["build: all", "build: all (22, linux)"])
def test_check_3_job_is_over_80_percent(launch, job):
    refused(launch(jobs=[["lint", 50], ["gone", 59], [job, 17]]), 3, f"ci.yml job {job} took 17.0 of its 20", "run 7")


@pytest.mark.parametrize(("spec", "code"), [
    (f"- It has no CI. This spec waives {REPO} at launch check 3.", 0),
    (f"This spec waives `{REPO}` at\n  launch check 3. The gate runs.", 0),
    (f"This spec waives {REPO}-two at launch check 3.", 1),
    (f"This spec waives glw907/other at launch check 3. It changes {REPO}.", 1),
    (f"No check is waived for {REPO}, and launch check 3 cannot be waived.", 1),
    (f"This spec waives {REPO} at launch check 3 for a timeout.", 1),
    (f"```text\nThis spec waives {REPO} at launch check 3.\n```", 1),
])
def test_check_3_waiver(launch, spec, code):
    assert launch(spec=f"# Spec\n\n{spec}\n", runs=[["CI", "failure"]])[0].returncode == code


TASKS = [{"name": name, "state": "working", "clauseMin": 50} for name in "abcd"]
TABS = [{"name": "tick", "status": "busy", "clauseMin": None}, {"name": "tab", "status": "busy", "clauseMin": None}]
UNCOUNTED = [{"name": "eval", "state": "working", "clauseMin": 50, "parent": "a"},
             {"name": "old", "state": "done", "status": "busy", "clauseMin": 50},
             {"name": "chat", "state": "working", "clauseMin": None}]


@pytest.mark.parametrize(("trigger", "code"), [
    ("on: pull_request", 1), ("on: [push, pull_request]", 1), ("on: pull_request_target", 0)])
def test_check_3_reads_only_pull_request_workflows(launch, trigger, code):
    flow = f"{trigger}\njobs:\n  build:\n    timeout-minutes: 7.5\n"
    (launch.repo / ".github/workflows/ci.yml").write_text(flow)
    git(launch.repo, "commit", "-am", "Change the trigger")
    git(launch.repo, "push")
    assert launch(jobs=[["build", 7]])[0].returncode == code


def test_check_4_counts_working_sessions_on_pavilion(launch):
    assert launch(rows=TASKS)[0].returncode == 0, "the limit is pavilion's"
    refused(launch(sessions=2), 4, "`claude-sessions` exited 2")
    assert launch(rows=TASKS[:3] + UNCOUNTED, host="pavilion")[0].returncode == 0


def test_check_4_refuses_at_four_task_sessions_and_names_them(launch):
    launched = launch(rows=[*TABS, *TASKS, *UNCOUNTED], host="pavilion")
    refused(launched, 4, "4 task sessions are working")
    assert launched[0].stderr.endswith("fewer than 4: a, b, c, d\n")


def test_check_4_passes_three_task_sessions_and_two_busy_tabs(launch):
    assert launch(rows=TASKS[:3] + TABS, host="pavilion")[0].returncode == 0


def test_check_4_never_counts_a_tab(launch):
    assert launch(rows=TABS * 3, host="pavilion")[0].returncode == 0


def test_check_5_main_checkout_is_ahead(launch):
    refused(launch(ahead=True), 5, "[ahead 1]")


def test_check_6_goal_length_at_the_limit(launch):
    room = 8000 - len(OPENER) - 1
    assert launch("--print", goal="x" * room)[0].returncode == 0
    refused(launch(goal="x" * (room + 1)), 6, "8001 characters, over 8000")


def test_tick_skips_check_3_and_launches_past_a_local_commit(launch):
    result, [call] = launch("--tick", ahead=True, runs=[["CI", "failure"]])
    assert result.returncode == 0 and "gh" not in launch.tools
    assert call[-1] == f"/goal {OPENER} Leave the main checkout's local commits alone. Build it."


def test_print_gives_the_line_and_launches_nothing(launch):
    result, calls = launch("--print", goal="Build `it`.")
    line = shlex.split(result.stdout)
    assert (result.returncode, calls, line[0], line[-1]) == (0, [], "claude", f"/goal {OPENER} Build `it`.")
