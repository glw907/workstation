# A runaway stops in one call, a crash restart goes one session at a time, and the deny rules hold past wrappers

Status: approved by Geoff, 2026-12-10 ("approved")

The evidence and probes are in `../research/2026-12-10-runaway-process-tooling.md`, and the critique runs are in
`../research/2026-12-10-auto-mode-critique.txt`.

## Intent

Pavilion froze twice on 2026-12-10. After the first crash, a cairn-cms session resumed three sessions in four
seconds. One of them ran `shipped-source.mjs --check` outside `cairn-run-gate` and reached 24 GB in 57 seconds.
Auto mode refused the session's `kill`, `claude stop` left the process running, and the session handed Geoff
`! kill -9`. Asked about backlog #39, #106, and #107, Geoff said "All of the above".

- Goals: a session stops a runaway in its tab with one allowed call, a restart after a crash resumes one session
  at a time, a nightly respawn of idle background sessions logs whether it frees memory, the deny rules hold
  past the wrapper spellings #106 lists, and the auto-mode entries answer the critique.
- Non-goals: #105 (`claude-block-pass`'s wrappers), the oomd module on thinkpad-x1, the check of stock-loader's
  `shipped-source.mjs` edit, and any change to `cairn-run-gate`.
- Failure: `claude-kill` stops a Claude process, a gate's process, another tab's process, or a process tree
  under 8 GB that the caller didn't start; the timer interrupts a session or hosts a daemon; or the hook blocks a
  command no deny rule names, other than `kill`, `pkill`, and `killall`.

## Approaches considered

For the kill, three options, all assembled from documented pieces. The plainest is an `autoMode.allow` entry.
One has existed since 2026-11-01, and the classifier still refused 18 kills. The second is Geoff running
`kill`, the status quo. The pick is a reviewed script behind an exact allow rule, the `vps-conventions` model:
a bare call skips the classifier (probe P1, 2 ms against 2,067 ms).

For #106, the plainest option is one more deny rule per spelling. The permissions page says a deny rule "isn't a
security boundary around the program" and names a PreToolUse hook for checks on command text, so the pick is a
hook (documented).

For the daemon tab, the plainest option is nothing, since the 18G tab cap now ends a runaway. Geoff chose a
nightly respawn (option 3A) with option 2's filter, to learn whether respawn frees memory.

## When it goes wrong

- `claude-kill` sends TERM, waits 5 seconds, then sends KILL. A refusal exits 1 with a fixed code.
- The hook runs under a 10-second timeout with `onFailure: block` and parses in linear time. A command that
  won't parse is denied only when its text names a deny-rule program or a kill word. A missing or unreadable
  settings file lets every call through with a line on stderr.
- The timer does nothing when `claude daemon status` exits 1, and stops at the first such exit mid-run.
- Spend: `/usage` reads 77 percent (all models) and 68 percent (Fable), resetting Dec 11 at 11 pm. At last
  week's 0.5 percent a session, the six tasks cost about 4 percent.

## Mechanisms

`claude-kill <pid>...` is a stdlib Python script, run as `python3 -I`, that takes numeric PIDs only. For each
target it checks the whole process tree, and refuses the call at the first failure:

1. Every process in the tree exists and belongs to the caller's user.
2. None is a Claude process: no `exe` is the Claude binary and no `comm` is `claude`.
3. None sits in a `run-*.scope`, the transient scope `cairn-run-gate` makes (P8).
4. The caller started the target: its `CLAUDE_CODE_SESSION_ID` equals the one in the parent Bash shell's
   `/proc/<ppid>/environ`, never `claude-kill`'s own environment, so a prefix can't spoof it (P2).
5. Otherwise, the whole tree sits in the caller's `ptyxis-spawn-*.scope` and sums more than 8 GiB of `VmRSS`
   plus `VmSwap`.

A refusal prints a fixed code, such as `refused: claude-process`. `--dry-run` prints the verdict and sends
nothing. Each call is logged to `~/.local/state/claude-kill.jsonl` with the check that cleared it. Tests pass a
fixture proc tree to the decision function, and the command always reads `/proc`. Labeled assembled.

`claude-deny-guard` is a stdlib Python PreToolUse hook on `Bash`. It splits the command into top-level segments and strips `env` and its assignments, a leading
path (`./`, `/usr/bin/`), `bash`, `sh`, and `bash -c '…'` (it reads inside the quotes), `npx` with `-y`,
`pnpm dlx`, `xargs` and its flags, a version suffix (`@latest`), and redirections. It rewrites `--did=<n>` as
`--did <n>` and `git clone -u` as `--upload-pack`, then matches each segment against the live
`permissions.deny` list. Quoted arguments, heredoc bodies, and strings sent to `ssh` stay unread. It shares
#105's gaps: `mise exec --`, `flatpak-spawn --host`, `systemd-run`, `"$(which …)"`, `find -exec`, and `ssh host`.
The 27 deny rules stay, holding whatever the hook answers. A top-level `kill`, `pkill`, or
`killall` is denied with this reason, except `kill -0`, `kill -l`, and `kill` of `%N` or `$!`:

```text
Stop a process with `claude-kill <pid>`, as its own Bash call. Its allow rule clears only a bare call, so a
compound command still goes to the classifier. It stops a process this session started, or one over 8 GB in
this terminal tab.
```

Labeled documented.

`claude-respawn-idle` is a stdlib Python script that a user timer runs at 03:00 (`OnCalendar=*-*-* 03:00`,
`Persistent=false`, `Environment=PATH=%h/.local/bin:/home/linuxbrew/.linuxbrew/bin:/usr/bin`). It exits when
`claude daemon status` exits 1. It finds the daemon's tab from the supervisor's cgroup and logs `anon`, `file`,
and swap from `memory.stat`, plus the five largest processes and their session ids (P5). From `claude agents
--json`, which leaves a stopped daemon down (P3), it respawns each background row whose `status` is `idle` and
`state` is `working`, one at a time. It waits up to 120 seconds for each to read `idle` again and rechecks the
daemon before each respawn. It skips rows with no `status` and rows running a background task, subagent,
workflow, or monitor. If the probes find no signal for that work, it skips every `working` row. If they show
`claude respawn` can start a supervisor, each respawn runs in `systemd-run --user --scope
--unit=claude-respawn-<id>`; otherwise the unit sets `KillMode=process`. `--dry-run`, or
`CLAUDE_RESPAWN_DRY_RUN=1`, logs and respawns nothing. The tab is logged again at the end to
`~/.local/state/claude-respawn-idle.jsonl`. Labeled assembled.

A settings change or install is a task's settings step: exact text and its check under `## For Geoff`.
Geoff's session runs it after the merge, the pull, and `dotfiles-pass` "After a merge", and commits it to
main, as for pull requests 272 and 275. A hook is registered only after `command -v` finds its script. Before
that, checks pass the rule or entries through `--settings`, and run a new script by its worktree path.

## Assumptions

| Assumption | Tasks | Source |
| --- | --- | --- |
| A bare `claude-kill` call skips the classifier | `kill-helper`, `deny-guard` | P1, from flag settings; rechecked from user settings after the merge |
| The session id in `environ` survives reparenting | `kill-helper` | P2 |
| `claude agents --json` doesn't start the daemon | `respawn-timer` | P3 |
| A respawn keeps `/loop` armed, runs in the daemon's tab, and starts no supervisor | `respawn-timer` | unproven, so the least proven |
| `--setting-sources project --settings` isolates a candidate entry set | `automode-entries` | P6 |

## Files and searches

The research file lists each search and its hits. These change: `chains.md:61-66`,
`command-map.md:33-38` (teaches `pkill -x`), the two read-only workstation agents, and the standards agents.

## Commands and refusals

The 30-day denials log holds 168 rows. Two refused worktree edits of `settings.json` as `[Self-Modification]`,
which the settings step avoids. None names `stow`, `systemctl --user`, `systemd-run`, `systemd-analyze`,
`claude respawn`, or `auto-mode`, and bare `claude -p` probes passed today. If the 8.5 GB test process
or `respawn-timer`'s `claude --bg` is refused, that item is unmet with its reason; the fixture tests carry the
rule, and the timer takes its fallback.

## Live sessions

`claude-sessions` lists no live background session today. glw907/standards has no `docs/STATUS.md`.

## Tasks

Stops: `kill-helper`, Geoff's merge, which `deny-guard` waits on; then `deny-guard`, which `automode-entries`
waits on; then `automode-entries`, `respawn-timer`, `restart-order`, and `standards-kill-line`, which nothing
waits on. Every task is Ask: each touches an Ask-only path or has a settings step. The spec closes no
milestone.

### Task 1: the nightly respawn

Name: respawn-timer
Tier: ask
Files: `bin/.local/bin/claude-respawn-idle`, `systemd/.config/systemd/user/claude-respawn-idle.*`, `tests/test_claude_respawn_idle.py`, `tests/fixtures/claude-respawn-idle/**`, `claude/.claude/docs/oom-defense.md`
Parent: none

1. Probe first, with a test background session running `/loop 5m` on `date`: its `state` and `status`
   between ticks, while busy, and during a background task; whether a tick fires after `claude respawn`; the
   new process's cgroup; and whether `claude respawn` starts a missing supervisor. After item 3, `claude
   stop` and `claude rm` it.
2. Write the script and units by "Mechanisms", picking the scope or `KillMode` by the probe.
3. Add one paragraph to `oom-defense.md` naming the timer and its log.

Settings step: `stow -R bin systemd`, `systemctl --user daemon-reload`, and `systemctl --user enable --now
claude-respawn-idle.timer`. Then `systemctl --user list-timers claude-respawn-idle.timer` shows the next 03:00.
It runs on each workstation, pavilion first.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `uv run --with pytest --no-project python -m pytest tests/test_claude_respawn_idle.py -q` | `no tests ran`, exit 4 | pass; covers daemon down before and mid-run, each `state`, `busy`, a missing `status`, each background-work signal, one at a time, and the 120-second wait on a fake clock |
| 2 | `systemd-analyze --user verify` on a copy of the two units whose `ExecStart` names the worktree's script | `Unit claude-respawn-idle.service not found.` | prints nothing |
| 3 | `CLAUDE_RESPAWN_DRY_RUN=1 bin/.local/bin/claude-respawn-idle` while the probe session lives; the last log row | command not found | before and after `anon`, `file`, swap, and the top five; the probe session's row with its reason, chosen or skipped |
| 4 | the probe table in the pull request | none | each answer with its output; the loop check shows a `date` line later than the respawn |
| 5 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |
| 6 | settings step: `systemctl --user set-environment CLAUDE_RESPAWN_DRY_RUN=1`, `systemctl --user start claude-respawn-idle.service`, `unset-environment`, then the log's last row | no unit | a dry-run row, so `PATH` reaches `claude` under the user manager |

Reviewer: `standards:diff-reviewer`. Minutes: 60, from pull request 289 (a tested script, 21 measured), the
loop waits, and review. Time clause: 120. Model: Opus at medium. `claude agents --json` output is trusted.

### Task 2: the kill helper

Name: kill-helper
Tier: ask
Files: `bin/.local/bin/claude-kill`, `tests/test_claude_kill.py`, `scripts/check.sh`, `claude/.claude/agents/cairn-register-editor.md`, `claude/.claude/agents/prose-voice-reviewer.md`, `docs/decisions/**`
Parent: none

1. Write decision records 1 and 2 of the research file to `docs/decisions/`, as `Accepted`.
2. Write `claude-kill` by "Mechanisms", with fixture tests. Add `claude-kill`, `claude-deny-guard`, and
   `claude-respawn-idle` to the pytest leg's trigger list.
3. Add to each agent's body: "Stop a process you started with `claude-kill <pid>`, never by name or pattern."
4. Only while `MemAvailable` reads 16 GiB or more and the daemon tab's `memory.current` sits 8.5 GiB under
   its 18G cap, start a process holding 8.5 GiB with another `CLAUDE_CODE_SESSION_ID`, under `timeout 600`.
   Run `claude-kill <pid>` from `claude -p --permission-mode auto`, its allow rule in `--settings`.

Settings step: add `Bash(claude-kill *)` to `permissions.allow` and run `claude-tooling-sync apply`.
`grep -c 'Bash(claude-kill \*)' ~/.claude/settings.json` reads 0 today and 1 after. Rerun P1's allow probe with
no flag rule; its `permissionDecisionMs` stays under 100.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `uv run --with pytest --no-project python -m pytest tests/test_claude_kill.py -q` | `no tests ran`, exit 4 | pass; names cases for the caller id from the parent shell, a spoofing prefix, RSS plus swap, a summed subtree, a Claude process or `run-*.scope` process inside a tree, a small same-tab process with another id, and a large process in another tab |
| 2 | step 4's `claude -p` call, `--output-format json --debug-file` | `claude-kill`: command not found | `permission_denials` `[]`; that call's `permissionDecisionMs` under 100; a `claude-kill.jsonl` row naming check 5; the process gone |
| 3 | `bin/.local/bin/claude-kill --dry-run <pid>` on the task session's Claude process | command not found | exit 1, `refused: claude-process` |
| 4 | the same on a `sleep` under `systemd-run --user --scope` | command not found | exit 1, `refused: gate-scope` |
| 5 | the same on a process over 8 GiB under `systemd-run --user --scope --unit=ptyxis-spawn-test-<n>` with another session id, live only with step 4's headroom; otherwise item 1's fixture carries it | command not found | exit 1, `refused: other-tab` |
| 6 | `grep -c claude-kill` on each of the two agents | `0`, `0` | `1`, `1` |
| 7 | `head -1 docs/decisions/*.md` and `grep -A2 '^## Status' docs/decisions/*.md` | no such folder | "A process's owner is its session id" and "Kills go through claude-kill behind an exact allow rule", each `Accepted` |
| 8 | `grep -c -E 'claude-(kill\|deny-guard\|respawn-idle)' scripts/check.sh` | `0` | `1` |
| 9 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 45, from pull requests 305 and 289 (13 and 21 measured), the
live runs, and review. Time clause: 90. Model: Opus at medium.

### Task 3: the restart order

Name: restart-order
Tier: ask
Files: `claude/.claude/skills/building-from-specs/references/chains.md`
Parent: none

Through `claude-infra`, `chains.md` "A restart, a dead session, or a pause" gains Geoff's order. After a crash,
find the cause first with `journalctl -b -1` and `sar -r -S -f /var/log/sa/sa<DD>`. Then resume one session at
a time. Before each resume, record `grep -c '"type":"tool_result"'` on the transcript that `find
~/.claude/projects -name '<sessionId>.jsonl'` prints. Resume the next only after that count rises, which shows
the previous session's first command has finished. Relaunching stays Geoff's call.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -c 'find the cause first' claude/.claude/skills/building-from-specs/references/chains.md` | `0` | `1` |
| 2 | `grep -c 'one session at a time' claude/.claude/skills/building-from-specs/references/chains.md` | `0` | `1` |
| 3 | `grep -c "find ~/.claude/projects -name '<sessionId>.jsonl'" claude/.claude/skills/building-from-specs/references/chains.md` | `0` | `1` |
| 4 | `grep -c 'first command has finished' claude/.claude/skills/building-from-specs/references/chains.md` | `0` | `1` |
| 5 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 15, from pull requests 317 and 314 (8 and 5 measured). Time
clause: 30. Model: Sonnet at medium.

### Task 4: the standards agents

Name: standards-kill-line
Tier: ask
Files: `plugins/standards/agents/*.md`
Parent: none

In `~/Projects/standards`, add to each agent's body, below its frontmatter: "Stop only a process you started,
by the PID you recorded at its start, never by name or pattern." The plugin is published for developers who
have no `claude-kill`, so the line names none.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -L 'never by name or pattern' plugins/standards/agents/*.md` | all 8 files | nothing: every file in the folder at build time |
| 2 | `grep -c claude-kill plugins/standards/agents/*.md` | `0` each | `0` each |
| 3 | for each file, the line sits after the closing `---` of its frontmatter | none | yes |
| 4 | `gh pr checks <n> --repo glw907/standards` | none | exit 0 |

Reviewer: `standards:diff-reviewer`. Minutes: 20, with the CI wait. Time clause: 40. Model: Sonnet at medium.

### Task 5: the deny guard

Name: deny-guard
Tier: ask
Files: `bin/.local/bin/claude-deny-guard`, `tests/test_claude_deny_guard.py`, `bin/.local/bin/claude-show-merge`, `tests/test_claude_show_merge.py`, `.claude/skills/dotfiles-pass/SKILL.md`, `claude/.claude/docs/bluefin-admin/command-map.md`, `docs/decisions/**`
Parent: kill-helper

1. Write decision record 3 to `docs/decisions/`.
2. Write the hook by "Mechanisms". It reads `~/.claude/settings.json`, or `--settings <path>` in tests, whose
   fixtures go in `tmp_path`.
3. Add the three scripts to `ASK_ONLY` in `claude-show-merge`, its test's mirror list, and the unattended-work
   list in `dotfiles-pass` "Paths".
4. In `command-map.md:33-38`, replace the `pkill -x` advice with `claude-kill`.

Settings step, after `stow -R bin` and `command -v claude-deny-guard`: register the hook in the `PreToolUse`
`Bash` list after `claude-git-guard`, with `"timeout": 10` and `"onFailure": "block"`, and add
`Bash(hcloud firewall remove-from-resource *)` to `permissions.deny`. Run `claude-tooling-sync apply`; `grep -c
claude-deny-guard ~/.claude/settings.json` reads 0 today and 1 after.

Each row's command is `printf '%s' '{"tool_name":"Bash","tool_input":{"command":"<spelling>"}}' |
bin/.local/bin/claude-deny-guard --settings <fixture>`, the fixture holding today's deny list and the new rule.
Today each prints `claude-deny-guard: command not found`, exit 127.

| Spelling | Rule it gets past today | After |
| --- | --- | --- |
| `./scripts/dry-run.sh` | `Bash(scripts/dry-run.sh)` | deny |
| `bash scripts/dry-run.sh` | `Bash(scripts/dry-run.sh)` | deny |
| `scripts/dry-run.sh > /tmp/out.txt` | `Bash(scripts/dry-run.sh)` | deny |
| `npx wrangler@latest r2 bucket lock remove b` | `Bash(npx wrangler r2 bucket lock remove *)` | deny |
| `npx -y wrangler r2 bucket lock set b` | `Bash(npx wrangler r2 bucket lock set *)` | deny |
| `pnpm dlx wrangler r2 bucket lock remove b` | `Bash(wrangler r2 bucket lock remove *)` | deny |
| `voipms-sms --did=9075550100 send hi` | `Bash(voipms-sms --did * send *)` | deny |
| `env X=1 hcloud server delete s1` | `Bash(hcloud * delete *)` | deny |
| `xargs -n1 hcloud server delete` | `Bash(hcloud * delete)` | deny |
| `bash -c 'hcloud server delete s1'` | `Bash(hcloud * delete *)` | deny |
| `/usr/bin/hcloud server rebuild s1` | `Bash(hcloud * rebuild *)` | deny |
| `hcloud firewall remove-from-resource fw --type server --server s1` | no rule | deny |
| `git clone -u /tmp/x repo` | `Bash(git * --upload-pack*)` | deny |
| `kill 12345`, `pkill -f node`, `killall node` | none; the classifier | deny with the `claude-kill` reason |
| `kill -0 12345`, `kill %1`, `kill $!`, `git fetch -u origin` (`--update-head-ok`), `ssh geoff@ward.907.life 'sudo kill 123'`, `hcloud server list` | none | no output, exit 0 |
| `git commit -m "replace pkill -x"`, a heredoc commit body naming `hcloud server delete`, `echo "kill 1"`, `gh pr create --body '…kill…'`, `claude-kill 123` | none | no output, exit 0 |
| `env X=1 hcloud server delete s1` with no `--settings` and `HOME` pointing at a missing, then a malformed, settings file | none | exit 0, one line on stderr |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `uv run --with pytest --no-project python -m pytest tests/test_claude_deny_guard.py -q` | `no tests ran`, exit 4 | pass, every row above |
| 2 | `time` on a 10 KB command of separators and no spaces, and on nested `bash -c` with `$(` | command not found | each under 1 second |
| 3 | `claude -p --permission-mode auto --settings <file registering the hook by its worktree path>` on `env X=1 hcloud server delete s1`, then on `hcloud server list` | no hook | the first denied with the hook's reason, the second runs; Claude Code honors `hookSpecificOutput.hookEventName` and `permissionDecision` |
| 4 | `claude-show-merge --ask-only glw907/workstation \| grep -c -E 'claude-(kill\|deny-guard\|respawn-idle)'` | `0` | `3` |
| 5 | `grep -c -E 'claude-(kill\|deny-guard\|respawn-idle)' .claude/skills/dotfiles-pass/SKILL.md` | `0` | `1` or more, naming all three |
| 6 | `grep -c 'pkill -x' claude/.claude/docs/bluefin-admin/command-map.md`, then `grep -c claude-kill` on it | `1`, `0` | `0`, `1` |
| 7 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 40, from pull requests 305 and 289, with the spelling table.
Time clause: 80. Model: Opus at medium. The command text is model output and untrusted.

### Task 6: the auto-mode entries

Name: automode-entries
Tier: ask
Files: `docs/research/2026-12-10-automode-candidate.json`, `docs/research/2026-12-10-automode-critique-*.txt`
Parent: deny-guard

Through `claude-infra`, write the block as a full settings object, `{"autoMode":{…}}`, in the candidate file. It settles or declines each of the 16 rows of the research
file's critique table, drops the setup-tooling sweep entry, and has the PID-stop entry name `claude-kill`.
Critique it in groups of three or four entries with `claude --setting-sources project --settings <group>
auto-mode critique --model opus` from an empty folder (P6), keeping each run as `automode-critique-<n>.txt`.

Settings step: copy the candidate's `autoMode` over the tracked one with one `python3 -I` call, run
`claude-tooling-sync apply`, and check `claude auto-mode config` lists the new entries.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | the pull request's row table | none | rows 1 to 16, each with its edit, or its reason of at least one sentence |
| 2 | each `automode-critique-<n>.txt` | the full set stops mid-sentence (502 to 809 words) | each ends on a whole sentence |
| 3 | `grep -c -E 'Irreversible Destruction\|setup-tooling-sweep'` on the candidate (today on `claude/.claude/settings.json`) | `1` | `0` |
| 4 | `jq` on the candidate's PID-stop entry | it clears a bare `kill` by a recorded PID | it names `claude-kill` and clears no bare `kill` |
| 5 | a `python3 -I` comparison of the candidate with the tracked block | none | `environment` holds its 13 entries, `$defaults` is first in each list, and every entry sits in some critique group |
| 6 | `claude --setting-sources project --settings <candidate> auto-mode config` | runs | lists every candidate entry |
| 7 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 35, from pull request 310 (9 measured) and the critique runs at
38 seconds each. Time clause: 70. Model: Opus at medium.

## Backlog sweep

#39, #106, and #107 fold. #106 is reworded first: `git fetch -u` is `--update-head-ok`, so only `git clone -u`
gets past. #105, #37, and #8 keep. `check-backlog --due` printed nothing.

## Decision records

The research file gives three proposed records: ownership by session id, a reviewed script behind an exact
allow rule for kills, and a hook that reads the live deny list.

## Calls made

- The 8 GB mark, 03:00, "first command finished" as the resume signal, and the round as one spec.
- Change from the playback: the standards agents get #39's portable wording, and the two workstation agents
  name `claude-kill`.
- The rule reaches every session through the hook's reason, not a CLAUDE.md line: a hook is the strongest form
  `claude-infra` names.
- The hook is a new file, the deny rules stay, and it reads the live deny list, one home per rule.
- (Claude) The standards wording is a sixth task, since a task ends in one pull request in one repo.
- (Claude) The hook lets `kill -0`, `kill -l`, `kill %N`, and `kill $!` run, reads no quoted or remote text, and
  fails open on a missing settings file.
- (Claude) `claude-kill` sums the target's subtree against 8 GiB and refuses any tree holding a Claude or gate
  process, or reaching outside the caller's tab.
- (Claude) The timer rechecks the daemon before each respawn, never hosts one (a scope or `KillMode=process`,
  by probe), skips `blocked` and status-less rows, and logs `anon`, `file`, swap, and the top five.
- (Claude) `kill-helper` alone edits the pytest leg and `deny-guard` alone `ASK_ONLY`, for all three scripts.
- (Claude) `automode-entries` writes a candidate file, so the critique and the review read the same text.
