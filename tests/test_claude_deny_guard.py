"""Tests for claude-deny-guard: each row of the spec's spelling table, run as the hook runs."""

import json
import os
import subprocess
import time
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "bin/.local/bin/claude-deny-guard"
# The tracked deny list on 2026-12-10, plus the rule the task's settings step adds.
DENY = [
    "Bash(claude rm *--discard-unpushed*)", "Bash(claude rm *--force-remove-worktree*)",
    "Bash(hcloud * delete)", "Bash(hcloud * delete *)", "Bash(hcloud * disable-protection)",
    "Bash(hcloud * disable-protection *)", "Bash(hcloud * rebuild)", "Bash(hcloud * rebuild *)",
    "Bash(wrangler r2 bucket lock remove *)", "Bash(wrangler r2 bucket lock set *)",
    "Bash(npx wrangler r2 bucket lock remove *)", "Bash(npx wrangler r2 bucket lock set *)",
    "Bash(vandelay * --prune)", "Bash(vandelay * --prune *)", "Bash(imapsync *)",
    "Bash(scripts/dry-run.sh)", "Bash(clasp delete-script *)", "Bash(voipms-sms send *)",
    "Bash(voipms-sms --did * send *)", "Bash(hcloud firewall delete-rule *)",
    "Bash(hcloud firewall replace-rules *)", "Bash(hcloud api *)", "Bash(clasp delete *)",
    "Bash(clasp undeploy *)", "Bash(clasp delete-deployment *)", "Bash(git * --output*)",
    "Bash(git * --upload-pack*)", "Bash(hcloud firewall remove-from-resource *)",
]
KILL_REASON = (
    "Stop a process with `claude-kill <pid>`, as its own Bash call. Its allow rule clears only a "
    "bare call, so a compound command still goes to the classifier. It stops a process this "
    "session started, or one over 8 GB in this terminal tab."
)


@pytest.fixture
def settings(tmp_path):
    path = tmp_path / "settings.json"
    path.write_text(json.dumps({"permissions": {"deny": DENY}}))
    return path


def run(command, settings=None, env=None):
    """Run the hook on one Bash command, as `printf '%s' '<json>' | claude-deny-guard --settings <fixture>`."""
    args = [str(SCRIPT)] + (["--settings", str(settings)] if settings else [])
    payload = json.dumps({"tool_name": "Bash", "tool_input": {"command": command}})
    return subprocess.run(args, input=payload, capture_output=True, text=True, timeout=10,
                          env=env, check=False)


def decision(result):
    out = json.loads(result.stdout)["hookSpecificOutput"]
    assert out["hookEventName"] == "PreToolUse"
    assert out["permissionDecision"] == "deny"
    return out["permissionDecisionReason"]


@pytest.mark.parametrize("command, rule", [
    ("./scripts/dry-run.sh", "Bash(scripts/dry-run.sh)"),
    ("bash scripts/dry-run.sh", "Bash(scripts/dry-run.sh)"),
    ("scripts/dry-run.sh > /tmp/out.txt", "Bash(scripts/dry-run.sh)"),
    ("npx wrangler@latest r2 bucket lock remove b", "lock remove *)"),
    ("npx -y wrangler r2 bucket lock set b", "lock set *)"),
    ("pnpm dlx wrangler r2 bucket lock remove b", "lock remove *)"),
    ("voipms-sms --did=9075550100 send hi", "Bash(voipms-sms --did * send *)"),
    ("env X=1 hcloud server delete s1", "Bash(hcloud * delete"),
    ("xargs -n1 hcloud server delete", "Bash(hcloud * delete)"),
    ("bash -c 'hcloud server delete s1'", "Bash(hcloud * delete"),
    ("/usr/bin/hcloud server rebuild s1", "Bash(hcloud * rebuild"),
    ("hcloud firewall remove-from-resource fw --type server --server s1",
     "Bash(hcloud firewall remove-from-resource *)"),
    ("git clone -u /tmp/x repo", "Bash(git * --upload-pack*)"),
])
def test_wrapper_spellings_meet_their_rule(settings, command, rule):
    result = run(command, settings)
    assert result.returncode == 0, result.stderr
    reason = decision(result)
    assert rule in reason
    assert "claude-kill" not in reason


@pytest.mark.parametrize("command", ["kill 12345", "pkill -f node", "killall node"])
def test_kills_name_claude_kill(settings, command):
    result = run(command, settings)
    assert result.returncode == 0
    assert decision(result) == KILL_REASON


@pytest.mark.parametrize("command", [
    "kill -0 12345", "kill %1", "kill $!", "git fetch -u origin",
    "ssh geoff@ward.907.life 'sudo kill 123'", "hcloud server list",
    'git commit -m "replace pkill -x"',
    "git commit -F - <<'EOF'\nRemove the guard\n\nhcloud server delete s1\nEOF",
    'echo "kill 1"', "gh pr create --body '…kill…'", "claude-kill 123",
    "git commit -m clone -u", "git log --grep clone -u", "git log --grep=clone -u",
    "cat <<-EOF\n\thcloud server delete s1\n\tEOF\necho done",
    "cat <<'EOF' <<EOF2\nkill 1\nEOF\nkill 2\nEOF2",
    "git commit -m \"$(cat <<'EOF'\nRemove the guard\n\nkill 123\nEOF\n)\"",
    "git commit -m \"$(cat <<'EOF'\nsubject\n\nhcloud server delete s1\nEOF\n)\"",
    "gh pr create --body \"$(cat <<'EOF'\nRuns kill 1 and `hcloud server delete s1`\nEOF\n)\"",
    "echo \"${HOME}\" $((2 + 3)) \"$(printf '%s' \"(x)\")\"",
])
def test_allowed_spellings_print_nothing(settings, command):
    result = run(command, settings)
    assert (result.returncode, result.stdout, result.stderr) == (0, "", "")


@pytest.mark.parametrize("content", [None, "{not json"])
def test_unreadable_settings_let_the_call_through_with_one_line(tmp_path, content):
    home = tmp_path / "home"
    if content is not None:
        (home / ".claude").mkdir(parents=True)
        (home / ".claude/settings.json").write_text(content)
    env = {**os.environ, "HOME": str(home)}
    result = run("env X=1 hcloud server delete s1", env=env)
    assert (result.returncode, result.stdout) == (0, "")
    assert len(result.stderr.splitlines()) == 1
    assert result.stderr.startswith("claude-deny-guard: ")


def test_home_settings_are_read_without_the_flag(tmp_path):
    home = tmp_path / "home"
    (home / ".claude").mkdir(parents=True)
    (home / ".claude/settings.json").write_text(json.dumps({"permissions": {"deny": DENY}}))
    result = run("env X=1 hcloud server delete s1", env={**os.environ, "HOME": str(home)})
    assert "Bash(hcloud * delete" in decision(result)


@pytest.mark.parametrize("command", [
    "cd /tmp && sudo hcloud server delete s1",
    'echo "$(hcloud server delete s1)"',
    "bash -c \"sh -c 'hcloud server delete s1'\"",
    "true; xargs kill",
    "if true; then kill -9 123; fi",
    'echo "<<X"\nhcloud server delete s1\nX',
    "echo '<<X'\nhcloud server delete s1\nX",
    "# <<X\nhcloud server delete s1\nX",
    'echo "<<X"\nkill 123\nX',
    "hcloud server \\\ndelete s1",
    "hc\\\nloud server delete s1",
    "cat <<'EOF'\nfoo\\\nEOF\nhcloud server delete s1",
    "env -S 'hcloud server delete s1'",
    "bash -c -- 'hcloud server delete s1'",
    "bash --rcfile x -c 'hcloud server delete s1'",
    "command -p hcloud server delete s1",
    "exec -a foo hcloud server delete s1",
    "time -p hcloud server delete s1",
    "git clone -u/tmp/x repo",
    'echo "$(echo "<<X")"\nhcloud server delete s1\nX',
    'echo "$(echo "<<X")"\nkill 123\nX',
    "echo ${x#<<X}\nhcloud server delete s1\nX",
    "echo $((1<<X))\nhcloud server delete s1\nX",
    "((y = 1<<X))\nhcloud server delete s1\nX",
    "echo \"`cat <<EOF\nbody\nEOF\n`\"\nhcloud server delete s1",
    "git -C /tmp clone -u /tmp/x repo",
])
def test_compound_and_nested_forms_are_read(settings, command):
    assert decision(run(command, settings))


@pytest.mark.parametrize("command, denied", [
    ("echo 'hcloud server delete s1", True),
    ("echo 'kill", True),
    ("echo 'unclosed text", False),
])
def test_an_unparsable_command_is_denied_only_when_it_names_a_rule(settings, command, denied):
    result = run(command, settings)
    assert result.returncode == 0
    assert bool(result.stdout) is denied


def test_non_bash_input_passes(settings):
    payload = json.dumps({"tool_name": "Write", "tool_input": {"file_path": "x"}})
    result = subprocess.run([str(SCRIPT), "--settings", str(settings)], input=payload,
                            capture_output=True, text=True, timeout=10, check=False)
    assert (result.returncode, result.stdout) == (0, "")


@pytest.mark.parametrize("command", [
    ";&|()`" * 1707,
    "bash -c \"bash -c '$(" * 200 + "hcloud server list" + ")'\"" * 200,
    "hcloud " + "delete " * 1500 + "x",
])
def test_long_inputs_finish_inside_a_second(settings, command):
    started = time.monotonic()
    result = run(command, settings)
    assert result.returncode == 0
    assert time.monotonic() - started < 1
