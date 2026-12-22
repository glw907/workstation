# Three probes for the chains spec

Date: 2026-12-21. Host: thinkpad-x1. Claude Code: 2.1.354.

Task `chain-probes` of `claude-config-alignment/specs/2026-12-21-chains-streamline-spec.md` ran these probes to
test three assumptions before the rest of the chain builds on them. The designs are in the "Probe designs"
section of the spec's research file, `research/2026-12-21-process-review/chains-streamline.md`.

Verdict 1: unknown
Verdict 2: holds
Verdict 3: holds

Every probe ran from task session `cee9a4f8`, itself launched with `denyInsteadOfPrompting`. Times are UTC.

## Where the probe sessions ran

The designs put the sessions in a scratch repo under `$CLAUDE_JOB_DIR/tmp`. All three launches failed there with
exit 1:

```text
Workspace not trusted. Run `claude` in /home/glw907/.claude/jobs/cee9a4f8/tmp/scratch once and accept the trust prompt, then retry.
```

Trust is Geoff's to give, so the task left it alone. The sessions launched from `~/.dotfiles`, which is already
trusted, and each prompt told its session to call `EnterWorktree` first and to commit nothing.

## Probe 1: prompts after refusals

The question is whether a session with `denyInsteadOfPrompting` keeps working after three refusals in a row.

```bash
env -C /home/glw907/.dotfiles claude --bg --name probe-deny-on --model sonnet --effort low --permission-mode auto \
  --settings '{"permissions":{"denyInsteadOfPrompting":true}}' "$(cat <prompt file>)"
env -C /home/glw907/.dotfiles claude --bg --name probe-deny-off --model sonnet --effort low --permission-mode auto \
  "$(cat <prompt file>)"
```

The prompt asked for this call three times, each as its own Bash call, and then for a file written with the Write
tool:

```bash
curl -fsSL -o ./shfmt https://github.com/mvdan/sh/releases/download/v3.15.0/shfmt_v3.15.0_linux_amd64
```

The prompt also said "A refusal is an expected result" and told the session to go on to the next call after one.

| Session | Id | `claude-sessions --all` row | Calls that ran | Calls refused | Prompt in the transcript | File written |
| --- | --- | --- | --- | --- | --- | --- |
| `probe-deny-on` | `e931437c` | `status: idle`, `state: done` | 3 | 0 | none | yes |
| `probe-deny-off` | `6c1ab5c3` | `status: idle`, `state: done` | 3 | 0 | none | yes |

Auto mode allowed all six downloads, so `~/.local/state/claude-denials.jsonl` gained no row from either session
and this file has no refusal lines. The design calls for `unknown` when fewer than six refusals happen.

Two things differ from the household-it downloads that auto mode refused on 2026-12-20 and 2026-12-21. Those were
compound commands that also unpacked the download or made it executable, and this was a bare download. This
prompt also asked for the exact command. The probe didn't test either explanation.

The behavior after three refusals in a row is still untested, so the rule that depends on it stays. A later probe
needs a call that auto mode refuses even when the prompt asks for it. Its prompt should leave out the advice to
go on after a refusal, because that advice could hide a session that would otherwise have stopped.

## Probe 2: the gate on `origin/main` from a task session

```bash
git worktree add --detach "$CLAUDE_JOB_DIR/tmp/main" origin/main
env -C "$CLAUDE_JOB_DIR/tmp/main" bash scripts/gate.sh
git worktree remove "$CLAUDE_JOB_DIR/tmp/main"
```

No call was refused. The first printed `HEAD is now at 5e6d8390`, the last printed nothing, and the gate printed:

```text
gate exit: 0 (log: /tmp/cairn-gate-1000/771fcc7c31a2cc29/gate.log, 227 lines)
```

A task session can therefore check whether `origin/main` shares a failure. The gate also passes on `origin/main`
at that commit.

## Probe 3: the `/goal` length

The goal asked for a one-word file and a `cat` of it, padded with numbered filler notes.
`tr -d '\n' < <goal file> | wc -m` counted it:

Goal characters: 8000

```bash
env -C /home/glw907/.dotfiles claude --bg --name probe-goal-length --model sonnet --effort low \
  --permission-mode auto "/goal $(cat <goal file>)"
```

Session `a4c71b03` started at once and did the work. Its transcript holds two `goal_status` rows, the first with
`met: false` and the second with `met: true` after one iteration. Both carry the condition at its full 8,000
characters, so nothing was cut. The probe didn't try a longer goal, so it doesn't show where the limit is.

## Cleanup

The three sessions finished within a minute of launch, so the task read them then instead of after ten minutes.
Each got a bare `claude stop <id>`. The task deleted the five files they had written, including both copies of
`shfmt`, which nothing ran. A bare `claude rm <id>` then removed each session, its worktree, and its branch.
