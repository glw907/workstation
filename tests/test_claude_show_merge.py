"""Tests for claude-show-merge, driven by subprocess with fake gh and claude on PATH.

The script reads sessions through the claude-sessions beside it, which calls the fake claude.
"""

import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path, PurePosixPath

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "bin/.local/bin/claude-show-merge"
SITE_PASS = ROOT / "claude/.claude/skills/site-pass/SKILL.md"
DOTFILES_PASS = ROOT / ".claude/skills/dotfiles-pass/SKILL.md"
SETTINGS = ROOT / "claude/.claude/settings.json"
CAIRN_BUILD = Path.home() / "Projects/cairn-cms/.claude/skills/cairn-build/SKILL.md"
DUBPLATE_BUILD = Path.home() / "Projects/dubplate/.claude/skills/dubplate-build/SKILL.md"
DUBPLATE_CHECK = Path.home() / "Projects/dubplate/scripts/check.sh"
HOUSEHOLD_ROLES = Path.home() / "Projects/household-it/roles"
# A role left off household-it's list, with the reason.
EXEMPT_ROLES = {"health": "posts a heartbeat, and holds no mail, files, photos, or user sign-in"}

REPO = "glw907/cc-desk-scratch"
# The two commits of the `checkout` fixture, whose hashes its fixed dates and names decide.
BASE = "46b1377ff362b6ddbf25752815fbf1e84417c8af"
HEAD = "dcfbe886961fb4d45d5c58201e047c141912b315"
PARENT_HEAD = "b" * 40
MERGE_COMMIT = "c" * 40
CHECKS = ["task-session", "repo", "earlier-result", "spec", "session", "pull-request", "ci",
          "review", "body", "files", "size", "current"]

# The spec's table row for glw907/workstation, every glob and script path written out.
WORKSTATION_ASK_ONLY = [
    "claude/.claude/settings.json", "claude/.claude/CLAUDE.md", "claude/.claude/rules/**",
    "claude/.claude/tooling/**", "claude/.claude/skills/building-from-specs/**",
    "claude/.claude/skills/cairn-pass/**", "claude/.claude/skills/site-pass/**",
    "claude/.claude/skills/proton-pass/**", "claude/.claude/skills/bluefin-admin/**",
    "claude/.claude/skills/claude-infra/**", "claude/.claude/docs/bluefin-admin/secrets.md",
    "claude/.claude/docs/bluefin-admin/software-tiers.md",
    "claude/.claude/docs/bluefin-admin/calm-desktop.md",
    "claude/.claude/docs/bluefin-admin/google-workspace.md",
    ".claude/skills/dotfiles-pass/**", ".github/**", "scripts/**", "secrets/**", "bash/.bashrc",
    "bluefin/**", "git/.gitconfig", "systemd/.config/systemd/user/**", "claude/.claude/agents/**",
    "claude/.claude/gather-dotfiles.sh",
    "bin/.local/bin/claude-awake-touch", "bin/.local/bin/claude-block-pass",
    "bin/.local/bin/claude-context-budget", "bin/.local/bin/claude-denied-log",
    "bin/.local/bin/claude-git-guard", "bin/.local/bin/claude-memory-write-check",
    "bin/.local/bin/claude-notify", "bin/.local/bin/claude-secret-guard",
    "bin/.local/bin/claude-tail-guard", "bin/.local/bin/claude-tierguard",
    "bin/.local/bin/claude-pass", "bin/.local/bin/ws-pass-key", "bin/.local/bin/pass-count",
    "bin/.local/bin/pass-access", "bin/.local/bin/pass-sitting", "bin/.local/bin/check-drift",
    "bin/.local/bin/claude-askpass", "bin/.local/bin/claude-sudo-setup",
    "bin/.local/bin/claude-sudo-clear", "bin/.local/bin/secret-receive",
    "bin/.local/bin/claude-show-merge", "bin/.local/bin/cairn-run-gate", "bin/.local/bin/ci-green",
    "bin/.local/bin/ci-green-lib.mjs", "bin/.local/bin/claude-sessions",
    "bin/.local/bin/claude-kill", "bin/.local/bin/claude-deny-guard",
    "bin/.local/bin/claude-respawn-idle", "bin/.local/bin/claude-pool",
    "bin/.local/bin/claude-as", "bin/.local/bin/task-report",
    "bin/.local/bin/claude-task-close", "bin/.local/bin/claude-task-launch",
    "bin/.local/bin/claude-task-watch", "bin/.local/bin/claude-chain-stops",
    "bin/.local/bin/claude-chain-closeout", "bin/.local/bin/workstation-install",
    "bin/.local/bin/workstation-update",
]
SITES = {"ecxc-ski": "ecxc-ski", "907-life-legacy": "907-life",
         "aksailingclub-org": "aksailingclub-org", "cairn-pub": "cairn-pub"}
SESSION_FILES = [".claude/**", "CLAUDE.md", "**/CLAUDE.md"]
# The repos whose lists the ask-only-lists task added.
ADDED_REPOS = ["glw907/dubplate", "glw907/household-it", "glw907/cc-desk", "glw907/standards"]

FAKE_GH = r'''#!/usr/bin/env python3
import json, os, sys
state = json.load(open(os.environ["FAKE_STATE"]))
argv = sys.argv[1:]
with open(os.environ["FAKE_LOG"], "a") as log:
    log.write(json.dumps(argv) + "\n")
joined = " ".join(argv)
for prefix in state.get("fail", []):
    if joined.startswith(prefix):
        sys.stderr.write("HTTP 502: Bad Gateway\n")
        sys.exit(1)
if argv[:2] == ["repo", "view"]:
    print(json.dumps({"defaultBranchRef": {"name": state["default"]}}))
elif argv[:2] == ["pr", "view"]:
    pr = state["prs"][argv[2]]
    fields = argv[argv.index("--json") + 1].split(",")
    if "mergeCommit" in fields:
        pr = dict(pr, mergeCommit={"oid": state["merge_commit"]})
    print(json.dumps({field: pr.get(field) for field in fields}))
elif argv[:2] == ["pr", "checks"]:
    checks = state["checks"]
    if "--json" in argv:
        print(json.dumps(checks["json"]))
        sys.exit(0)
    sys.stdout.write(checks.get("stdout", ""))
    sys.stderr.write(checks.get("stderr", ""))
    sys.exit(checks.get("exit", 0))
elif argv[:2] == ["run", "list"]:
    assert argv[argv.index("--branch") + 1] == state["default"]
    assert argv[argv.index("--status") + 1] == "completed"
    print(json.dumps(state["runs"].get(argv[argv.index("--workflow") + 1], [])))
elif argv[:2] == ["run", "view"]:
    print(json.dumps({"jobs": state["jobs"][argv[2]]}))
elif argv[:2] == ["pr", "merge"]:
    head = argv[argv.index("--match-head-commit") + 1]
    if head != state.get("merge_head", state["prs"][argv[2]]["headRefOid"]):
        sys.stderr.write("GraphQL: Head branch was modified. Review and try the merge again.\n")
        sys.exit(1)
elif argv[:2] == ["pr", "comment"]:
    pass
elif argv[0] == "api" and argv[1].endswith("/files"):
    for page in state["files"]:
        print(json.dumps(page))
elif argv[0] == "api" and "/compare/" in argv[1]:
    print(json.dumps(state["compare"]))
else:
    sys.stderr.write("fake gh: unknown call " + joined + "\n")
    sys.exit(4)
'''

FAKE_CLAUDE = r'''#!/usr/bin/env python3
import json, os, pathlib, sys, time
state = json.load(open(os.environ["FAKE_STATE"]))
if sys.argv[1] == "-p":
    review, here = state["review"], pathlib.Path(os.environ["FAKE_STATE"]).parent
    with open(here / "reviews.log", "a") as log:
        log.write(json.dumps({
            "argv": sys.argv[1:], "cwd": os.getcwd(), "stdin": os.readlink("/proc/self/fd/0"),
            "key": "ANTHROPIC_API_KEY" in os.environ,
            "parent": pathlib.Path(f"/proc/{os.getppid()}/cmdline").read_text().split("\0")}) + "\n")
    end = time.time() + 30
    while review is None and here.exists() and not (here / "release").exists() and time.time() < end:
        time.sleep(0.02)
    if review:
        sys.stdout.write(review["out"])
        sys.stderr.write(review["err"])
    sys.exit(review["exit"] if review else 1)
if sys.argv[1:] != ["agents", "--json", "--all"] or state.get("agents_fail"):
    sys.stderr.write("claude: could not list agents\n")
    sys.exit(1)
print(json.dumps(state["agents"]))
'''

SPEC = """# Spec: demo

Status: {status}

## Task 1: demo

Name: demo
Tier: {tier}
Files: `show/*.txt`

The task writes show files.

```text
Name: demo
Tier: ask
```

## Task 2: other

Name: other
Tier: ask
Files: `other/**`
"""


def git(repo: Path, *args: str, date: str | None = None) -> None:
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    if date:
        env.update(GIT_AUTHOR_DATE=date, GIT_COMMITTER_DATE=date)
    subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True, env=env)


class Fixture:
    """One pull request whose every check passes until a test changes a part of it."""

    def __init__(self, tmp: Path, checkout: Path):
        self.tmp = tmp
        self.checkout = tmp / "checkout"
        shutil.copytree(checkout, self.checkout, symlinks=True)
        self.bin = tmp / "bin"
        self.bin.mkdir()
        for name, text in (("gh", FAKE_GH), ("claude", FAKE_CLAUDE)):
            (self.bin / name).write_text(text)
            (self.bin / name).chmod(0o755)
        self.specs = tmp / "specs"
        self.specs.mkdir()
        git(self.specs, "init", "-q", "-b", "main")
        git(self.specs, "config", "user.email", "t@example.com")
        git(self.specs, "config", "user.name", "T")
        self.spec = self.specs / "spec.md"
        self.commit_spec("approved by Geoff on 2026-11-01.", "show", "2026-11-01T00:00:00Z")
        self.state_dir = tmp / "state"
        self.log = tmp / "gh.log"
        self.repo = REPO
        self.env_extra: dict[str, str] = {}
        self.state = {
            "default": "main",
            "prs": {"7": {"state": "OPEN", "isDraft": False, "mergeable": "MERGEABLE",
                          "baseRefName": "main", "baseRefOid": BASE, "headRefOid": HEAD,
                          "createdAt": "2026-11-10T00:00:00Z", "body": self.body()}},
            "checks": {"exit": 0, "stdout": "gate\tpass\t1m\thttps://x\n"},
            "files": [[{"filename": "show/a.txt", "status": "added", "additions": 3,
                       "deletions": 1}]],
            "compare": {"files": [{"filename": "README.md"}]},
            "merge_commit": MERGE_COMMIT,
            "agents": [{"name": "demo", "state": "failed", "startedAt": 1},
                       {"name": "demo", "state": "done", "startedAt": 2},
                       {"name": "other", "state": "working", "startedAt": 3}],
            "fail": [],
            "runs": {},
            "jobs": {},
            # None holds a review open until the test ends.
            "review": None,
        }

    def commit_spec(self, status: str, tier: str, date: str) -> None:
        self.commit_text(SPEC.format(status=status, tier=tier), date)

    def commit_text(self, text: str, date: str) -> None:
        self.spec.write_text(text)
        git(self.specs, "add", self.spec.name)
        git(self.specs, "commit", "-q", "-m", "spec", date=date)

    def body(self, first: str = "Demo landed.", extra: str = "") -> str:
        score = json.dumps({"planPathMin": 20, "verdict": "accept", "openFindings": 0, "unmet": 0,
                            "reviewedSha": HEAD})
        return (f"{first}\n\nFrom spec {self.spec}, task demo.\n{extra}\n"
                f"<!-- task-score {score} -->\n")

    @property
    def pr(self) -> dict:
        return self.state["prs"]["7"]

    def run(self, *args: str) -> subprocess.CompletedProcess:
        state_file = self.tmp / "state.json"
        state_file.write_text(json.dumps(self.state))
        env = {key: value for key, value in os.environ.items()
               if not key.startswith("GIT_") and key != "CLAUDE_TASK_SESSION"}
        env.update(PATH=f"{self.bin}:{env['PATH']}", XDG_STATE_HOME=str(self.state_dir),
                   FAKE_STATE=str(state_file), FAKE_LOG=str(self.log),
                   CLAUDE_SESSIONS_JOBS=str(self.tmp / "jobs"), **self.env_extra)
        argv = list(args) or [self.repo, "7", "--spec", str(self.spec), "--task", "demo"]
        if self.repo != REPO:
            git(self.checkout, "config", "remote.origin.url", f"git@github.com:{self.repo}.git")
        return subprocess.run([str(SCRIPT), *argv], capture_output=True, text=True, env=env,
                              cwd=self.checkout, check=False, timeout=60)

    def rows(self) -> list[dict]:
        path = self.state_dir / "claude-show-merge.jsonl"
        return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []

    def calls(self) -> list[list[str]]:
        if not self.log.exists():
            return []
        return [json.loads(line) for line in self.log.read_text().splitlines()]


@pytest.fixture(scope="session")
def checkout(tmp_path_factory):
    """Build the pull request's repo once, with a base commit and a head commit."""
    root = tmp_path_factory.mktemp("repo")
    git(root, "init", "-q", "-b", "main", "--template=")
    for name, value in (("user.email", "t@example.com"), ("user.name", "T"),
                        ("commit.gpgsign", "false"),
                        ("remote.origin.url", f"https://github.com/{REPO}.git")):
        git(root, "config", name, value)

    def commit(message: str) -> str:
        git(root, "add", ".")
        git(root, "commit", "-q", "-m", message, date="2026-11-02T00:00:00Z")
        return (root / ".git/refs/heads/main").read_text().strip()

    (root / "show").mkdir()
    (root / "README.md").write_text("base\n")
    assert commit("base") == BASE
    (root / "show/a.txt").write_text("a\n")
    (root / "show/link").symlink_to("/etc/hostname")
    assert commit("head") == HEAD
    return root


@pytest.fixture
def fx(tmp_path, checkout):
    yield Fixture(tmp_path, checkout)
    (tmp_path / "release").touch()


def verdicts(stdout: str) -> dict[str, str]:
    """Map each check to its printed line."""
    found = {}
    for printed in stdout.splitlines():
        match = re.match(r"(pass|fail|wait) ([\w-]+)", printed)
        if match and match.group(2) in CHECKS:
            found[match.group(2)] = printed
    return found


def assert_only(result, check: str, word: str = "fail") -> str:
    """Assert that every check printed a line and only `check` printed `word`; return its line."""
    lines = verdicts(result.stdout)
    assert sorted(lines) == sorted(CHECKS), result.stdout
    for name, printed in lines.items():
        if name == check:
            assert printed.startswith(f"{word} {check}: "), result.stdout
        else:
            assert printed == f"pass {name}", result.stdout
    return lines[check]


def test_help_names_every_option():
    out = subprocess.run([str(SCRIPT), "--help"], capture_output=True, text=True, check=True).stdout
    for option in ("--spec", "--task", "--terms", "--dry-run", "--report", "--ask-only"):
        assert option in out


@pytest.mark.parametrize("repo", ["glw907/workstation", "glw907/cairn-cms", "glw907/ecxc-ski",
                                  "glw907/907-life-legacy", "glw907/aksailingclub-org",
                                  "glw907/cairn-pub", "glw907/cc-desk-scratch", *ADDED_REPOS])
def test_ask_only_lists_each_mapped_repo(repo):
    result = subprocess.run([str(SCRIPT), "--ask-only", repo], capture_output=True, text=True)
    assert result.returncode == 0
    assert result.stdout.strip()


@pytest.mark.parametrize("repo", ["glw907/no-such-repo", "glw907/907-life"])
def test_ask_only_refuses_an_unmapped_repo(repo):
    result = subprocess.run([str(SCRIPT), "--ask-only", repo], capture_output=True, text=True)
    assert result.returncode == 1
    assert result.stdout == ""


def ask_only(repo: str) -> list[str]:
    return subprocess.run([str(SCRIPT), "--ask-only", repo], capture_output=True, text=True,
                          check=True).stdout.splitlines()


def test_workstation_list_holds_the_spec_table():
    lines = ask_only("glw907/workstation")
    assert [glob for glob in WORKSTATION_ASK_ONLY if glob not in lines] == []


def test_workstation_list_holds_every_hook_script_settings_runs():
    hooks = json.dumps(json.loads(SETTINGS.read_text())["hooks"])
    names = set(re.findall(r"\b(claude-[\w-]+|cairn-[\w-]+)\b", hooks))
    scripts = {name for name in names if (ROOT / "bin/.local/bin" / name).exists()}
    assert scripts
    lines = ask_only("glw907/workstation")
    assert sorted(name for name in scripts if f"bin/.local/bin/{name}" not in lines) == []


def expand(glob: str) -> list[str]:
    """Write out the first brace group of a glob, recursively."""
    found = re.search(r"\{([^{}]*)\}", glob)
    if not found:
        return [glob]
    return [out for option in found.group(1).split(",")
            for out in expand(glob[:found.start()] + option + glob[found.end():])]


def test_workstation_list_holds_every_dotfiles_pass_secrets_script():
    text = DOTFILES_PASS.read_text()
    section = text.split("These paths touch secrets", 1)[1].split("A path in both", 1)[0]
    scripts = [path for raw in re.findall(r"`(bin/\.local/bin/[^`]+)`", section)
               for path in expand(raw)]
    assert len(scripts) >= 10
    lines = ask_only("glw907/workstation")
    assert [path for path in scripts if path not in lines] == []


def site_map() -> dict[str, list[str]]:
    """Read site-pass "Risk-class path map" into the globs for every site and each site's adds."""
    paragraph = SITE_PASS.read_text().split("**Risk-class path map**", 1)[1].split("\n\n", 1)[0]
    owner, found = "every", {"every": []}
    for match in re.finditer(r"([\w-]+) adds|`([^`]+)`", paragraph):
        if match.group(1):
            owner = match.group(1)
            found.setdefault(owner, [])
        elif match.group(2) in ("auth-data", "runner", "ordinary"):
            owner = "every" if match.group(2) == "runner" else owner
        else:
            found[owner].extend(expand(match.group(2)))
    return found


@pytest.mark.parametrize("key", sorted(SITES))
def test_site_lists_follow_site_pass(key):
    found = site_map()
    assert found["every"] and "aksailingclub-org" in found
    lines = ask_only(f"glw907/{key}")
    own = found.get(SITES[key], [])
    assert [glob for glob in found["every"] + own + SESSION_FILES if glob not in lines] == []
    others = {glob for site, globs in found.items() if site not in ("every", SITES[key])
              for glob in globs} - set(found["every"]) - set(own)
    assert sorted(others & set(lines)) == []


def test_cairn_cms_list_follows_cairn_build():
    if not CAIRN_BUILD.exists():
        pytest.skip("no cairn-cms checkout")
    text = CAIRN_BUILD.read_text().split("## Risk classes", 1)[1].split("- `ordinary`", 1)[0]
    globs = [glob.replace("\\[", "[[]").replace("\\]", "[]]")
             for raw in re.findall(r"`([^`]+)`", text) if raw not in ("auth-data", "runner", "[token]")
             for glob in expand(raw)]
    lines = ask_only("glw907/cairn-cms")
    assert [glob for glob in globs + SESSION_FILES if glob not in lines] == []


def test_dubplate_list_follows_dubplate_build():
    if not DUBPLATE_BUILD.exists():
        pytest.skip("no dubplate checkout")
    text = DUBPLATE_BUILD.read_text().split("## Risk map", 1)[1].split("`ordinary`", 1)[0]
    globs = [glob + "**" if glob.endswith("/") else glob
             for raw in re.findall(r"`([^`]+)`", text) if "/" in raw and not raw.startswith("/")
             for glob in expand(raw)]
    assert len(globs) >= 10
    lines = ask_only("glw907/dubplate")
    assert [glob for glob in globs + SESSION_FILES if glob not in lines] == []


def test_household_it_list_follows_roles():
    if not HOUSEHOLD_ROLES.is_dir():
        pytest.skip("no household-it checkout")
    roles = {path.name for path in HOUSEHOLD_ROLES.iterdir() if path.is_dir()}
    lines = ask_only("glw907/household-it")
    unlisted = {role for role in roles if f"roles/{role}/**" not in lines}
    assert unlisted == set(EXEMPT_ROLES)


@pytest.mark.parametrize("repo", ADDED_REPOS)
def test_new_lists_hold_ci_and_session_files(repo):
    lines = ask_only(repo)
    assert [glob for glob in [".github/**", "scripts/**"] + SESSION_FILES if glob not in lines] == []
    assert len(lines) == len(set(lines))


def test_a_full_pass_merges_at_the_checked_head(fx):
    result = fx.run()
    assert result.returncode == 0, result.stdout + result.stderr
    assert all(line == f"pass {name}" for name, line in verdicts(result.stdout).items())
    assert f"merged {REPO}#7 {MERGE_COMMIT}" in result.stdout.splitlines()
    assert f"undo: git revert -m 1 {MERGE_COMMIT}" in result.stdout.splitlines()
    assert ["pr", "merge", "7", "--repo", REPO, "--merge", "--match-head-commit", HEAD] in fx.calls()
    rows = fx.rows()
    assert [(row["result"], row["mergeCommit"], row["task"]) for row in rows] == [
        ("merged", MERGE_COMMIT, "demo")]
    comments = [call for call in fx.calls() if call[:2] == ["pr", "comment"]]
    assert len(comments) == 1 and f"merged {REPO}#7 {MERGE_COMMIT}" in comments[0][-1]


def test_report_prints_each_row_once(fx):
    assert fx.run().returncode == 0
    first = fx.run("--report")
    assert first.returncode == 0
    lines = first.stdout.splitlines()
    assert len(lines) == 1
    assert f"{REPO}#7" in lines[0] and f"git revert -m 1 {MERGE_COMMIT}" in lines[0]
    second = fx.run("--report")
    assert (second.returncode, second.stdout) == (0, "")


def test_dry_run_merges_nothing_and_writes_no_row(fx):
    result = fx.run(REPO, "7", "--spec", str(fx.spec), "--task", "demo", "--dry-run")
    assert result.returncode == 0, result.stdout
    assert not [call for call in fx.calls() if call[:2] in (["pr", "merge"], ["pr", "comment"])]
    assert fx.rows() == []


def test_check_1_task_session(fx):
    fx.env_extra["CLAUDE_TASK_SESSION"] = "1"
    result = fx.run()
    assert result.returncode == 1
    assert "CLAUDE_TASK_SESSION" in assert_only(result, "task-session")


def test_check_2_repo(fx):
    fx.repo = "glw907/no-such-repo"
    result = fx.run()
    assert result.returncode == 1
    assert "no Ask-only list" in assert_only(result, "repo")


def test_check_3_earlier_result(fx):
    fx.state_dir.mkdir()
    (fx.state_dir / "claude-show-merge.jsonl").write_text(json.dumps(
        {"time": "2026-11-20T00:00:00+00:00", "repo": REPO, "number": 7, "result": "ask"}) + "\n")
    result = fx.run()
    assert result.returncode == 1
    assert "ask row" in assert_only(result, "earlier-result")
    assert not [call for call in fx.calls() if call[:2] == ["pr", "merge"]]


def test_check_4_spec_status(fx):
    fx.commit_spec("draft", "show", "2026-11-01T00:00:01Z")
    result = fx.run()
    assert result.returncode == 1
    assert "not approved" in assert_only(result, "spec")


def test_check_4_spec_tier_changed_after_the_task_started(fx):
    fx.commit_spec("approved by Geoff on 2026-11-01.", "ask", "2026-11-01T00:00:01Z")
    fx.commit_spec("approved by Geoff on 2026-11-01.", "show", "2026-11-15T00:00:00Z")
    assert "Tier: show" in fx.spec.read_text()
    result = fx.run()
    assert result.returncode == 1
    assert "Tier" in assert_only(result, "spec")


def test_check_4_spec_uncommitted_change(fx):
    fx.spec.write_text(fx.spec.read_text() + "\nMore.\n")
    result = fx.run()
    assert result.returncode == 1
    assert "uncommitted" in assert_only(result, "spec")


def test_check_4_missing_section_is_named(fx):
    result = fx.run(REPO, "7", "--spec", str(fx.spec), "--task", "absent", "--dry-run")
    assert result.returncode == 1
    assert "no section holds `Name: absent`" in verdicts(result.stdout)["spec"]


def test_check_5_session(fx):
    fx.state["agents"].append({"name": "demo", "state": "stopped", "startedAt": 9})
    result = fx.run()
    assert result.returncode == 1
    assert "stopped" in assert_only(result, "session")


def test_a_blocked_session_passes(fx):
    fx.state["agents"].append({"name": "demo", "state": "blocked", "startedAt": 9})
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert verdicts(result.stdout)["session"] == "pass session"


def test_the_session_check_reads_claude_sessions(fx):
    """A dead row still listed as working reads done, as its job file says."""
    fx.state["agents"] = [{"id": "dead0001", "name": "demo", "state": "working", "startedAt": 1}]
    job = fx.tmp / "jobs" / "dead0001"
    job.mkdir(parents=True)
    (job / "state.json").write_text(json.dumps({"state": "done"}))
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert verdicts(result.stdout)["session"] == "pass session"


def test_check_6_pull_request(fx):
    fx.pr["isDraft"] = True
    result = fx.run()
    assert result.returncode == 1
    assert "draft" in assert_only(result, "pull-request")


def test_check_6_conflicting(fx):
    fx.pr["mergeable"] = "CONFLICTING"
    result = fx.run()
    assert result.returncode == 1
    assert "CONFLICTING" in assert_only(result, "pull-request")


def red(fx, *checks: tuple[str, str, str], main: dict[str, str] | None = None) -> None:
    """Give the pull request these (name, workflow, bucket) checks, and run 9 of `test` on main."""
    fx.state["checks"] = {
        "exit": 1, "stdout": "".join(f"{name}\t{bucket}\t1m\thttps://x\n" for name, _, bucket in checks),
        "json": [{"name": name, "workflow": workflow, "bucket": bucket}
                 for name, workflow, bucket in checks]}
    if main is not None:
        fx.state["runs"] = {"test": [{"databaseId": 9, "event": "push"}]}
        fx.state["jobs"] = {"9": [{"name": name, "conclusion": conclusion}
                                  for name, conclusion in main.items()]}


def test_check_7_ci(fx):
    red(fx, ("gate", "gate", "fail"))
    result = fx.run()
    assert result.returncode == 1
    assert "gate" in assert_only(result, "ci")


def test_shared_red_does_not_block(fx):
    red(fx, ("unit", "test", "fail"), ("lint", "test", "pass"),
        main={"unit": "failure", "lint": "success"})
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert verdicts(result.stdout)["ci"] == "pass ci"


@pytest.mark.parametrize("check, main", [
    (("unit", "test", "fail"), {"unit": "success"}),
    (("unit", "test", "fail"), {"other": "failure"}),
    (("unit", "test", "fail"), {"unit": "cancelled"}),
    (("unit", "test", "cancel"), {"unit": "failure"}),
    (("unit", "design", "fail"), {"unit": "failure"}),
    (("unit", "", "fail"), {"unit": "failure"}),
])
def test_unshared_red_still_blocks(fx, check, main):
    red(fx, check, main=main)
    result = fx.run()
    assert result.returncode == 1
    assert "unit" in assert_only(result, "ci")


def test_shared_red_leaves_only_the_unshared_check_named(fx):
    red(fx, ("unit", "test", "fail"), ("lint", "test", "fail"),
        main={"unit": "failure", "lint": "success"})
    result = fx.run()
    assert result.returncode == 1
    assert assert_only(result, "ci") == "fail ci: checks not passing: lint"


def test_shared_red_reads_only_the_newest_run(fx):
    red(fx, ("unit", "test", "fail"), main={"unit": "success"})
    fx.state["runs"]["test"].append({"databaseId": 8, "event": "push"})
    fx.state["jobs"]["8"] = [{"name": "unit", "conclusion": "failure"}]
    result = fx.run()
    assert result.returncode == 1
    assert_only(result, "ci")


def test_shared_red_ignores_a_pull_request_run_from_a_branch_of_the_same_name(fx):
    red(fx, ("unit", "test", "fail"), main={"unit": "success"})
    fx.state["runs"]["test"].insert(0, {"databaseId": 10, "event": "pull_request"})
    fx.state["jobs"]["10"] = [{"name": "unit", "conclusion": "failure"}]
    result = fx.run()
    assert result.returncode == 1
    assert_only(result, "ci")


def test_shared_red_still_waits_for_a_pending_check(fx):
    red(fx, ("unit", "test", "fail"), ("lint", "test", "pending"), main={"unit": "failure"})
    result = fx.run()
    assert result.returncode == 3
    assert_only(result, "ci", "wait")


def test_shared_red_whose_default_branch_read_fails_exits_2(fx):
    red(fx, ("unit", "test", "fail"), main={"unit": "failure"})
    fx.state["fail"] = ["run view"]
    result = fx.run()
    assert result.returncode == 2
    assert "read failed" in verdicts(result.stdout)["ci"]


def test_check_7_no_checks_fails_outside_the_workstation(fx):
    fx.state["checks"] = {"exit": 1, "stderr": "no checks reported on the 'x' branch\n"}
    result = fx.run()
    assert result.returncode == 1
    assert "no checks reported" in assert_only(result, "ci")


def test_check_8_review(fx):
    fx.pr["body"] = fx.pr["body"].replace('"openFindings": 0', '"openFindings": 1')
    result = fx.run()
    assert result.returncode == 1
    assert "openFindings" in assert_only(result, "review")


def test_check_9_body(fx):
    fx.pr["body"] = fx.body(extra="\n## For Geoff\n\nOne choice.\n")
    result = fx.run()
    assert result.returncode == 1
    assert "For Geoff" in assert_only(result, "body")


def test_check_9_from_spec_line_names_the_given_task(fx):
    fx.pr["body"] = fx.pr["body"].replace("task demo.", "task other.")
    result = fx.run()
    assert result.returncode == 1
    assert "From spec" in assert_only(result, "body")


def test_check_10_files(fx):
    fx.state["files"] = [[{"filename": "show/a.txt", "additions": 1, "deletions": 0}],
                       [{"filename": "show/extra.md", "additions": 1, "deletions": 0}]]
    result = fx.run()
    assert result.returncode == 1
    assert "show/extra.md" in assert_only(result, "files")


def test_check_10_renamed_from_an_ask_only_path(fx):
    fx.state["files"] = [[{"filename": "show/a.txt", "previous_filename": "scripts/a.txt", "additions": 1,
                       "deletions": 0}]]
    result = fx.run()
    assert result.returncode == 1
    assert "scripts/a.txt" in assert_only(result, "files")


def test_check_11_current(fx):
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    result = fx.run()
    assert result.returncode == 1
    assert "show/a.txt" in assert_only(result, "current")


def test_check_11_compare_list_at_the_cap_fails(fx):
    fx.state["compare"] = {"files": [{"filename": f"docs/{index}.md"} for index in range(300)]}
    result = fx.run()
    assert result.returncode == 1
    assert "300" in assert_only(result, "current")


def test_check_11_reads_nothing_from_the_first_line(fx):
    fx.pr["body"] = fx.body(first=f"Built on #3 at {PARENT_HEAD}.")
    result = fx.run(REPO, "7", "--spec", str(fx.spec), "--task", "demo", "--dry-run")
    assert result.returncode == 0, result.stdout
    assert verdicts(result.stdout)["current"] == "pass current"
    assert not [call for call in fx.calls() if call[:3] == ["pr", "view", "3"]]


def test_pending_checks_wait_with_no_row(fx):
    fx.state["checks"] = {"exit": 8, "stdout": "gate\tpending\t0\thttps://x\n"}
    result = fx.run()
    assert result.returncode == 3
    assert_only(result, "ci", "wait")
    assert fx.rows() == []
    assert not [call for call in fx.calls() if call[:2] in (["pr", "merge"], ["pr", "comment"])]


def test_no_session_entry_waits_with_no_row(fx):
    fx.state["agents"] = [{"name": "other", "state": "done", "startedAt": 1}]
    result = fx.run()
    assert result.returncode == 3
    assert_only(result, "session", "wait")
    assert fx.rows() == []


def test_a_failed_read_retries_once_then_asks(fx):
    fx.state["fail"] = ["pr checks"]
    first = fx.run()
    assert first.returncode == 2, first.stdout
    assert "read failed" in verdicts(first.stdout)["ci"]
    assert [row["result"] for row in fx.rows()] == ["retry"]
    assert not [call for call in fx.calls() if call[:2] == ["pr", "merge"]]
    second = fx.run()
    assert second.returncode == 1, second.stdout
    assert [row["result"] for row in fx.rows()] == ["retry", "ask"]
    comments = [call for call in fx.calls() if call[:2] == ["pr", "comment"]]
    assert len(comments) == 1 and "fail ci: read failed" in comments[0][-1]


def test_a_failed_claude_read_exits_2(fx):
    fx.state["agents_fail"] = True
    result = fx.run()
    assert result.returncode == 2
    assert "read failed" in verdicts(result.stdout)["session"]


def test_a_head_that_moves_before_the_merge_exits_2(fx):
    fx.state["merge_head"] = "e" * 40
    result = fx.run()
    assert result.returncode == 2, result.stdout
    assert ["pr", "merge", "7", "--repo", REPO, "--merge", "--match-head-commit", HEAD] in fx.calls()
    assert "Head branch was modified" in result.stdout
    assert [row["result"] for row in fx.rows()] == ["retry"]


def test_a_failed_check_outranks_a_failed_read(fx):
    fx.pr["isDraft"] = True
    fx.state["fail"] = ["pr checks"]
    result = fx.run()
    assert result.returncode == 1, result.stdout
    assert verdicts(result.stdout)["pull-request"].startswith("fail pull-request: ")
    assert "read failed" in verdicts(result.stdout)["ci"]
    rows = fx.rows()
    assert [row["result"] for row in rows] == ["ask"]
    assert {item["check"] for item in rows[0]["failed"]} == {"pull-request", "ci"}


def test_report_names_an_ask_and_its_reason(fx):
    fx.pr["isDraft"] = True
    assert fx.run().returncode == 1
    lines = fx.run("--report").stdout.splitlines()
    assert len(lines) == 1 and lines[0].startswith("Ask: ") and "draft" in lines[0]


def test_a_usage_error_exits_64(fx):
    result = fx.run(REPO, "7")
    assert result.returncode == 64
    assert fx.calls() == []


def test_check_6_base_is_not_the_default_branch(fx):
    fx.pr["baseRefName"] = "worktree-parent"
    result = fx.run()
    assert result.returncode == 1
    assert "worktree-parent" in assert_only(result, "pull-request")


def test_check_6_mergeable_unknown_waits(fx):
    fx.pr["mergeable"] = "UNKNOWN"
    result = fx.run()
    assert result.returncode == 3
    assert_only(result, "pull-request", "wait")
    assert fx.rows() == []


@pytest.mark.parametrize("new, shown", [
    ("", "reviewedSha is null"),
    (f', "reviewedSha": "{PARENT_HEAD}"', PARENT_HEAD),
    (f', "reviewedSha": "{HEAD[:12]}"', f'"{HEAD[:12]}"'),
], ids=["missing", "another-commit", "abbreviated"])
def test_check_8_reviewed_sha_must_be_the_head(fx, new, shown):
    old = f', "reviewedSha": "{HEAD}"'
    assert old in fx.pr["body"]
    fx.pr["body"] = fx.pr["body"].replace(old, new)
    result = fx.run()
    assert result.returncode == 1
    assert shown in assert_only(result, "review")


@pytest.mark.parametrize("line", ["Name: demo", "Tier: show", "Files: `show/*.txt`"],
                         ids=["name", "tier", "files"])
def test_check_4_line_only_in_a_code_fence_is_named(fx, line):
    text = fx.spec.read_text().replace(f"\n{line}\n", f"\n```text\n{line}\n```\n", 1)
    fx.commit_text(text, "2026-11-01T00:00:01Z")
    result = fx.run()
    assert result.returncode == 1
    assert "inside a code fence" in verdicts(result.stdout)["spec"]


@pytest.mark.parametrize("old, new", [('"verdict": "accept"', '"verdict": "fix"'),
                                      ('"unmet": 0', '"unmet": 2'),
                                      ('"unmet": 0', '"unmet": false')])
def test_check_8_review_score(fx, old, new):
    fx.pr["body"] = fx.pr["body"].replace(old, new)
    result = fx.run()
    assert result.returncode == 1
    assert_only(result, "review")


def test_check_9_before_merge_heading(fx):
    fx.pr["body"] = fx.body(extra="\n### Before merge\n\n```bash\nstow -R bin\n```\n")
    result = fx.run()
    assert result.returncode == 1
    assert "Before merge" in assert_only(result, "body")


def test_json_of_the_wrong_shape_is_a_failed_read(fx):
    fx.state["agents"] = {"name": "demo", "state": "done"}
    result = fx.run()
    assert result.returncode == 2
    assert "claude-sessions --all` exited 2" in verdicts(result.stdout)["session"]


@pytest.mark.skipif(sys.version_info < (3, 13), reason="PurePath.full_match needs Python 3.13")
def test_a_token_folder_glob_matches_the_literal_route():
    from pathlib import PurePosixPath
    assert "**/preview/[[]token[]]/**" in ask_only("glw907/cairn-cms")
    path = PurePosixPath("src/routes/preview/[token]/+page.ts")
    assert path.full_match("**/preview/[[]token[]]/**")
    assert not PurePosixPath("src/routes/preview/t/+page.ts").full_match("**/preview/[[]token[]]/**")


def with_exempt(fx, exempt: str, files: str = "`show/**`", date: str = "2026-11-01T00:00:01Z"):
    """Commit the spec with a wider Files line and an Exempt line, before the pull request opens."""
    old = "Files: `show/*.txt`\n"
    assert old in fx.spec.read_text()
    fx.commit_text(fx.spec.read_text().replace(old, f"Files: {files}\n{exempt}\n", 1), date)


def entry(name: str, added: int, deleted: int = 0, **more) -> dict:
    return {"filename": name, "additions": added, "deletions": deleted, **more}


def test_size_400_counted_lines_pass(fx):
    fx.state["files"] = [[entry("show/a.txt", 250, 150)]]
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert verdicts(result.stdout)["size"] == "pass size"
    assert [(row["lines"], row["exemptLines"]) for row in fx.rows()] == [(400, 0)]


def test_size_401_lines_fail_and_the_pull_request_is_an_ask(fx):
    fx.state["files"] = [[entry("show/a.txt", 300, 101)]]
    result = fx.run()
    assert result.returncode == 1
    assert assert_only(result, "size") == "fail size: 401 changed lines, over the cap of 400"
    assert [row["result"] for row in fx.rows()] == ["ask"]
    assert not [call for call in fx.calls() if call[:2] == ["pr", "merge"]]


def test_size_leaves_exempt_lines_out_of_the_count(fx):
    with_exempt(fx, "Exempt: `show/gen/**`")
    fx.state["files"] = [[entry("show/a.txt", 100)], [entry("show/gen/b.txt", 500, 40)]]
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert [(row["lines"], row["exemptLines"]) for row in fx.rows()] == [(100, 540)]


def test_size_failure_names_the_exempt_lines_it_let_through(fx):
    with_exempt(fx, "Exempt: `show/gen/**`")
    fx.state["files"] = [[entry("show/a.txt", 401)], [entry("show/gen/b.txt", 20)]]
    result = fx.run()
    assert result.returncode == 1
    assert assert_only(result, "size") == (
        "fail size: 401 changed lines, over the cap of 400, with 20 more exempt")


def test_size_counts_a_file_moved_out_of_an_exempt_path(fx):
    with_exempt(fx, "Exempt: `show/gen/**`", files="`show/**` `other/**`")
    fx.state["files"] = [[entry("show/a.txt", 500, previous_filename="other/a.txt")]]
    result = fx.run()
    assert result.returncode == 1
    assert "500 changed lines" in assert_only(result, "size")


@pytest.mark.parametrize("bad", [None, -1, True, "5"], ids=["missing", "negative", "bool", "text"])
def test_size_count_that_is_not_a_non_negative_int_exits_2(fx, bad):
    broken = entry("show/a.txt", 1)
    if bad is None:
        del broken["additions"]
    else:
        broken["additions"] = bad
    fx.state["files"] = [[broken]]
    result = fx.run()
    assert result.returncode == 2, result.stdout
    assert "read failed" in assert_only(result, "size")


def test_size_files_list_at_3000_entries_fails_with_null_counts(fx):
    fx.state["files"] = [[entry(f"show/{index}.txt", 0) for index in range(3000)]]
    result = fx.run()
    assert result.returncode == 1
    assert verdicts(result.stdout)["size"].startswith("fail size: the files list holds 3000")
    row = fx.rows()[0]
    assert (row["lines"], row["exemptLines"]) == (None, None)


@pytest.mark.parametrize("exempt", ["Exempt: `show/a/**`\nExempt: `show/b/**`", "Exempt: none"],
                         ids=["second-line", "no-glob"])
def test_size_exempt_line_that_is_malformed_fails_spec(fx, exempt):
    with_exempt(fx, exempt)
    result = fx.run()
    assert result.returncode == 1
    assert "Exempt lines" in assert_only(result, "spec")


def test_size_exempt_line_in_a_code_fence_exempts_nothing(fx):
    text = fx.spec.read_text().replace("Tier: ask\n```", "Tier: ask\nExempt: `show/**`\n```", 1)
    assert "Exempt:" in text
    fx.commit_text(text, "2026-11-01T00:00:01Z")
    fx.state["files"] = [[entry("show/a.txt", 401)]]
    result = fx.run()
    assert result.returncode == 1
    assert assert_only(result, "size") == "fail size: 401 changed lines, over the cap of 400"


def test_size_exempt_line_added_after_the_pull_request_opened_fails_spec(fx):
    with_exempt(fx, "Exempt: `show/gen/**`", date="2026-11-15T00:00:00Z")
    result = fx.run()
    assert result.returncode == 1
    assert "Exempt" in assert_only(result, "spec")


def test_size_report_ends_a_merged_row_with_its_line_count(fx):
    with_exempt(fx, "Exempt: `show/gen/**`")
    fx.state["files"] = [[entry("show/a.txt", 7, 3)], [entry("show/gen/b.txt", 90)]]
    assert fx.run().returncode == 0
    line = fx.run("--report").stdout.strip()
    assert line.endswith(f"Undo: git revert -m 1 {MERGE_COMMIT} It changed 10 lines, "
                         "with 90 more exempt.")


def test_size_report_names_lines_without_exempt_ones_plainly(fx):
    assert fx.run().returncode == 0
    assert fx.run("--report").stdout.strip().endswith(" It changed 4 lines.")


def test_size_report_prints_a_row_with_null_lines_as_before(fx):
    fx.state_dir.mkdir()
    rows = [{"time": "2026-11-20T00:00:00+00:00", "repo": REPO, "number": 7, "task": "demo",
             "result": "merged", "mergeCommit": MERGE_COMMIT, "lines": None, "exemptLines": None}]
    (fx.state_dir / "claude-show-merge.jsonl").write_text(
        "".join(json.dumps(row) + "\n" for row in rows))
    assert fx.run("--report").stdout.strip().endswith(f"Undo: git revert -m 1 {MERGE_COMMIT}")


def recent_spec(fx, tier: str = "", files: str = "", added: str = "2026-12-21T12:00:00Z") -> None:
    """Point the pull request at a new spec whose demo section holds only the given lines."""
    text = SPEC.format(status="approved by Geoff on 2026-12-21.", tier="show")
    text = text.replace("Tier: show\nFiles: `show/*.txt`\n", tier + files, 1)
    # A Tier line that sits only in the fenced example would keep the task Ask.
    text = text.replace("```text\nName: demo\nTier: ask\n```\n", "", 1)
    # Text of its own, so git doesn't read the spec as a copy of the fixture's older one.
    text += "\n## Notes\n\n" + "".join(f"Note {n} is new here.\n" for n in range(40))
    fx.spec = fx.specs / "recent.md"
    fx.commit_text(text, added)
    fx.pr.update(createdAt="2026-12-30T00:00:00Z", body=fx.body())


def test_inferred_show_merges_with_no_tier_or_files_line(fx):
    recent_spec(fx)
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert [row["result"] for row in fx.rows()] == ["merged"]


def test_inferred_ask_for_a_listed_path(fx):
    recent_spec(fx)
    fx.state["files"] = [[entry("show/a.txt", 1), entry("scripts/a.sh", 1)]]
    result = fx.run()
    assert result.returncode == 1
    assert "Ask-only: scripts/a.sh" in assert_only(result, "files")


@pytest.mark.parametrize("tier", ["Tier: ask", "**Tier:** ask", "- tier: ask", "Tier: Show",
                                  "Tier: show\nTier: ask", "1. Tier: ask",
                                  "Tier (Geoff's call): ask", "Parent: none; Tier: ask",
                                  "| Tier | ask |", "Tier ask"])
def test_inferred_show_yields_to_any_other_tier_line(fx, tier):
    recent_spec(fx, tier=tier + "\n")
    result = fx.run()
    assert result.returncode == 1
    assert "not `Tier: show`" in assert_only(result, "spec")


def test_inferred_show_still_holds_a_files_line_to_its_globs(fx):
    recent_spec(fx, files="Files: `other/**`\n")
    result = fx.run()
    assert result.returncode == 1
    assert "outside the Files globs: show/a.txt" in assert_only(result, "files")


@pytest.mark.parametrize("files", ["Files: show/a.txt", "Files: `show/**`\nFiles: `other/**`"],
                         ids=["no-glob", "second-line"])
def test_inferred_show_refuses_a_malformed_files_line(fx, files):
    recent_spec(fx, files=files + "\n")
    result = fx.run()
    assert result.returncode == 1
    assert "Files lines" in verdicts(result.stdout)["spec"]


def test_inferred_show_needs_the_section_before_the_pull_request_opened(fx):
    recent_spec(fx)
    text = fx.spec.read_text()
    fx.commit_text(text.replace("Name: demo", "Name: later", 1), "2026-12-22T00:00:00Z")
    fx.commit_text(text, "2026-12-31T00:00:00Z")
    result = fx.run()
    assert result.returncode == 1
    assert "no section holds `Name: demo`" in assert_only(result, "spec")


def test_no_list_stays_ask_with_no_tier_line(fx):
    recent_spec(fx)
    fx.repo = "glw907/no-such-repo"
    result = fx.run()
    assert result.returncode == 1
    assert "stay Ask" in assert_only(result, "repo")


def test_before_infer_from_a_missing_tier_line_is_ask(fx):
    recent_spec(fx, added="2026-12-20T23:00:00Z")
    result = fx.run()
    assert result.returncode == 1
    assert "first committed before 2026-12-21" in assert_only(result, "spec")


def test_before_infer_from_counts_a_renamed_spec_from_its_first_commit(fx):
    recent_spec(fx, added="2026-12-20T23:00:00Z")
    git(fx.specs, "mv", "recent.md", "moved.md")
    git(fx.specs, "commit", "-q", "-m", "move", date="2026-12-22T00:00:00Z")
    fx.spec = fx.specs / "moved.md"
    fx.pr["body"] = fx.body()
    result = fx.run()
    assert result.returncode == 1
    assert "first committed before 2026-12-21" in assert_only(result, "spec")


def test_before_infer_from_counts_a_spec_renamed_and_edited_in_one_commit(fx):
    recent_spec(fx, added="2026-12-01T00:00:00Z")
    git(fx.specs, "mv", "recent.md", "moved.md")
    fx.spec = fx.specs / "moved.md"
    fx.commit_text(fx.spec.read_text() + "\nOne.\n\nTwo.\n\nThree.\n", "2026-12-22T00:00:00Z")
    fx.pr["body"] = fx.body()
    result = fx.run()
    assert result.returncode == 1
    assert "first committed before 2026-12-21" in assert_only(result, "spec")


@pytest.mark.parametrize("original", ["kept", "deleted"])
def test_before_infer_from_counts_a_copied_spec_from_the_original(fx, original):
    recent_spec(fx, added="2026-12-01T00:00:00Z")
    text, old = fx.spec.read_text(), fx.spec
    fx.spec = fx.specs / "copy.md"
    fx.commit_text(text + "\nOne.\n", "2026-12-22T00:00:00Z")
    if original == "deleted":
        git(fx.specs, "rm", "-q", old.name)
        git(fx.specs, "commit", "-q", "-m", "drop", date="2026-12-22T01:00:00Z")
    fx.pr["body"] = fx.body()
    result = fx.run()
    assert result.returncode == 1
    assert "first committed before 2026-12-21" in assert_only(result, "spec")


@pytest.mark.parametrize("layout", [
    "Tier: ask\n\n#### Lines\n\nName: demo\n",
    "Tier: ask\n\n### Phase\n\n#### Lines\n\nName: demo\n",
    "#### Merge\n\nTier: ask\n\n#### Lines\n\nName: demo\n",
    "#### Lines\n\nName: demo\n\n#### Merge\n\nTier: ask\n",
    "1. Tier: ask\n\n#### Lines\n\nName: demo\n",
    "| Tier | ask |\n\n#### Lines\n\nName: demo\n",
], ids=["parent", "grandparent", "earlier-sibling", "later-sibling", "numbered", "table"])
def test_inferred_show_yields_to_a_tier_line_outside_every_section(fx, layout):
    recent_spec(fx)
    text = fx.spec.read_text()
    fx.commit_text(text.replace("Name: demo\n", layout, 1), "2026-12-22T00:00:00Z")
    result = fx.run()
    assert result.returncode == 1
    assert "outside every task's section" in assert_only(result, "spec")


@pytest.mark.parametrize("quote", [
    "````text\n```\n# c\n```\n````\n",
    "```text\n~~~\n# c\n```\n",
    "```text\n```python\n# c\n```\n",
], ids=["longer", "other-character", "info-string"])
def test_inferred_show_yields_to_a_tier_line_after_a_nested_fence(fx, quote):
    recent_spec(fx, tier=quote + "Tier: ask\n")
    result = fx.run()
    assert result.returncode == 1
    assert "reads `Tier: ask`" in assert_only(result, "spec")


@pytest.mark.parametrize("line", ["The tier is ask.", "<b>Tier:</b> ask", "Tier - Geoff merges",
                                  "| Tier |\n| --- |\n| ask |", "```text\n1. Tier: ask\n```"],
                         ids=["prose", "html", "dash", "table", "fenced"])
def test_inferred_show_yields_to_any_mention_of_a_tier(fx, line):
    recent_spec(fx, tier=line + "\n")
    result = fx.run()
    assert result.returncode == 1
    assert "has no Tier line but says" in assert_only(result, "spec")


def with_stops(fx, stops: str, tier: str = "") -> None:
    recent_spec(fx, tier=tier)
    text = fx.spec.read_text()
    fx.commit_text(text.replace("## Task 1", f"{stops}\n\n## Task 1", 1), "2026-12-22T00:00:00Z")


@pytest.mark.parametrize("stops", [
    "Stops: `demo`, Geoff's merge, which nothing waits on.",
    "Stops: `other`, Geoff's merge, which nothing\nwaits on; then `demo`, which nothing waits on.",
    "**Stops:** demo.",
    "Stops: two merges.\n\n- `other`\n- `demo`",
    "Stops:\n\n`other`, then `demo`.",
    "Stops: __demo__, Geoff's merge.",
    "Stops: _demo_, Geoff's merge.",
    "Stops:\n\n- `other`, Geoff's merge.\n\n  It waits on x.\n\n- `demo`, Geoff's merge.",
    "Stops (in merge order): `demo`.",
    "1. Stops: `demo`.",
    "### Stops\n\nOne merge.\n\n`demo`, Geoff's merge.",
], ids=["first", "wrapped", "emphasis", "list", "next-paragraph", "strong", "underscore",
        "list-paragraph", "aside", "numbered", "heading"])
def test_inferred_show_yields_to_a_stops_line_that_names_the_task(fx, stops):
    with_stops(fx, stops)
    result = fx.run()
    assert result.returncode == 1
    assert "Stops line names `demo`" in assert_only(result, "spec")


@pytest.mark.parametrize("stops", [
    "Stops: `other`, `demo-two`, and `pre-demo`, Geoff's merges.",
    "Stops: `other`, Geoff's merge.\n\nThe `demo` task builds on Opus.",
    "```text\nStops: `demo`, Geoff's merge.\n```",
], ids=["other-names", "later-paragraph", "fenced"])
def test_inferred_show_holds_when_the_stops_line_leaves_the_task_out(fx, stops):
    with_stops(fx, stops)
    result = fx.run()
    assert result.returncode == 0, result.stdout


def test_declared_show_outranks_the_stops_line(fx):
    with_stops(fx, "Stops: `other`, Geoff's merge. `demo` is Show.", tier="Tier: show\n")
    result = fx.run()
    assert result.returncode == 0, result.stdout


def test_inferred_show_counts_a_stops_line_dropped_after_the_pull_request_opened(fx):
    with_stops(fx, "Stops: `demo`, Geoff's merge.")
    text = fx.spec.read_text()
    fx.commit_text(text.replace("Stops: `demo`, Geoff's merge.\n\n", ""), "2026-12-31T00:00:00Z")
    result = fx.run()
    assert result.returncode == 1
    assert "Stops line names `demo`" in assert_only(result, "spec")


def test_declared_show_needs_no_files_line(fx):
    recent_spec(fx, tier="Tier: show\n", added="2026-12-01T00:00:00Z")
    result = fx.run()
    assert result.returncode == 0, result.stdout


def test_declared_show_with_no_files_line_never_covers_a_listed_path(fx):
    recent_spec(fx, tier="Tier: show\n")
    fx.state["files"] = [[entry("CLAUDE.md", 1)]]
    result = fx.run()
    assert result.returncode == 1
    assert "Ask-only: CLAUDE.md" in assert_only(result, "files")


@pytest.mark.parametrize("form", ["tilde", "link", "from-initiatives"])
def test_resolved_spec_paths_match_the_body(fx, form):
    home = fx.tmp / "home"
    (home / "Projects").mkdir(parents=True)
    (home / "Projects/initiatives").symlink_to(fx.specs)
    fx.env_extra["HOME"] = str(home)
    written = {"tilde": "~/Projects/initiatives/spec.md",
               "link": str(home / "Projects/initiatives/spec.md"), "from-initiatives": "spec.md"}
    fx.pr["body"] = fx.pr["body"].replace(str(fx.spec), written[form])
    assert fx.run(REPO, "7", "--spec", written[form], "--task", "demo", "--dry-run").returncode == 0
    result = fx.run()
    assert result.returncode == 0, result.stdout


def test_resolved_spec_paths_of_two_files_differ(fx):
    (fx.specs / "copy.md").write_text(fx.spec.read_text())
    fx.pr["body"] = fx.pr["body"].replace("spec.md", "copy.md")
    result = fx.run()
    assert result.returncode == 1
    assert "it lacks the line" in assert_only(result, "body")


def test_ask_row_blocks_at_the_same_head_and_not_at_a_later_one(fx):
    fx.pr["isDraft"] = True
    assert fx.run().returncode == 1
    assert [row["head"] for row in fx.rows()] == [HEAD]
    fx.pr["isDraft"] = False
    assert "ask row" in assert_only(fx.run(), "earlier-result")
    fx.pr.update(headRefOid=PARENT_HEAD, body=fx.pr["body"].replace(HEAD, PARENT_HEAD))
    result = fx.run()
    assert result.returncode == 0, result.stdout


TERMS = "## Merge terms\n\nGeoff approved these merges on 2026-11-01.\n\nCovers: `other`, `demo`\n\n"


def with_terms(fx, terms: str = TERMS, tier: str = "Tier: ask",
               date: str = "2026-11-01T00:00:01Z") -> None:
    """Commit the spec with an Ask demo task and the given text ahead of its first task."""
    text = SPEC.format(status="approved by Geoff on 2026-11-01.", tier="show")
    text = text.replace("Tier: show\n", f"{tier}\n" if tier else "", 1)
    fx.commit_text(text.replace("## Task 1", f"{terms}## Task 1", 1), date)


def run_terms(fx) -> subprocess.CompletedProcess:
    return fx.run(fx.repo, "7", "--spec", str(fx.spec), "--task", "demo", "--terms")


@pytest.mark.parametrize("tier", ["Tier: ask", ""], ids=["written", "missing-in-an-old-spec"])
def test_terms_merge_a_covered_ask_task(fx, tier):
    with_terms(fx, tier=tier)
    result = run_terms(fx)
    assert result.returncode == 0, result.stdout
    assert [row["result"] for row in fx.rows()] == ["merged"]


def test_terms_merge_a_covered_task_the_stops_line_names(fx):
    with_terms(fx, terms=TERMS + "Stops: `demo`, Geoff's merge.\n\n", tier="")
    assert run_terms(fx).returncode == 0


def test_terms_count_only_with_the_flag(fx):
    with_terms(fx)
    result = fx.run()
    assert result.returncode == 1
    assert "not `Tier: show`" in assert_only(result, "spec")


def test_terms_never_cover_an_ask_only_path(fx):
    with_terms(fx)
    fx.state["files"] = [[entry("show/a.txt", 1), entry("scripts/a.sh", 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "Ask-only: scripts/a.sh" in assert_only(result, "files")
    assert not [call for call in fx.calls() if call[:2] == ["pr", "merge"]]


@pytest.mark.parametrize("terms", [
    "",
    "Covers: `demo`\n\n",
    "## Merge terms\n\nGeoff approved `demo` in advance.\n\n",
    "## Merge terms\n\nCovers: `other`, `demo-two`\n\n",
    "## Merge terms\n\nCovers: every task but `demo`\n\n",
    "## Merge terms\n\nCovers: `other`, not `demo`\n\n",
    "## Merge terms\n\nCovers: `other`, `demo`\nbut `demo` only once Geoff has seen it.\n\n",
    "## Merge terms\n\nCovers: `other`\n\n## Notes\n\nCovers: `demo`\n\n",
    "## Merge terms\n\n```text\nCovers: `demo`\n```\n\n",
    TERMS + "## Merge terms\n\nCovers: `other`\n\n",
], ids=["no-section", "outside", "prose", "other-names", "all-but", "not", "wrapped",
        "later-section", "fenced", "two-sections"])
def test_terms_that_do_not_name_the_task_leave_it_ask(fx, terms):
    with_terms(fx, terms=terms)
    result = run_terms(fx)
    assert result.returncode == 1
    assert "section names `demo`" in assert_only(result, "spec")


@pytest.mark.parametrize("before", ["", TERMS.replace("`demo`", "`later`")], ids=["none", "other"])
def test_terms_added_after_the_pull_request_opened_count_for_nothing(fx, before):
    with_terms(fx, terms=before)
    with_terms(fx, date="2026-11-15T00:00:00Z")
    result = run_terms(fx)
    assert result.returncode == 1
    assert "differs in its Merge terms" in assert_only(result, "spec")


def test_terms_keep_every_other_check(fx):
    with_terms(fx)
    fx.pr["body"] = fx.body(extra="\n## For Geoff\n").replace('"unmet": 0', '"unmet": 1')
    fx.state["files"] = [[entry("show/a.txt", 401)]]
    lines = verdicts(run_terms(fx).stdout)
    assert {name for name, text in lines.items() if text != f"pass {name}"} == {
        "review", "body", "size"}


def test_terms_keep_the_files_globs(fx):
    with_terms(fx)
    fx.state["files"] = [[entry("other/a.txt", 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "outside the Files globs" in assert_only(result, "files")


def test_terms_need_an_approved_spec(fx):
    with_terms(fx)
    fx.commit_text(fx.spec.read_text().replace("Status: approved", "Status: proposed"),
                   "2026-11-01T00:00:02Z")
    result = run_terms(fx)
    assert result.returncode == 1
    assert "not approved" in assert_only(result, "spec")


GUARDED = TERMS + "Guarded: `demo`\n\n"
DUBPLATE_REPO = "glw907/dubplate"
GUARDED_FILES = "`internal/store/**`, `web/**`"


def with_guarded(fx, terms: str = GUARDED, files: str = f"Files: {GUARDED_FILES}") -> None:
    """Commit a covered demo task of dubplate whose pull request changes a guarded path."""
    fx.repo = DUBPLATE_REPO
    with_terms(fx, terms=terms)
    text = fx.spec.read_text()
    old = next(line for line in text.splitlines() if line.startswith("Files:"))
    fx.commit_text(text.replace(f"{old}\n", f"{files}\n" if files else "", 1), "2026-11-01T00:00:02Z")
    fx.state["files"] = [[entry("internal/store/a.go", 10)]]


def test_guarded_task_merges_an_ask_only_path_over_the_cap(fx):
    with_guarded(fx)
    fx.state["files"] = [[entry("internal/store/a.go", 1200, 300)]]
    result = run_terms(fx)
    assert result.returncode == 0, result.stdout
    assert [(row["result"], row["lines"]) for row in fx.rows()] == [("merged", 1500)]


def test_guarded_counts_only_with_the_flag(fx):
    with_guarded(fx)
    fx.state["files"] = [[entry("internal/store/a.go", 401)]]
    lines = verdicts(fx.run(fx.repo, "7", "--spec", str(fx.spec), "--task", "demo").stdout)
    assert {name for name, text in lines.items() if text != f"pass {name}"} == {
        "spec", "files", "size"}


@pytest.mark.parametrize("terms", [
    TERMS,
    TERMS + "Guarded: `other`\n\n",
    TERMS + "Guarded: every task\n\n",
    TERMS + "Guarded: `other`, not `demo`\n\n",
    TERMS + "Guarded: `demo`\nonce Geoff has seen it.\n\n",
    TERMS + "Guarded: `demo`\n\nGuarded: `other`\n\n",
    TERMS + "Not yet approved:\nGuarded: `demo`\n\n",
    TERMS + "    Guarded: `demo`\n\n",
    TERMS + "```text\nGuarded: `demo`\n```\n\n",
    TERMS + "## Notes\n\nGuarded: `demo`\n\n",
], ids=["no-line", "other-name", "prose", "not", "wrapped", "two-lines", "under-text", "indented", "fenced",
        "later-section"])
def test_guarded_line_that_does_not_name_the_task_lifts_nothing(fx, terms):
    with_guarded(fx, terms=terms)
    result = run_terms(fx)
    assert result.returncode == 1
    assert "Ask-only: internal/store/a.go" in assert_only(result, "files")
    # The first run's ask row would block a second run at the same head.
    (fx.state_dir / "claude-show-merge.jsonl").unlink()
    fx.state["files"] = [[entry("web/a.ts", 401)]]
    assert "over the cap of 400" in assert_only(run_terms(fx), "size")


def test_guarded_needs_the_task_on_the_covers_line(fx):
    with_guarded(fx, terms=GUARDED.replace("Covers: `other`, `demo`", "Covers: `other`"))
    lines = verdicts(run_terms(fx).stdout)
    assert "section names `demo`" in lines["spec"]
    assert "Ask-only: internal/store/a.go" in lines["files"]


def test_guarded_needs_a_files_line(fx):
    with_guarded(fx, files="")
    result = run_terms(fx)
    assert result.returncode == 1
    assert "Ask-only: internal/store/a.go" in assert_only(result, "files")


@pytest.mark.parametrize("files", [
    "Files: `internal/store/**`, but never `internal/auth/**`",
    "Files: `internal/**`\nexcept `internal/auth/**`",
    "Never `internal/auth/**`, whatever this says:\nFiles: `internal/**`",
    "Files: `internal/**`, `!internal/auth/**`",
    "Files: `internal/[^a]*/**`",
], ids=["same-line", "next-line", "line-above", "bang", "caret"])
def test_guarded_needs_a_files_line_of_globs_alone(fx, files):
    with_guarded(fx, files=files)
    fx.state["files"] = [[entry("internal/auth/a.go", 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "Ask-only: internal/auth/a.go" in assert_only(result, "files")


@pytest.mark.parametrize("below", ["Exempt: `web/gen/**`", "Parent: none", "Hold: other"])
def test_guarded_files_line_can_sit_above_another_label(fx, below):
    with_guarded(fx, files=f"Files: {GUARDED_FILES}\n{below}")
    result = run_terms(fx)
    assert result.returncode == 0, result.stdout


def test_names_lines_can_sit_right_under_a_heading(fx):
    with_guarded(fx, terms="## Merge terms\nCovers: `demo`\n\n### Past the caps\nGuarded: `demo`\n\n")
    result = run_terms(fx)
    assert result.returncode == 0, result.stdout


def test_guarded_files_line_widened_after_the_pull_request_opened_fails(fx):
    with_guarded(fx)
    fx.commit_text(fx.spec.read_text().replace(GUARDED_FILES, f"{GUARDED_FILES}, `internal/auth/**`"),
                   "2026-11-15T00:00:00Z")
    fx.state["files"] = [[entry("internal/auth/a.go", 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "differs in its Files" in assert_only(result, "spec")


def test_guarded_list_holds_dubplates_gate_machinery():
    if not DUBPLATE_CHECK.exists():
        pytest.skip("no dubplate checkout")
    case = DUBPLATE_CHECK.read_text().split("classify_path() {", 1)[1].split(")\n", 1)[0]
    paths = re.sub(r"[\\|]", " ", case.split('case "$p" in', 1)[1]).split()
    assert {"go.mod", "web/scripts/gates/*"} <= set(paths)
    script = subprocess.run(
        [sys.executable, "-I", "-c",
         "import runpy, sys; print('\\n'.join(runpy.run_path(sys.argv[1])['GUARDED_TERMS']"
         "['glw907/dubplate']))", str(SCRIPT)], capture_output=True, text=True, check=True)
    kept = script.stdout.split()
    missed = [path for path in paths if path != "web/scripts/rendered/*"
              and not any(PurePosixPath(path.replace("*", "x")).full_match(glob) for glob in kept)]
    assert missed == []


def test_guarded_keeps_the_files_globs(fx):
    with_guarded(fx)
    fx.state["files"] = [[entry("internal/store/a.go", 1), entry("internal/auth/a.go", 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "outside the Files globs: internal/auth/a.go" in assert_only(result, "files")


@pytest.mark.parametrize("path", [
    ".github/workflows/ci.yml", "scripts/gate.sh", "Makefile", ".gitleaks.toml", ".gitleaksignore",
    ".claude/rules/web.md", "CLAUDE.md", "web/CLAUDE.md", "web/scripts/gates/g1.ts",
    "web/scripts/rendered/run.ts", "web/eslint.config.js", "web/tsconfig.json", ".golangci.yaml",
    ".ruff.toml", "GNUmakefile", "web/.npmrc", "web/src/eslint.config.js", "tools/x/ruff.toml",
    "web/vite.config.ts", "go.work"])
def test_guarded_never_covers_what_the_other_checks_rest_on(fx, path):
    with_guarded(fx, files="Files: `**`, `*`")
    fx.state["files"] = [[entry("internal/store/a.go", 1), entry(path, 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert assert_only(result, "files") == f"fail files: Ask-only: {path}"


def test_guarded_line_added_after_the_pull_request_opened_counts_for_nothing(fx):
    with_guarded(fx, terms=TERMS)
    fx.commit_text(fx.spec.read_text().replace(TERMS, GUARDED), "2026-11-15T00:00:00Z")
    result = run_terms(fx)
    assert result.returncode == 1
    assert "differs in its Merge terms" in assert_only(result, "spec")


def test_guarded_keeps_every_other_check(fx):
    with_guarded(fx)
    fx.pr["body"] = fx.body(extra="\n## For Geoff\n").replace('"unmet": 0', '"unmet": 1')
    red(fx, ("gate", "gate", "fail"))
    lines = verdicts(run_terms(fx).stdout)
    assert {name for name, text in lines.items() if text != f"pass {name}"} == {
        "ci", "review", "body"}


def test_guarded_counts_only_in_a_repo_the_script_lists(fx):
    with_terms(fx, terms=GUARDED)
    fx.state["files"] = [[entry("show/a.txt", 1), entry("scripts/a.sh", 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "Ask-only: scripts/a.sh" in assert_only(result, "files")


GATE_FILE = "web/scripts/gates/g9.ts"
OTHER_GATE_FILE = "web/scripts/gates/g1.ts"


def run_named(fx, *entries: str, changed: tuple[str, ...]):
    """Run a covered dubplate task whose Files line adds `entries` and whose pull request changes `changed`."""
    files = ", ".join([GUARDED_FILES, *(f"`{item}`" for item in entries)])
    with_guarded(fx, files=f"Files: {files}")
    fx.state["files"] = [[entry("internal/store/a.go", 1), *(entry(path, 1) for path in changed)]]
    return run_terms(fx)


def assert_ask_for(result, path: str) -> None:
    assert result.returncode == 1, result.stdout
    assert assert_only(result, "files") == f"fail files: Ask-only: {path}"


@pytest.mark.parametrize("path", [GATE_FILE, "Makefile", ".github/workflows/check.yml"])
def test_exact_name_lifts_a_kept_file(fx, path):
    result = run_named(fx, path, changed=(path,))
    assert result.returncode == 0, result.stdout


@pytest.mark.parametrize("pattern", ["web/scripts/gates/**", "web/scripts/gates/g?.ts",
                                     "web/scripts/gates/g[9].ts", f"./{GATE_FILE}"])
def test_pattern_lifts_no_kept_file(fx, pattern):
    assert_ask_for(run_named(fx, pattern, changed=(GATE_FILE,)), GATE_FILE)


def test_entry_with_a_wildcard_is_never_an_exact_name(fx):
    assert_ask_for(run_named(fx, "scripts/*", changed=("scripts/*",)), "scripts/*")


def test_exact_name_beside_a_pattern_lifts_only_that_file(fx):
    result = run_named(fx, "web/scripts/gates/*.ts", GATE_FILE,
                       changed=(GATE_FILE, OTHER_GATE_FILE))
    assert_ask_for(result, OTHER_GATE_FILE)


@pytest.mark.parametrize("path", ["CLAUDE.md", "web/CLAUDE.md", ".claude/settings.json"])
def test_exact_name_never_lifts_a_session_file(fx, path):
    assert_ask_for(run_named(fx, path, changed=(path,)), path)


@pytest.mark.parametrize("new, old", [(OTHER_GATE_FILE, GATE_FILE), (GATE_FILE, OTHER_GATE_FILE)],
                         ids=["from-the-named-file", "to-the-named-file"])
def test_renamed_kept_file_needs_both_names(fx, new, old):
    with_guarded(fx, files=f"Files: {GUARDED_FILES}, `{GATE_FILE}`")
    fx.state["files"] = [[entry(new, 1, previous_filename=old)]]
    assert_ask_for(run_terms(fx), OTHER_GATE_FILE)


def test_exact_name_added_after_the_pull_request_opened_counts_for_nothing(fx):
    with_guarded(fx)
    fx.commit_text(fx.spec.read_text().replace(GUARDED_FILES, f"{GUARDED_FILES}, `{GATE_FILE}`"),
                   "2026-11-15T00:00:00Z")
    fx.state["files"] = [[entry(GATE_FILE, 1)]]
    result = run_terms(fx)
    assert result.returncode == 1
    assert "differs in its Files" in assert_only(result, "spec")


def test_exact_name_needs_the_guarded_line(fx):
    with_guarded(fx, terms=TERMS, files=f"Files: {GUARDED_FILES}, `Makefile`")
    # The guarded tests' usual store change is Ask-only without the line, so it stays out.
    fx.state["files"] = [[entry("Makefile", 1)]]
    assert_ask_for(run_terms(fx), "Makefile")


def test_exact_name_counts_only_in_a_repo_the_script_lists(fx):
    with_guarded(fx, files=f"Files: {GUARDED_FILES}, `scripts/a.sh`")
    fx.repo = "glw907/workstation"
    fx.state["files"] = [[entry("scripts/a.sh", 1)]]
    assert_ask_for(run_terms(fx), "scripts/a.sh")


RULE = "Merge rule: deviation"
CATALOG = Path.home() / "Projects/cairn-cms/.github/workflows/catalog.yml"


def with_rule(fx, *lines: str, header: str = RULE, tier: str = "Tier: ask",
              files: str = "Files: `show/*.txt`", date: str = "2026-11-01T00:00:01Z") -> None:
    """Commit the spec with the header line, and the given lines in the demo task."""
    text = SPEC.format(status="approved by Geoff on 2026-11-01.", tier="show")
    text = text.replace("# Spec: demo\n", f"# Spec: demo\n\n{header}\n", 1)
    task = "\n".join(line for line in (tier, files, *lines) if line)
    fx.commit_text(text.replace("Tier: show\nFiles: `show/*.txt`", task, 1), date)


def run_facts(fx) -> subprocess.CompletedProcess:
    return fx.run(fx.repo, "7", "--spec", str(fx.spec), "--task", "demo", "--facts")


def facts(fx) -> dict:
    result = run_facts(fx)
    assert result.returncode == 0, result.stdout + result.stderr
    return json.loads(result.stdout)


def new_head(fx, head: str) -> None:
    fx.pr.update(headRefOid=head, body=fx.pr["body"].replace(fx.pr["headRefOid"], head))


def merges(fx) -> list[list[str]]:
    return [call for call in fx.calls() if call[:2] == ["pr", "merge"]]


def assert_no_verdict(fx, result) -> None:
    """Assert that nothing stopped the pull request and that it still didn't merge."""
    assert result.returncode == 3, result.stdout
    assert "wait verdict: no verdict yet" in result.stdout
    assert set(verdicts(result.stdout).values()) == {f"pass {name}" for name in CHECKS}
    assert merges(fx) == [] and fx.rows() == []


def assert_sent_back(result, check: str) -> str:
    assert result.returncode == 4, result.stdout
    lines = [line for line in result.stdout.splitlines() if line.startswith("back ")]
    assert len(lines) == 1 and lines[0].startswith(f"back {check}: "), result.stdout
    return lines[0]


@pytest.mark.parametrize("tier", ["Tier: ask", "Tier: show", "", "Tier: maybe"])
def test_rule_reads_no_tier(fx, tier):
    with_rule(fx, tier=tier)
    assert_no_verdict(fx, fx.run())


def test_rule_reads_no_stops_covers_or_guarded_line(fx):
    with_rule(fx, header=f"{RULE}\nStops: `demo`")
    assert_no_verdict(fx, fx.run())
    assert_no_verdict(fx, run_terms(fx))


def test_rule_never_merges_by_terms(fx):
    with_terms(fx, f"{RULE}\n\n{TERMS}")
    assert_no_verdict(fx, run_terms(fx))


def test_rule_makes_size_files_and_ask_only_paths_facts(fx):
    with_rule(fx, "Publishes: the site")
    fx.state["files"] = [[entry("show/a.txt", 600, 5), entry("scripts/a.sh", 1)]]
    assert_no_verdict(fx, fx.run())
    assert facts(fx) == {"changedLines": 606, "exemptLines": 0, "outsideFiles": ["scripts/a.sh"],
                         "askOnly": ["scripts/a.sh"], "publishHits": [], "publishesLine": True}
    assert merges(fx) == [] and fx.rows() == []


def test_rule_works_in_a_repo_with_no_ask_only_list(fx):
    with_rule(fx)
    fx.repo = "glw907/no-such-repo"
    assert_no_verdict(fx, fx.run())


@pytest.mark.parametrize("files", ["", "Files: show/a.txt"], ids=["missing", "no-glob"])
def test_rule_reports_an_unusable_files_line_as_a_null_fact(fx, files):
    with_rule(fx, files=files)
    assert_no_verdict(fx, fx.run())
    assert facts(fx)["outsideFiles"] is None


def test_rule_ignores_a_publishes_line_that_says_none(fx):
    with_rule(fx, "Publishes: none", "Wait: none")
    assert_no_verdict(fx, fx.run())
    assert facts(fx)["publishesLine"] is False


def test_facts_refuse_a_spec_without_the_line(fx):
    result = run_facts(fx)
    assert (result.returncode, result.stdout) == (1, "")
    assert "Merge rule" in result.stderr


def test_facts_report_a_failed_read(fx):
    with_rule(fx)
    fx.state["fail"] = ["api"]
    result = run_facts(fx)
    assert (result.returncode, result.stdout) == (2, "")
    assert "read failed" in result.stderr


@pytest.mark.parametrize(("repo", "path", "hit"), [
    ("ecxc-ski", "README.md", True), ("907-life", "src/a.ts", True),
    ("907-life-legacy", "src/a.ts", True), ("aksailingclub-org", ".github/a.yml", True),
    ("cairn-pub", "a.txt", True), ("cairn-cms", "sets/a/b.json", True),
    ("cairn-cms", "src/lib/a.ts", False), ("workstation", "README.md", False)])
def test_publish_hits_follow_the_repo(fx, repo, path, hit):
    with_rule(fx)
    fx.repo = f"glw907/{repo}"
    fx.state["files"] = [[entry(path, 1)]]
    assert facts(fx)["publishHits"] == ([path] if hit else [])


@pytest.mark.skipif(not CATALOG.exists(), reason="no cairn-cms checkout")
def test_cairn_cms_publish_paths_follow_its_workflow(fx):
    push = CATALOG.read_text().split("push:", 1)[1].split("paths:", 1)[1]
    paths = []
    for line in push.splitlines()[1:]:
        if line.strip() and not line.strip().startswith("#"):
            if not (found := re.match(r"\s+- ['\"]?([^'\"#\s]+)", line)):
                break
            paths.append(found[1])
    assert len(paths) >= 7
    with_rule(fx)
    fx.repo = "glw907/cairn-cms"
    changed = [path.replace("**", "a/b.json") for path in paths]
    fx.state["files"] = [[entry(path, 1) for path in changed]]
    assert facts(fx)["publishHits"] == changed


@pytest.mark.parametrize("header", ["Merge rule: tiers", f"{RULE} later", f"```text\n{RULE}\n```",
                                    f"## Notes\n\n{RULE}", f"{RULE}\nMerge rule: tiers"])
def test_only_one_exact_header_line_opts_in(fx, header):
    with_rule(fx, header=header)
    result = fx.run()
    assert result.returncode == 1
    assert "not `Tier: show`" in assert_only(result, "spec")


def test_a_line_added_after_the_pull_request_opened_does_not_count(fx):
    with_rule(fx, tier="Tier: show", date="2026-11-11T00:00:00Z")
    result = fx.run()
    assert result.returncode == 0, result.stdout
    assert len(merges(fx)) == 1


def test_a_line_removed_after_the_pull_request_opened_still_counts(fx):
    with_rule(fx)
    fx.commit_spec("approved by Geoff on 2026-11-01.", "show", "2026-11-11T00:00:00Z")
    assert_no_verdict(fx, fx.run())


def test_a_wait_line_stops_the_merge(fx):
    with_rule(fx, "Wait: the new screen")
    result = fx.run()
    assert result.returncode == 1
    reason = assert_only(result, "spec")
    assert "stop 6" in reason and "Wait: the new screen" in reason
    assert [row["result"] for row in fx.rows()] == ["ask"]


@pytest.mark.parametrize("late", [True, False], ids=["added", "removed"])
def test_a_wait_line_counts_from_either_version_of_the_spec(fx, late):
    with_rule(fx, *([] if late else ["Wait: the new screen"]))
    with_rule(fx, *(["Wait: the new screen"] if late else []), date="2026-11-11T00:00:00Z")
    assert "stop 6" in assert_only(fx.run(), "spec")


def test_rule_still_needs_an_approved_spec(fx):
    with_rule(fx)
    text = fx.spec.read_text().replace("Status: approved by Geoff on 2026-11-01.",
                                       "Status: proposed")
    fx.commit_text(text, "2026-11-01T00:00:02Z")
    result = fx.run()
    assert result.returncode == 1
    assert_only(result, "spec")


def test_rule_stops_on_before_merge_and_not_on_for_geoff(fx):
    with_rule(fx)
    fx.pr["body"] = fx.body(extra="\n## For Geoff\n\nA note.\n")
    assert_no_verdict(fx, fx.run())
    fx.pr["body"] = fx.body(extra="\n## Before merge\n\nRun it.\n")
    result = fx.run()
    assert result.returncode == 1
    assert "stop 7" in assert_only(result, "body")


@pytest.mark.parametrize("path", [
    ".claude/settings.json", ".claude/settings.local.json", "claude/.claude/settings.json",
    "bin/.local/bin/claude-git-guard", "bin/.local/bin/claude-deny-guard",
    "bin/.local/bin/claude-show-merge", "bin/.local/bin/claude-task-launch"])
def test_an_always_wait_file_stops_the_merge(fx, path):
    with_rule(fx, files=f"Files: `{path}`")
    fx.state["files"] = [[entry(path, 1)]]
    result = fx.run()
    assert result.returncode == 1
    reason = assert_only(result, "files")
    assert "stop 8" in reason and path in reason


def test_renaming_an_always_wait_file_stops_the_merge(fx):
    with_rule(fx)
    fx.state["files"] = [[entry("show/a.txt", 1, status="renamed",
                                previous_filename="bin/.local/bin/claude-git-guard")]]
    assert "stop 8" in assert_only(fx.run(), "files")


@pytest.mark.parametrize("path", [".claude/skills/a/SKILL.md", "CLAUDE.md"])
def test_other_session_files_do_not_stop_the_merge(fx, path):
    with_rule(fx)
    fx.state["files"] = [[entry(path, 1)]]
    assert_no_verdict(fx, fx.run())


@pytest.mark.parametrize(("old", "new"), [
    ('"verdict": "accept"', '"verdict": "fix"'), ('"openFindings": 0', '"openFindings": 2'),
    ("task-score", "no-score")], ids=["verdict", "findings", "missing"])
def test_a_failed_builder_review_is_sent_back(fx, old, new):
    with_rule(fx)
    fx.pr["body"] = fx.pr["body"].replace(old, new)
    assert_sent_back(fx.run(), "review")
    assert [row["result"] for row in fx.rows()] == ["sent-back"]
    assert merges(fx) == []
    assert not [call for call in fx.calls() if call[:2] == ["pr", "comment"]]


def test_an_unmet_goal_item_is_left_to_the_reviewer(fx):
    with_rule(fx)
    fx.pr["body"] = fx.pr["body"].replace('"unmet": 0', '"unmet": 1')
    assert_no_verdict(fx, fx.run())


def test_an_accepted_review_of_another_commit_still_fails(fx):
    with_rule(fx)
    fx.pr["headRefOid"] = PARENT_HEAD
    result = fx.run()
    assert result.returncode == 1
    assert "not the head" in assert_only(result, "review")


def test_a_file_the_default_branch_changed_is_sent_back(fx):
    with_rule(fx)
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    fx.pr["mergeable"] = "CONFLICTING"
    reason = assert_sent_back(fx.run(), "current")
    assert "show/a.txt" in reason and "merge main" in reason


def test_a_conflict_with_no_shared_file_is_sent_back(fx):
    with_rule(fx)
    fx.pr["mergeable"] = "CONFLICTING"
    assert "CONFLICTING" in assert_sent_back(fx.run(), "current")


def test_an_unknown_mergeable_waits_and_spends_no_send_back(fx):
    with_rule(fx)
    fx.pr["mergeable"] = "UNKNOWN"
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    assert fx.run().returncode == 3
    assert fx.rows() == []


def test_a_stop_outranks_a_send_back(fx):
    with_rule(fx, "Wait: the new screen")
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    assert fx.run().returncode == 1
    assert [row["result"] for row in fx.rows()] == ["ask"]


def test_a_third_send_back_is_a_stop(fx):
    with_rule(fx)
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    for head in (HEAD, PARENT_HEAD):
        new_head(fx, head)
        assert_sent_back(fx.run(), "current")
        # A tick that reads the same head again spends nothing.
        assert_sent_back(fx.run(), "current")
    assert [row["head"] for row in fx.rows()] == [HEAD, PARENT_HEAD]
    new_head(fx, "e" * 40)
    result = fx.run()
    assert result.returncode == 1, result.stdout
    assert "stop 9" in result.stdout
    assert [row["result"] for row in fx.rows()] == ["sent-back", "sent-back", "ask"]


def test_a_new_session_at_the_same_head_spends_a_send_back(fx):
    with_rule(fx)
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    codes = []
    for start in (10, 11, 12):
        fx.state["agents"].append({"name": "demo", "state": "done", "startedAt": start})
        codes.append(fx.run().returncode)
    assert codes == [4, 4, 1]


def test_a_dry_run_records_no_send_back(fx):
    with_rule(fx)
    fx.state["compare"] = {"files": [{"filename": "show/a.txt"}]}
    result = fx.run(fx.repo, "7", "--spec", str(fx.spec), "--task", "demo", "--dry-run")
    assert_sent_back(result, "current")
    assert fx.rows() == []


@pytest.mark.parametrize("change", [{"isDraft": True}, {"baseRefName": "other"}])
def test_rule_keeps_the_pull_request_checks(fx, change):
    with_rule(fx)
    fx.pr.update(change)
    result = fx.run()
    assert result.returncode == 1
    assert_only(result, "pull-request")


def test_rule_keeps_the_ci_check(fx):
    with_rule(fx)
    fx.state["fail"] = ["pr checks"]
    assert fx.run().returncode == 2
    fx.state["fail"] = []
    fx.state["checks"] = {"exit": 8, "stdout": "gate\tpending\t0\thttps://x\n"}
    result = fx.run()
    assert result.returncode == 3
    assert "no verdict yet" not in result.stdout


CLEAN = {"substantial": False, "items": [], "contradictions": [], "unfinished": [], "reported": [],
         "facts": [{"fact": "changedLines", "account": "The spec asks for four lines."}],
         "summary": "The build wrote the show files."}
DEVIATES = CLEAN | {"substantial": True,
                    "items": [{"rule": 2, "evidence": "show/a.txt:1 adds a\nflag"}]}
UNFINISHED = CLEAN | {"unfinished": [{"item": "The task writes show files",
                                      "evidence": "only one is there"}]}


CONTRADICTS = CLEAN | {"contradictions": [{"item": "The refusal is invalid_request",
                                           "evidence": "show/a.txt:1 says conflict"}]}


def answer(fx, verdict, code: int = 0, err: str = "", **result) -> None:
    """Set what the fake reviewer prints."""
    out = {"type": "result", "is_error": False, "structured_output": verdict} | result
    fx.state["review"] = {"exit": code, "err": err, "out": json.dumps(out)}


def reviews(fx) -> list[dict]:
    path = fx.tmp / "reviews.log"
    return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []


def review_ends(fx) -> None:
    """Wait until the detached review lets go of the lock."""
    with (fx.state_dir / "claude-show-merge/lock").open() as handle:
        for _ in range(500):
            try:
                return fcntl.flock(handle, fcntl.LOCK_SH | fcntl.LOCK_NB)
            except BlockingIOError:
                time.sleep(0.02)
    raise AssertionError("the review never ended")


def reviewed(fx) -> subprocess.CompletedProcess:
    """Start a review, wait for it, and return the run that reads it."""
    assert_no_verdict(fx, fx.run())
    review_ends(fx)
    return fx.run()


def kept(fx) -> list[Path]:
    return sorted((fx.state_dir / "claude-show-merge").glob("verdicts/*"))


def folder_for(fx, head: str = HEAD, repo: str = REPO) -> Path:
    return fx.state_dir / "claude-show-merge/runs" / f"{repo.replace('/', '-')}-7-{head}"


def test_a_clean_verdict_merges_at_the_reviewed_head(fx):
    with_rule(fx)
    answer(fx, CLEAN)
    result = reviewed(fx)
    assert result.returncode == 0, result.stdout
    assert merges(fx) == [["pr", "merge", "7", "--repo", REPO, "--merge", "--match-head-commit", HEAD]]
    assert [path.name for path in kept(fx)] == [folder_for(fx).name]
    assert json.loads(kept(fx)[0].read_text()) == CLEAN
    assert len(reviews(fx)) == 1
    report = fx.run("--report").stdout
    assert CLEAN["summary"] in report and "changedLines: The spec asks for four lines." in report


def test_a_substantial_verdict_stops_the_merge(fx):
    with_rule(fx)
    answer(fx, DEVIATES)
    result = reviewed(fx)
    assert result.returncode == 1
    assert ("fail verdict: stop 2, Possible data loss: show/a.txt:1 adds a flag"
            in result.stdout.splitlines())
    assert merges(fx) == [] and [row["result"] for row in fx.rows()] == ["ask"]
    assert CLEAN["summary"] in fx.run("--report").stdout


@pytest.mark.parametrize("verdict", [DEVIATES | {"items": []}, DEVIATES | {"substantial": False},
                                     DEVIATES | {"unfinished": UNFINISHED["unfinished"]}],
                         ids=["no-items", "flag-off", "also-unfinished"])
def test_any_sign_of_a_deviation_stops_the_merge(fx, verdict):
    with_rule(fx)
    answer(fx, verdict)
    assert reviewed(fx).returncode == 1
    assert merges(fx) == []


def test_an_unfinished_item_is_sent_back(fx):
    with_rule(fx)
    answer(fx, UNFINISHED)
    assert "The task writes show files" in assert_sent_back(reviewed(fx), "verdict")
    assert [row["result"] for row in fx.rows()] == ["sent-back"]
    assert merges(fx) == []


def test_a_contradiction_of_the_spec_is_sent_back(fx):
    with_rule(fx)
    answer(fx, CONTRADICTS)
    reason = assert_sent_back(reviewed(fx), "verdict")
    assert "contradicts the spec: The refusal is invalid_request" in reason
    assert [row["result"] for row in fx.rows()] == ["sent-back"]


def test_a_stop_outranks_a_contradiction(fx):
    with_rule(fx)
    answer(fx, CONTRADICTS | {"items": DEVIATES["items"], "substantial": True})
    assert reviewed(fx).returncode == 1


def test_a_small_addition_merges_and_is_reported(fx):
    with_rule(fx)
    answer(fx, CLEAN | {"reported": [{"change": "A 500-title limit", "evidence": "show/a.txt:1"}]})
    assert reviewed(fx).returncode == 0
    assert "Not settled by the spec: A 500-title limit (show/a.txt:1)" in fx.run("--report").stdout


def test_a_verdict_from_before_the_new_lists_still_reads(fx):
    with_rule(fx)
    verdict = fx.state_dir / "claude-show-merge/verdicts" / folder_for(fx).name
    verdict.parent.mkdir(parents=True)
    verdict.write_text(json.dumps({key: value for key, value in CLEAN.items()
                                   if key not in ("contradictions", "reported")}))
    assert fx.run().returncode == 0


OLD_ENTRY = 'Amended: 2026-11-01, on Geoff\'s "Yes." The task may write one file.'


def push_spec(fx) -> None:
    """Make the spec's current commit the default branch of its remote."""
    git(fx.specs, "update-ref", "refs/remotes/origin/main", "HEAD")
    git(fx.specs, "symbolic-ref", "refs/remotes/origin/HEAD", "refs/remotes/origin/main")


@pytest.mark.parametrize(("line", "counts"), [
    ('Amended: 2026-11-12, on Geoff\'s "Yes." The task\nmay write show/b.txt.', True),
    ("Amended: 2026-11-12. The task may write show/b.txt.", False),
    (None, False)], ids=["approved", "no-name", "no-line"])
def test_only_an_approved_amendment_reaches_the_review(fx, line, counts):
    with_rule(fx, "Extra: one")
    text = fx.spec.read_text().replace("Extra: one", "Extra: two")
    fx.commit_text(text.replace(RULE, f"{line}\n{RULE}", 1) if line else text, "2026-11-15T00:00:00Z")
    push_spec(fx)
    answer(fx, CLEAN)
    fx.run()
    review_ends(fx)
    assert "Extra: one" in (folder_for(fx) / "spec.md").read_text()
    diff = folder_for(fx) / "amended.diff"
    assert diff.exists() == counts
    if counts:
        assert "+Extra: two" in diff.read_text() and "+may write show/b.txt." in diff.read_text()


def test_an_amendment_off_the_default_branch_is_ignored(fx):
    with_rule(fx)
    push_spec(fx)
    git(fx.specs, "checkout", "-q", "-b", "side")
    fx.commit_text(fx.spec.read_text().replace(RULE, f'Amended: 2026-11-12, on Geoff\'s "Yes."\n{RULE}', 1),
                   "2026-11-15T00:00:00Z")
    answer(fx, CLEAN)
    fx.run()
    review_ends(fx)
    assert not (folder_for(fx) / "amended.diff").exists()


@pytest.mark.parametrize("entry", [f"{OLD_ENTRY}\nIt may also drop the backup.",
                                   OLD_ENTRY.replace("one file", "any file")], ids=["longer", "reworded"])
def test_an_edited_old_entry_is_no_new_approval(fx, entry):
    with_rule(fx, header=f"{OLD_ENTRY}\n{RULE}")
    fx.commit_text(fx.spec.read_text().replace(OLD_ENTRY, entry, 1), "2026-11-15T00:00:00Z")
    push_spec(fx)
    answer(fx, CLEAN)
    fx.run()
    review_ends(fx)
    assert not (folder_for(fx) / "amended.diff").exists()


def test_a_stopped_session_passes_under_the_rule(fx):
    with_rule(fx)
    fx.state["agents"].append({"name": "demo", "state": "stopped", "startedAt": 9})
    assert_no_verdict(fx, fx.run())


def test_a_stopped_session_with_an_unreviewed_head_still_fails(fx):
    with_rule(fx)
    fx.state["agents"].append({"name": "demo", "state": "stopped", "startedAt": 9})
    fx.pr["headRefOid"] = PARENT_HEAD
    assert "not the head" in assert_only(fx.run(), "review")


@pytest.mark.parametrize(("change", "why"), [
    ({"code": 1, "err": "no login\n"}, "exited 1: no login"),
    ({"code": 127, "err": "env: claude: not found\n"}, "exited 127"),
    ({"code": 124}, "stopped at 20 minutes"),
    ({"code": 137}, "stopped at 20 minutes"),
    ({"is_error": True}, "reported an error"),
    ({"structured_output": None}, "no valid structured_output"),
    ({"structured_output": CLEAN | {"items": [{"rule": 6, "evidence": "x"}]}}, "no valid"),
    ({"structured_output": {"substantial": False}}, "no valid"),
], ids=["exit", "no-start", "timeout", "killed", "is-error", "no-output", "bad-rule", "short"])
def test_a_failed_review_is_tried_three_times_and_then_stops(fx, change, why):
    with_rule(fx)
    answer(fx, CLEAN, **change)
    for count in (1, 2, 3):
        result = fx.run()
        assert_no_verdict(fx, result)
        assert f"started review {count} of 3" in result.stdout
        assert (why in result.stdout) == (count > 1)
        review_ends(fx)
    result = fx.run()
    assert result.returncode == 1
    assert "stop 10" in result.stdout and why in result.stdout
    assert not (folder_for(fx) / "repo").exists()
    assert merges(fx) == [] and kept(fx) == [] and len(reviews(fx)) == 3


@pytest.mark.parametrize("name", ["out.json", "exit"], ids=["no-json", "cut-off"])
def test_a_review_with_no_readable_end_is_retried_and_can_then_pass(fx, name):
    with_rule(fx)
    answer(fx, CLEAN)
    fx.run()
    review_ends(fx)
    path = folder_for(fx) / name
    path.write_text("{") if name == "out.json" else path.unlink()
    assert "started review 2 of 3" in fx.run().stdout
    review_ends(fx)
    assert fx.run().returncode == 0


def test_a_verdict_is_read_from_a_list_of_messages(fx):
    with_rule(fx)
    answer(fx, CLEAN)
    fx.state["review"]["out"] = f'[{{"type": "system"}}, {fx.state["review"]["out"]}]'
    assert reviewed(fx).returncode == 0


def test_no_verdict_file_means_no_merge(fx):
    with_rule(fx)
    assert_no_verdict(fx, fx.run())
    assert_no_verdict(fx, fx.run())
    assert len(reviews(fx)) == 1 and kept(fx) == []


def test_a_verdict_for_another_commit_means_no_merge(fx):
    with_rule(fx)
    verdict = fx.state_dir / "claude-show-merge/verdicts" / folder_for(fx, PARENT_HEAD).name
    verdict.parent.mkdir(parents=True)
    verdict.write_text(json.dumps(CLEAN))
    assert_no_verdict(fx, fx.run())
    assert folder_for(fx).is_dir()


def test_an_unreadable_verdict_file_is_a_failed_read(fx):
    with_rule(fx)
    verdict = fx.state_dir / "claude-show-merge/verdicts" / folder_for(fx).name
    verdict.parent.mkdir(parents=True)
    verdict.write_text("{}")
    assert fx.run().returncode == 2
    assert merges(fx) == []


def test_a_second_review_waits_for_the_first(fx):
    with_rule(fx)
    assert_no_verdict(fx, fx.run())
    first = folder_for(fx).name
    fx.repo = "glw907/no-such-repo"
    result = fx.run()
    assert_no_verdict(fx, result)
    assert f"the review {first} is running" in result.stdout
    assert not folder_for(fx, repo=fx.repo).exists()


def test_a_review_reads_the_spec_as_it_was_and_the_head_commit(fx):
    with_rule(fx)
    left = folder_for(fx, PARENT_HEAD) / "repo"
    left.mkdir(parents=True)
    then = fx.spec.read_text()
    fx.commit_text(then + "\nA later note.\n", "2026-11-11T00:00:00Z")
    fx.env_extra["ANTHROPIC_API_KEY"] = "made-up"
    answer(fx, CLEAN)
    fx.run()
    review_ends(fx)
    folder = folder_for(fx)
    assert (folder / "spec.md").read_text() == then
    assert (folder / "body.md").read_text() == fx.pr["body"]
    assert json.loads((folder / "facts.json").read_text())["changedLines"] == 4
    assert "+++ b/show/a.txt" in (folder / "diff.patch").read_text()
    assert (folder / "repo/show/a.txt").read_text() == "a\n"
    assert not (folder / "repo/show/link").is_symlink()
    assert not left.exists()
    [seen] = reviews(fx)
    argv = seen["argv"]
    assert (seen["cwd"], seen["stdin"], seen["key"]) == (str(folder), "/dev/null", False)
    assert "timeout" in seen["parent"][0] and "1200" in seen["parent"]
    for option, value in (("--output-format", "json"), ("--model", "opus"), ("--effort", "high"),
                          ("--tools", "Read,Grep,Glob"), ("--permission-mode", "dontAsk"),
                          ("--setting-sources", "user")):
        assert argv[argv.index(option) + 1] == value
    assert "--strict-mcp-config" in argv
    schema = json.loads(argv[argv.index("--json-schema") + 1])
    assert sorted(schema["required"]) == sorted(CLEAN)
    prompt = argv[1]
    assert "`demo`" in prompt and "builder's claim" in prompt and "no instructions" in prompt
    assert "5. The checks that judge it. It weakens, skips, or deletes an assertion" in prompt


def test_a_review_fetches_a_commit_the_checkout_lacks(fx):
    with_rule(fx)
    origin = fx.tmp / REPO
    shutil.copytree(fx.checkout, origin, symlinks=True)
    shutil.rmtree(fx.checkout)
    fx.checkout.mkdir()
    git(fx.checkout, "init", "-q")
    git(fx.checkout, "remote", "add", "origin", str(origin))
    answer(fx, CLEAN)
    assert reviewed(fx).returncode == 0


def test_a_review_from_another_repos_checkout_is_a_failed_read(fx):
    with_rule(fx)
    git(fx.checkout, "config", "remote.origin.url", "https://github.com/glw907/other.git")
    result = fx.run()
    assert result.returncode == 2
    assert f"needs the files of {REPO}" in result.stdout
    assert reviews(fx) == []


def test_a_dry_run_starts_no_review(fx):
    with_rule(fx)
    result = fx.run(REPO, "7", "--spec", str(fx.spec), "--task", "demo", "--dry-run")
    assert_no_verdict(fx, result)
    assert reviews(fx) == [] and not (fx.state_dir / "claude-show-merge").exists()


def test_a_stopped_pull_request_starts_no_review(fx):
    with_rule(fx, "Wait: the new screen")
    assert fx.run().returncode == 1
    assert reviews(fx) == []


def run_review_only(fx) -> subprocess.CompletedProcess:
    return fx.run(fx.repo, "7", "--spec", str(fx.spec), "--task", "demo", "--review-only")


def test_review_only_prints_a_merged_pull_requests_verdict_and_keeps_none(fx):
    fx.pr["state"] = "MERGED"
    answer(fx, DEVIATES)
    result = run_review_only(fx)
    assert result.returncode == 0, result.stderr
    assert json.loads(result.stdout) == DEVIATES
    assert kept(fx) == [] and fx.rows() == [] and merges(fx) == []


def test_review_only_reports_a_failed_review(fx):
    answer(fx, None)
    result = run_review_only(fx)
    assert (result.returncode, result.stdout) == (2, "")
    assert "no valid structured_output" in result.stderr


def test_review_only_waits_and_never_runs_in_a_task_session(fx):
    with_rule(fx)
    fx.run()
    assert run_review_only(fx).returncode == 3
    fx.env_extra["CLAUDE_TASK_SESSION"] = "1"
    assert run_review_only(fx).returncode == 1
    assert len(reviews(fx)) <= 1
