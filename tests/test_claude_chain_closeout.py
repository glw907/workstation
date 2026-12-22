"""Tests for claude-chain-closeout, run in real git repos with the other tools faked on PATH.

Each fake logs its call to one file. `gh` prints the merged pull requests of the --repo it is asked for.
"""

import json
import os
import re
import subprocess
from datetime import date
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parent.parent / "bin/.local/bin/claude-chain-closeout"
REPO = "glw907/scratch"
SPEC = "area/specs/2026-01-02-demo-spec.md"
NEXT = "area/specs/2026-01-03-after-design.md"
TODAY = date.today().isoformat()

FAKE = r'''#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
state = json.loads(Path(os.environ["FAKE_STATE"]).read_text())
tool, argv = os.path.basename(sys.argv[0]), sys.argv[1:]
with open(os.environ["FAKE_CALLS"], "a") as calls:
    calls.write(" ".join([tool, *argv]) + "\n")
if tool == "gh":
    print(json.dumps(state["merged"].get(argv[argv.index("--repo") + 1], [])))
elif tool == "claude-sessions":
    print(json.dumps(state["rows"]))
if tool in state["fail"]:
    print(f"{tool} says no", file=sys.stderr)
    sys.exit(1)
'''

SPEC_TEXT = f"""# Demo

Initiative: area
Status: approved 2026-01-02, Geoff: "go"
Next: {NEXT}

## Backlog sweep

#7 folds into `one`, #8 into `two`. #9 and #10 stay.
- Fold: #11, and
  #12(e). It rewords #13 and folds #14's first half.

| Item | Verdict | Where |
| --- | --- | --- |
| #15 | Fold | task one |
| #16 | Keep | later |

## Task 1

Name: one

## Task 2

Name: two
Parent: one
"""

STATUS_TEXT = "# Status\n\n## Current state\n\n- A thing holds.\n\n## Open steps\n\n- A step.\n"

FINDINGS = """## Findings outside the task

- `a.py:3` drops
  the last line.
- `b.py` leaks a name. (barred)

From spec {spec}, task two.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
"""


def git(where, *args):
    return subprocess.run(["git", "-C", str(where), *args], capture_output=True, text=True, check=True).stdout.strip()


def body(task, spec=SPEC):
    return f"What landed.\n\n## Findings outside the task\n\n- None.\n\nFrom spec {spec}, task {task}.\n"


class World:
    """A spec repo, a code repo, their origins, and the faked tools."""

    def __init__(self, tmp_path):
        self.tmp, self.calls_file = tmp_path, tmp_path / "calls"
        self.bin = tmp_path / "bin"
        self.bin.mkdir()
        for tool in ("gh", "claude-sessions", "claude-task-close", "claude-notify", "claude-as",
                     "claude-worktree-busy"):
            (self.bin / tool).write_text(FAKE)
            (self.bin / tool).chmod(0o755)
        self.env = os.environ | {
            "PATH": f"{self.bin}:{os.environ['PATH']}", "HOME": str(tmp_path), "FAKE_CALLS": str(self.calls_file),
            "FAKE_STATE": str(tmp_path / "state.json")}
        (tmp_path / ".gitconfig").write_text("[init]\ndefaultBranch = main\n")
        self.specs = self.repo("notes", {SPEC: SPEC_TEXT, NEXT: "# After\n\nStatus: approved 2026-01-02\n"})
        self.code = self.repo("scratch", {"docs/STATUS.md": STATUS_TEXT})
        self.state = {"rows": [], "fail": [], "merged": {REPO: [
            {"number": 5, "body": FINDINGS.format(spec=SPEC)}, {"number": 4, "body": body("one")},
            {"number": 3, "body": body("one", "area/specs/2026-01-01-old-spec.md")}]}}

    def repo(self, name, files):
        """Make a checkout under the fake home with a bare origin that holds the files."""
        place, origin = self.tmp / name, self.tmp / "origin/glw907" / f"{name}.git"
        for args in (["init", "-q", "--bare", str(origin)], ["clone", "-q", str(origin), str(place)]):
            subprocess.run(["git", *args], check=True, capture_output=True, env=self.env)
        git(place, "config", "user.name", "T")
        git(place, "config", "user.email", "t@example.com")
        for path, text in files.items():
            (place / path).parent.mkdir(parents=True, exist_ok=True)
            (place / path).write_text(text)
        git(place, "add", *files)
        git(place, "commit", "-q", "-m", "Start")
        git(place, "push", "-q", "origin", "main")
        git(place, "remote", "set-head", "origin", "main")
        return place

    def run(self, *flags):
        (self.tmp / "state.json").write_text(json.dumps(self.state))
        return subprocess.run([str(SCRIPT), str(self.specs / SPEC), "--repo", REPO, "--checkout", str(self.code),
                               *flags], capture_output=True, text=True, env=self.env, timeout=60)

    def calls(self, tool):
        """Return the calls made to one tool, in order."""
        lines = self.calls_file.read_text().splitlines() if self.calls_file.exists() else []
        return [line for line in lines if line.split()[0] == tool]

    def heads(self):
        return [git(place, "rev-parse", ref) for place in (self.specs, self.code) for ref in ("HEAD", "origin/main")]

    def published(self, place, path):
        """Return a file as the bare origin holds it."""
        return git(self.tmp / "origin/glw907" / f"{place.name}.git", "show", f"main:{path}")


@pytest.fixture
def world(tmp_path):
    return World(tmp_path)


def refused(world, reason):
    """Check that a run exits 1 with the reason and changes nothing."""
    before = world.heads()
    done = world.run("--next")
    assert done.returncode == 1 and reason in done.stderr and "nothing was changed" in done.stderr
    assert world.heads() == before
    assert not (world.calls("claude-task-close") + world.calls("claude-notify") + world.calls("claude-as"))


def test_it_closes_each_task_and_publishes_both_records(world):
    done = world.run()
    assert done.returncode == 0, done.stderr
    assert world.calls("claude-task-close") == [f"claude-task-close {REPO} 4", f"claude-task-close {REPO} 5"]
    assert f'Status: done {TODAY}, approved 2026-01-02, Geoff: "go"\n' in world.published(world.specs, SPEC)
    assert (f"- A thing holds.\n- The chain of `{SPEC}` is done: all 2 tasks merged by {TODAY}.\n\n## Open steps"
            in world.published(world.code, "docs/STATUS.md"))
    assert not world.calls("claude-notify") and not world.calls("claude-as")


def test_it_refuses_while_a_task_is_open(world):
    del world.state["merged"][REPO][0]
    refused(world, "no merged pull request in glw907/scratch for two")


def test_a_pull_request_in_another_repo_counts_for_nothing(world):
    world.state["merged"]["glw907/other"] = [world.state["merged"][REPO].pop(0)]
    refused(world, "for two")


def test_a_quoted_from_spec_line_counts_for_nothing(world):
    world.state["merged"][REPO][0]["body"] = f"```\nFrom spec {SPEC}, task two.\n```\n"
    refused(world, "for two")


def test_it_refuses_a_spec_that_origin_does_not_hold_as_approved(world):
    path = world.specs / SPEC
    path.write_text(SPEC_TEXT.replace("Status: approved", "Status: proposed"))
    git(world.specs, "commit", "-q", "-am", "Propose")
    git(world.specs, "push", "-q", "origin", "main")
    path.write_text(SPEC_TEXT)
    refused(world, "reads Status: proposed")


def test_it_refuses_a_checkout_of_another_repo(world):
    world.code = world.specs
    refused(world, "isn't a checkout of glw907/scratch")


def test_dry_run_prints_the_commands_and_changes_nothing(world):
    before = world.heads()
    done = world.run("--dry-run", "--next")
    assert done.returncode == 0, done.stderr
    # Two closes, two commits, two pushes, the notice, and the next chain.
    assert done.stdout.count("would run: ") == 8 and "\n+ " not in done.stdout
    assert world.heads() == before and not git(world.specs, "status", "--porcelain")
    assert not (world.calls("claude-task-close") + world.calls("claude-notify") + world.calls("claude-as"))


def test_it_prints_each_finding_but_a_barred_one(world):
    lines = [line for line in world.run().stdout.splitlines() if line.startswith("File: ")]
    assert lines == [f"File: {REPO}#5: `a.py:3` drops the last line."]


def test_findings_with_no_list_are_still_printed(world):
    world.state["merged"][REPO][1]["body"] = body("one").replace("- None.", "`c.py` is slow.\nVery.")
    assert f"File: {REPO}#4: `c.py` is slow. Very.\n" in world.run().stdout


def test_a_finding_beside_the_list_or_under_a_subheading_is_printed(world):
    world.state["merged"][REPO][1]["body"] = body("one").replace("- None.", (
        "The review left these.\n\n- `c.py` is slow.\n- `e.py` never reads `(barred)` marks.\n\n"
        "### Minor\n\n- `f.py` hangs.\n\n`g.py` leaks.\n\n## Next\n\n- Not one."))
    lines = [line for line in world.run().stdout.splitlines() if line.startswith(f"File: {REPO}#4")]
    assert [line.split(": ", 2)[2] for line in lines] == [
        "The review left these.", "`c.py` is slow.", "`e.py` never reads `(barred)` marks.", "`f.py` hangs.", "`g.py` leaks."]


def test_an_empty_bullet_stops_nothing(world):
    world.state["merged"][REPO][1]["body"] = body("one").replace("- None.", "- \n  `d.py` hangs.")
    assert f"File: {REPO}#4: `d.py` hangs.\n" in world.run().stdout


def test_it_prints_each_item_beside_a_fold_with_its_sentence(world):
    lines = re.findall(r"^Done: (#\d+), from: (.*)", world.run().stdout, re.MULTILINE)
    # #13 is only reworded, which the quoted sentence shows. #9, #10, and #16 share no sentence with a fold.
    assert [item for item, _ in lines] == ["#7", "#8", "#11", "#12", "#13", "#14", "#15"]
    assert lines[2][1] == "Fold: #11, and #12(e)."
    assert lines[4][1] == "It rewords #13 and folds #14's first half."


def test_a_second_run_repeats_no_commit(world):
    assert world.run().returncode == 0
    before = world.heads()
    done = world.run()
    assert done.returncode == 0 and done.stdout.count("already done: ") == 2
    assert world.heads() == before


def test_a_second_run_pushes_what_the_first_could_not(world):
    hook = world.tmp / "origin/glw907/notes.git/hooks/pre-receive"
    hook.write_text("#!/bin/sh\nexit 1\n")
    hook.chmod(0o755)
    done = world.run()
    assert done.returncode == 1 and "push --quiet origin main" in done.stderr
    assert "is done" in world.published(world.code, "docs/STATUS.md")
    hook.unlink()
    assert world.run().returncode == 0
    assert "Status: done" in world.published(world.specs, SPEC)
    assert git(world.specs, "rev-list", "--count", "HEAD") == "2"


def test_it_never_pushes_another_commit(world):
    (world.specs / "draft.md").write_text("draft\n")
    git(world.specs, "add", "draft.md")
    git(world.specs, "commit", "-q", "-m", "Draft")
    done = world.run()
    assert done.returncode == 1 and "isn't a closing one: Draft" in done.stderr
    assert "Status: approved" in world.published(world.specs, SPEC)


@pytest.mark.parametrize("case", ["edited", "branch", "busy"])
def test_a_checkout_in_use_keeps_its_record_as_it_is(world, case):
    if case == "edited":
        (world.specs / SPEC).write_text(SPEC_TEXT + "More.\n")
    elif case == "branch":
        git(world.specs, "switch", "-q", "-c", "side")
    else:
        world.state["fail"] = ["claude-worktree-busy"]
    before, text = world.heads()[:2], (world.specs / SPEC).read_text()
    done = world.run()
    assert done.returncode == 1 and "step failed" in done.stderr
    assert world.heads()[:2] == before and (world.specs / SPEC).read_text() == text
    assert "File: " in done.stdout


def test_a_refused_commit_puts_the_file_back(world):
    hook = world.specs / ".git/hooks/pre-commit"
    hook.write_text("#!/bin/sh\nexit 1\n")
    hook.chmod(0o755)
    assert world.run().returncode == 1
    assert (world.specs / SPEC).read_text() == SPEC_TEXT


def test_a_failed_cleanup_leaves_the_other_steps_running(world):
    world.state["fail"] = ["claude-task-close"]
    done = world.run()
    assert done.returncode == 1 and done.stderr.count("claude-task-close says no") == 2
    assert "Status: done" in world.published(world.specs, SPEC)


def test_a_repo_with_no_status_file_skips_the_line(world):
    git(world.code, "rm", "-q", "docs/STATUS.md")
    git(world.code, "commit", "-q", "-m", "Drop")
    git(world.code, "push", "-q", "origin", "main")
    done = world.run()
    assert done.returncode == 0 and "skipped: scratch has no docs/STATUS.md" in done.stdout


def test_next_sends_the_notice_and_starts_an_approved_spec(world):
    done = world.run("--next")
    assert done.returncode == 0, done.stderr
    assert world.calls("claude-notify") == ["claude-notify --chain done demo: 2 merged"]
    assert world.calls("claude-as") == [f"claude-as chain --tab {world.specs / NEXT}"]


def test_next_starts_no_unapproved_spec(world):
    (world.specs / NEXT).write_text("# After\n\nStatus: proposed\n")
    git(world.specs, "commit", "-q", "-am", "Propose")
    git(world.specs, "push", "-q", "origin", "main")
    done = world.run("--next")
    assert done.returncode == 0 and "reads Status: proposed" in done.stdout
    assert world.calls("claude-notify") and not world.calls("claude-as")


def test_next_starts_no_chain_twice(world):
    world.state["rows"] = [{"name": "after-chain", "alive": True}]
    done = world.run("--next")
    assert done.returncode == 0 and "after-chain already exists" in done.stdout
    assert not world.calls("claude-as")


@pytest.mark.parametrize("path", ["2026-01-03-after-design.md", "2026-01-03-after-spec.md", "after.md"])
def test_claude_as_gives_the_name_the_double_start_check_looks_for(world, path):
    (world.specs / path).write_text("# After\n\nStatus: approved 2026-01-02\n")
    env = {key: value for key, value in world.env.items() if key not in ("DISPLAY", "WAYLAND_DISPLAY")}
    done = subprocess.run([str(SCRIPT.with_name("claude-as")), "chain", "--tab", str(world.specs / path)],
                          capture_output=True, text=True, env=env, timeout=60)
    assert " --name after-chain " in done.stderr


def test_next_starts_the_chain_when_the_notice_fails(world):
    world.state["fail"] = ["claude-notify"]
    done = world.run("--next")
    assert done.returncode == 1 and "claude-notify says no" in done.stderr
    assert world.calls("claude-as")
