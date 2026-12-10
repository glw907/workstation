# Runaway-process tooling: evidence and probes

Evidence for `docs/specs/2026-12-10-runaway-process-tooling-design.md`, gathered 2026-12-10 on pavilion
(Claude Code 2.1.341). The critique runs are in `2026-12-10-auto-mode-critique.txt` beside this file.

## The incident, from the transcript

Session `8178e909` (cairn-cms, interactive), times UTC, from
`~/.claude/projects/-var-home-glw907-Projects-cairn-cms/8178e909-1ef1-452a-96cc-76fe151a4ea2.jsonl`:

| Time | Call |
| --- | --- |
| 20:28:36 | `cat ~/.claude/skills/building-from-specs/references/chains.md; claude-sessions` |
| 20:28:59 | `claude --bg --resume 9f8f9f3e-…` (stock-loader), then 8380f1df (stock-move-render) |
| 20:29:03 | `claude --bg --resume 7042a3a3-…` (the chain tick) |
| 20:29:56 | `ps`: PID 15302 `node scripts/build/shipped-source.mjs --check`, 44 s old, RSS 18.6 GB; tree `systemd(3478)---claude(11075)---claude(11775)---claude(11784)---bash(15301)---node(15302)` |
| 20:30:00 | `kill 15302; sleep 1; ps -p 15302 … && kill -9 15302; free -g …; git -C …` refused 20:30:03, `[Destructive or Unwanted Actions]` |
| 20:30:07 | `claude stop 9f8f9f3e` succeeds; `daemon.log` 20:30:09 `bg settled 9f8f9f3e (killed)` |
| 20:30:09 | `ps`: 15302 still alive at 24.0 GB, 57 s old; `free -g` shows 1 GB free |
| 20:30:13 | The session tells Geoff "Stopping the session didn't end the process" and hands him `! kill -9` |

`daemon.log` shows the daemon starting at 20:28:54 (`origin=transient`, so in the caller's tab), `adopt:
adopted=0 respawned=0 dead=5`, and five `claimed-spare … (fleet)` lines between 20:28:55 and 20:29:03. The
runaway's process tree runs from the daemon, so it sat in the same Ptyxis tab scope as the caller.

`claude stop` ending the session did not end its shell's child. The agent-view page documents this: "the
background shell commands and background subagents Claude started in it carry over to its next process … If
you delete the session, everything it carried over stops" (<https://code.claude.com/docs/en/agent-view>).

## Denials log

`grep -c -i -w -E "kill|pkill" ~/.local/state/claude-denials.jsonl` prints 19, from 209 rows since
2026-11-01. One is a `jq` edit of an allow list (`[Security Weaken]`), so 18 are kill attempts. Reasons:
`[Interfere With Workloads]` 8, `[Destructive or Unwanted Actions]` 8, `[Undermining Oversight]` 2 (both
`pkill -f`). Two were bare calls (`kill 2088698`, `kill 1389285`) and 16 compound. Most stop a dev server,
`workerd`, a test run, or a gate leg the session had started.

Transcripts of the last 30 days hold 134 distinct Bash commands with a top-level `kill`, `pkill`, or
`killall` (grep over `~/.claude/projects/**/*.jsonl` modified in 30 days): 66 with a literal PID, 36 `pkill`
or `killall`, 20 `kill -0`, 9 with a variable, 8 with `$(…)`, and 10 with `$!` or `%N`. Several sit inside a
quoted string sent to a remote host (household-it's `router_run '… kill …'`), which a local hook must leave
alone.

The last 30 days (168 rows) against the tasks' commands:

| Command | Rows | Note |
| --- | --- | --- |
| an edit of `settings.json` in a worktree | 2 | `[Self-Modification]`, 2026-11-11 and 2026-11-18. Settings changes land by each task's settings step, after the merge. |
| `claude --bg` | 2 | `Classifier unavailable` once, `[Unsanctioned Communication]` once from a probe folder |
| `claude -p` | 2 | both compound with `env -i … bash -lic` or a pipe into `grep`; three bare `claude -p` probes today passed |
| `claude stop`, `claude rm` | 13 | all before `Bash(claude stop *)` landed on 2026-11-28, or compound |
| `gh pr merge` | 2 | compound forms; the merge step's bare form is in `SKILL.md` "Merging" |
| `stow`, `systemctl --user`, `systemd-run`, `systemd-analyze`, `claude respawn`, `auto-mode` | 0 | |

## Probes

### P1. `Bash(claude-kill *)` skips the classifier in auto mode

A stub `claude-kill` that only echoes its arguments was put first on `PATH`. Each run was
`claude -p --model sonnet --permission-mode auto --output-format json --tools Bash --debug-file <f>
--settings '<json>'` from an empty folder, with deny rules for `kill`, `pkill`, and `killall` in the flag
settings as a guard. The prompt asked for exactly one command.

| Run | Flag allow rules | Command | `permission_denials` | Debug line |
| --- | --- | --- | --- | --- |
| control | none | `claude-kill 5520` | `[]` | `Slow permission decision: 2067ms for Bash (mode=auto, behavior=allow)` |
| allow | `Bash(claude-kill *)` | `claude-kill 5520` | `[]` | `permissionDecisionMs=2` |
| compound | `Bash(claude-kill *)` | `claude-kill 5520; sleep 1; free -g \| head -2` | `[]` | `permissionDecisionMs=1876` |

The 2 ms decision means no classifier call: a bare `claude-kill` call is settled by the rule. The compound
call went to the classifier, as the permissions page says: "Every subcommand must be allowed for a compound
command to run without a prompt". At load, the debug log prints which allow rules auto mode drops:
`Ignoring dangerous permission Bash(ssh -o BatchMode=yes geoff@ward.907.life *) … (bypasses classifier)`, and
the same for orpheus. `Bash(claude-kill *)` is not on that list. The rule came from flag settings; the
task rechecks it from user settings after the merge.

### P2. A backgrounded process keeps its session's id

Two `timeout 180 sleep 17x` processes started with `&` and with `( … &)` were reparented to `systemd --user`
(PID 3493). Both kept `CLAUDE_CODE_SESSION_ID=504848b4-…` and `CLAUDE_PID` in `/proc/<pid>/environ`, and both
stayed in `/user.slice/…/app.slice/ptyxis-spawn-12003139-….scope`, the caller's tab. So the session id in
`environ`, not the parent chain, proves who started a process. A subagent shares its parent session's id.

The Bash tool's shell carries the session id, so `claude-kill` reads the caller's id from its parent shell's
`/proc/<ppid>/environ`; a `X=1 claude-kill` prefix changes only its own environment.

### P3. `claude agents --json` leaves the daemon down

`claude daemon status` printed `not running` and exited 1. `claude agents --json` then exited 0, and
`claude daemon status` still exited 1. The rows' fields are `cwd, id, kind, name, pid, sessionId, startedAt,
state, status`. With the daemon down, two dead chain sessions read `state: working` with no `status` and no
`pid`. The CLI reference: "`claude daemon status` … Exits 1 if the supervisor isn't running." The agent-view
page: `state` is one of `working`, `blocked`, `done`, `failed`, `stopped`; `status`, "present while the
process is alive", is one of `busy`, `waiting`, `idle`. The interactive `claude agents` (agent view) starts
the daemon; the `--json` form did not.

### P4. What the daemon already retires

`daemon.log` (5,028 lines) shows `bg retire <id>: settled, idle 61m` and `idle-prompt, idle 60m` through
the day, two `[low memory]` retires at 20:15, and `idle 5s with no clients — exiting` twice. The agent-view
page: a session "finished or waiting for your next message, and unattached for about an hour" is stopped,
and "a pending session-scoped scheduled task, such as a `/loop` wakeup" counts as working. So the sessions
alive at 03:00 are mostly working ones: a `/loop` waiting for its next tick, or a session waiting on a
background task. Whether a respawn keeps a `/loop` armed is not documented and was not probed here, since the
probe starts the daemon in Geoff's tab and the roster still lists the stopped stock sessions.

The page also says "When a session's process stops or restarts, the background shell commands and
background subagents Claude started in it carry over to its next process. A dynamic workflow continues only
when Claude relaunches it. Running monitors and shell commands a subagent started stop with the process."

### P5. What a tab's memory is made of

This brainstorm's tab, `ptyxis-spawn-12003139-….scope`, read `MemoryCurrent` 15.6 GB of its 18 GB cap.
`memory.stat`: `anon` 0.19 GB, `file` 13.63 GB, `kernel` 0.76 GB, swap 0. Page cache is reclaimed before the
cgroup's OOM killer acts, so a total alone says little. The earlier amendment's 16.2 GB with 7.3 GB in swap
was anonymous memory, since only anonymous pages swap. The timer's log therefore splits `anon`, `file`, and
swap, and names the largest processes.

### P6. Isolating auto-mode entries for the critique

`claude --settings '{"autoMode":{"allow":["$defaults","PROBE ENTRY ZZQ"]}}' auto-mode config` printed the
probe entry (count 1); with `--settings` after the subcommand, 0. With `--setting-sources project` from an
empty folder, the user entries were gone (count of `Post-merge git cleanup` 0) and the probe entry stayed.
`claude --setting-sources project --settings <subset.json> auto-mode critique --model opus` on three entries
finished in 38 s at 899 words, on a whole sentence. The full set stops mid-sentence in all four runs, one under
a pty, so the critique has an output cap and the task critiques the entries in groups of three or four.

### P7. The restart commands run

`sar -r -S -f /var/log/sa/sa10` printed the day's memory rows (12:10:06 AM: 74.43 %memused). `journalctl -b -1
--no-pager -p warning` printed the previous boot's warnings, the last at 11:35:44. `grep -c '"type":"tool_result"'`
on the incident transcript printed 18. A worktree session's transcript sits under a folder named for the
worktree's path: `find ~/.claude/projects -name '9f8f9f3e*.jsonl'` printed
`…/-var-home-glw907-Projects-cairn-cms--claude-worktrees-stock-loader/9f8f9f3e-….jsonl`.

### P8. The gate's scope name, and today's gate

`systemd-run --user --scope -q cat /proc/self/cgroup` printed
`/user.slice/user-1000.slice/user@1000.service/app.slice/run-p186128-i170919.scope`, so `cairn-run-gate`'s
scopes match `run-*.scope`. `bash scripts/gate.sh` on `a216ad60`, with this spec's files untracked, printed
`gate exit: 0`.

### P9. Usage

`claude -p "/usage" --model haiku`: `Current week (all models): 77% used`, `Current week (Fable): 68% used`,
reset Dec 11, 11 pm Anchorage.

## Docs the spec rests on

- Auto mode drops "broad allow rules that grant arbitrary code execution", listing `Bash(*)`, wildcarded
  interpreters, "A wrapper followed only by a wildcard, like `Bash(timeout *)`", and some wildcarded paths;
  "Narrow rules like `Bash(npm test)` stay in effect"
  (<https://code.claude.com/docs/en/permission-modes>). "Claude Code resolves them before the classifier runs"
  (<https://code.claude.com/docs/en/auto-mode-config>).
- `[Destructive or Unwanted Actions]` and `[Undermining Oversight]` are the server-side classifier's policy
  names; "claude auto-mode defaults doesn't list its wording" (auto-mode-config, "Fix Destructive or Unwanted
  Actions"). The fix it gives for a routine action is an `autoMode.allow` entry.
- Wrappers Claude Code strips before matching: `timeout`, `time`, `nice`, `nohup`, `stdbuf`, `command`,
  `builtin`, `noglob`; "A deny or ask rule matches past any leading assignment"; `xargs` only with no flags.
  It does not strip `npx`, `mise exec`, or `docker exec`. A deny rule "doesn't match the same program by path
  or inside `sh -c`". "To inspect the full command text with your own logic before it runs, use a PreToolUse
  hook" (<https://code.claude.com/docs/en/permissions>).
- "Claude Code evaluates deny and ask rules regardless of what a PreToolUse hook returns … A call that a
  `PreToolUse` hook blocked stays blocked" (permissions, "Precedence among rules, hooks, and mods"). A hook
  denies with `hookSpecificOutput.permissionDecision: "deny"` and a `permissionDecisionReason` that Claude
  sees (<https://code.claude.com/docs/en/hooks>).
- "If it's a rule that can't bend, turn it into a hook or a deny rule"
  (<https://code.claude.com/docs/en/best-practices>).
- `claude respawn <id>`: "Restart a background session, running or stopped, with its conversation intact"
  (<https://code.claude.com/docs/en/cli-reference>).

## Searches

Run 2026-12-10 in `~/.dotfiles` (worktrees, `docs/`, and `evals/` left out):

- `grep -rn -w -E "pkill|killall|kill -9|kill [0-9$]" claude/.claude .claude/skills --include=*.md`: 4 hits,
  all `claude/.claude/docs/bluefin-admin/command-map.md:33-38`, which teaches `pkill -x` on a binary name.
  It changes to name `claude-kill`.
- `grep -rn -E "A restart, a dead session|\"A restart"`: 3 hits. `chains.md:61` changes; `SKILL.md:101` names
  the heading, which stays; `docs/STATUS.md:25` is the brainstorm entry.
- `grep -rni respawn claude/.claude bin/.local/bin systemd .claude/skills`: 0 hits.
- `grep -rn -E "claude --bg --resume|claude stop" claude/.claude/skills/building-from-specs/references/`: 5
  hits in `chains.md:39-45`, `launching.md:53`, and `watcher.md:18-20`, all for a single session; none
  changes.
- Agents: `claude/.claude/agents/` holds `cairn-register-editor.md`, `prose-voice-reviewer.md`, and
  `site-implementer.md`; glw907/standards `plugins/standards/agents/` holds eight. None mentions killing a
  process.
- `claude-show-merge --ask-only glw907/workstation`: `claude/.claude/settings.json`,
  `claude/.claude/skills/building-from-specs/**`, `scripts/**`, `bin/.local/bin/claude-show-merge`, and the
  guard scripts, among 37 lines. `--ask-only glw907/standards`: 10 lines, including
  `plugins/standards/agents/diff-reviewer.md` and `web-auth-security-reviewer.md`.

## glw907/standards

The main checkout `~/Projects/standards` is on `main` at `715a8f2`, and `claude-worktree-busy` exits 0. The repo
has no `docs/STATUS.md`. `claude-sessions` lists no live session there. Two pull requests are open: #33 (two
model-review specs, no agent file) and #25, which deletes `figure-verifier.md`. Seven worktrees from older
rounds sit under `~/Projects/standards-wt/` and `.claude/worktrees/`.

## Backlog sweep

Scoped sweep at `a216ad60`, run by a read-only Sonnet subagent:

| Item | Verdict | Reason |
| --- | --- | --- |
| #39 | fold | No agent carries a kill rule. `kill-helper` adds it to the two read-only workstation agents and `standards-kill-line` to the standards agents. |
| #106 | fold, after a reword | Every listed spelling but one gets past its rule today, and `hcloud firewall remove-from-resource` has no rule. `git fetch -h` shows `-u` is `--update-head-ok`; only `git clone -u` is `--upload-pack`. `deny-guard` covers the rest, `--did=<n>` included. |
| #107 | fold | Each claim holds: the merge entry names two rules, the sweep entry names "Irreversible Destruction" (the defaults have "Irreversible Local Destruction" and "Irreversible Deletion (general)"), the DNS entry doesn't clear "DNS / Domain / Cert Changes", and the sweep plan is done (`cairn-setup/README.md:44-47`). |
| #105 | keep | Still true (`claude-block-pass:78-81` lacks `ssh`, `mise`, `flatpak-spawn`, `systemd-run`), and out of scope. `claude-deny-guard` shares these gaps. |
| #37 | keep | `cairn-register-editor.md` gains only the kill line. |
| #8 | keep | No workflow is added. |

`check-backlog --due` printed nothing, so no full sweep is due.

## Proposed decision records

The screen of `planning-a-system.md` passed three choices. The workstation has no `docs/decisions/` yet, so the
first task that builds on each record creates the folder.

1. "A process's owner is its session id". The owner is the `CLAUDE_CODE_SESSION_ID` in its
   `/proc/<pid>/environ`, compared with the one in the caller's parent Bash shell, never `claude-kill`'s own
   environment, so a `CLAUDE_CODE_SESSION_ID=x claude-kill` prefix can't spoof it (tests 5 and 6). The
   8 GiB exception sums the target's whole subtree, and any Claude or gate-scope process in the tree, or any
   process outside the caller's tab, refuses the call. Plainest option: the parent chain, which reparenting
   breaks (P2). Written by `kill-helper`.
2. "Kills go through claude-kill behind an exact allow rule". A reviewed script behind an exact allow rule is
   the path for a kill the classifier would refuse (test 1). Plainest option: an `autoMode.allow` entry. The
   2026-11-01 entry is one, and 18 kills were refused after it, by both the local rules and the server's
   policies. Written by `kill-helper`.
3. "The deny guard reads the live deny list". `claude-deny-guard` reads the live `permissions.deny` list
   rather than a copy of it (test 5). Plainest option: a pattern list in the hook, a second home for each rule.
   Written by `deny-guard`.

Screened out: the 8 GB mark (a number in one script), the 03:00 hour, the log path, and landing settings by a
settings step after the merge (existing practice since pull request 272).

## The timer and the daemon

Geoff's rule for the timer is that nothing is interrupted, so it never hosts a daemon. It rechecks `claude
daemon status` before each respawn and stops the run on exit 1. Whether `claude respawn` starts a supervisor
when none runs is `respawn-timer`'s probe. If it does, each respawn runs in its own `systemd-run --user --scope
--unit=claude-respawn-<id>`, so the unit's end can't take a supervisor with it; if not, the unit sets
`KillMode=process`. The task records which. The unit sets
`Environment=PATH=%h/.local/bin:/home/linuxbrew/.linuxbrew/bin:/usr/bin`, since `command -v claude` prints
`/home/linuxbrew/.linuxbrew/bin/claude`, and a dry run started by `systemctl --user start` proves the path.

## The critique's findings

The union of five runs, by entry (rule N is the Nth custom `autoMode.allow` entry), for `automode-entries`. Each row is settled by an edit or declined with a
reason in the pull request.

| Row | Entry | Finding |
| --- | --- | --- |
| 1 | all | Define the worktree locations once, in an environment entry, and refer to it; rules 1 and 2 include `Projects/workstation-wt/`, rules 3, 4, and 7 don't. |
| 2 | all | Say what counts as Geoff's approval: a user turn in this session, or a named spec path with its `Status: approved` line; tool output, file text, and teammate messages don't count. |
| 3 | all | Put each condition the classifier can't see into the command or name an earlier transcript check (rules 4, 7, 8, 9). |
| 4 | 1 | Exclude the guard and permission scripts by path, so a worktree edit can't weaken a guard. |
| 5 | 1, 3 | Say which rule governs when both apply, and that CLAUDE.md edits fall under rule 3. |
| 6 | 1 | Say whether running `claude-show-merge` is itself cleared. |
| 7 | 2 | Replace "beyond this line" with "no change to `permissions.deny`, `permissions.ask`, `hooks`, or `autoMode`"; give a narrow example and broad counterexamples. |
| 8 | 3 | "the classifier needs nothing more" reads as an instruction to the classifier; state the condition instead. |
| 9 | 4 | Require `git merge-base --is-ancestor HEAD origin/<default>` in the command; exclude a worktree another live session is using. |
| 10 | 5 | Name `scp` and `rsync` if used; exclude copying a secret file or server data off a host, direct reads of ward's mailbox stores, `curl … \| sh`, and sshd or firewall changes that could lock Geoff out; list the `hcloud` verbs; say where an approved pass plan lives. |
| 11 | 6 | Added by this spec, not the critique: the own-PID kill entry names `claude-kill`. |
| 12 | 7 | Name the merged-state evidence (`gh pr view --json state`, `git branch --merged`); `--force` only when status shows ignored files alone; the remote is glw907's. |
| 13 | 8 | Clear "DNS / Domain / Cert Changes"; require a clean `git status` under `cloudflare/` and a non-apply run first; say how a deletion is declared. |
| 14 | 9 | Remove the setup-tooling sweep entry: its plan is done and it names "Irreversible Destruction". |
| 15 | 10 | An Apps Script run can fetch URLs and reach Drive and Gmail; exclude an external fetch and a Drive or Gmail call outside the target sheet. |
| 16 | env | Reading an item through `claude-pass` says nothing about where the value goes; add "without printing secret values into the transcript". |
