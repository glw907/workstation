# Evidence for the shared workstation design

The spec is `../specs/2026-12-25-shared-workstation-design.md`. Every probe ran on pavilion on 2026-12-25: 31.1 GiB
of RAM, 12 CPUs, zram swap, systemd 262, Claude Code 2.1.358. Probes used units named `claudeprobe-*`, all since
removed. Sizes are GiB unless a line says otherwise.

## What the machine does today

The gate figures come from `~/.local/state/cairn-run-gate/runs.jsonl` and the replay scripts of the session that
commissioned this spec. "Heavy" is `cairn-run-gate`'s lane for gates that launch a browser.

| Measure, 14 days | Value |
| --- | --- |
| Heavy gates | 652 runs, 122.4 h running, 78.0 h waiting, p90 wait 22 min |
| The same, recounted later on 2026-12-25 | 712 runs, 130.0 h running, 78.1 h waiting |
| Peak of a cairn-cms heavy gate, p50 / p90 / max | 8.5 / 11.4 / 12.8 |
| Peak of a dubplate heavy gate, p50 / p90 / max | about 4 / under 5 / 5.8 |
| Heavy runs that vanished without cleaning up | 57 |
| Heavy gates that failed | 92 of 288 (cairn-cms), 71 of 349 (dubplate), mostly real |
| Memory available with no heavy gate running, p10 / p50 | 17.5 / 19.8 |
| Bash calls | about 47,000 |
| Test, build, and script calls over 30 s outside a gate | about 24 h, two or more at once for 1.8 of 22 h |

The last row leaves out background calls, which return at once, so their run time is in no transcript. The recount
differs because its window ends later and it counts every heavy row that carries an end time.

Green run times in minutes, lock wait taken out, over the same 14 days:

| Gate | Runs | p50 | p90 |
| --- | --- | --- | --- |
| cairn-cms `npm run lane:fast -- --range <sha>..HEAD && check-backlog` | 266 | 10.1 | 18.5 |
| dubplate `bash scripts/check.sh --merge` | 198 | 12.3 | 14.6 |
| dubplate `bash scripts/check.sh --scope-changed` | 184 | 13.6 | 14.4 |

No record holds what a command outside a gate peaks at. The nearest one is the journal's `memory peak` line for
each terminal tab, which covers Claude and everything it ran outside a gate, page cache included. Over 14 days and
65 tabs that read p50 3.3, p90 13.6, p95 15.7, and max 18.0, the tab cap. It is an upper bound for one tab and
says nothing about one command.

### The replay

It replays the 14 days of heavy gates against the memory that `sar` recorded, with fixed peaks of 12 and 5. Each
cell is hours lost to waiting plus slowdown.

| Rule | Gates don't slow each other | 25 percent slower | 40 percent slower |
| --- | --- | --- | --- |
| One at a time (today) | 80.5 | 80.5 | 80.5 |
| A pair starts when it fits and 2 stays free | 24.0 | 34.4 | 42.7 |
| Only two small gates may pair | 35.5 | 43.7 | 50.5 |

The replay leaves out what other Claude commands hold and the pool's ceiling. It doesn't use the history rule
the spec picks, so the real gain is smaller by an amount nobody has measured.

## Probes of the shell prefix

`CLAUDE_CODE_SHELL_PREFIX` was set only in one `claude -p --model haiku` command's environment, or in a throwaway
project's settings file.

| # | Question | What happened |
| --- | --- | --- |
| P1 | What does it wrap? | Bash calls, Monitor commands, shell-form hooks (user and plugin), and stdio MCP server starts, always as one argument. The docs don't name Monitor. |
| P2 | Can the wrapper tell a command from a hook? | Yes. Hooks and MCP servers had `CLAUDE_PROJECT_DIR` set, as the docs say. Bash and Monitor commands had none, which the docs don't promise. |
| P3 | Can a command enter the pool without a parent process? | Yes. The wrapper asks systemd over D-Bus to move its own PID into a new scope, then runs `exec bash -c "$1"`. Exit code, standard input, output, and folder were unchanged. In 40 of 40 calls a grandchild was in the pool. |
| P4 | What if D-Bus is missing? | The command ran plainly, once, and kept its exit code. |
| P5 | What does it cost? | 26 ms a call with the final wrapper and 2 ms plain, on a busy machine. A form that polls without `sleep` took 7 ms. |
| P6 | What if the wrapper file is missing? | Every Bash call was blocked, because a hook with `onFailure: "block"` couldn't start. MCP servers failed too. The five guard hooks carry the same exposure today. A longer inline prefix with its own fallback failed on quoting and blocked everything too. |
| P7 | Does a settings change reach open sessions? | Adding the key took effect in a running session. Removing it did not. |
| P8 | A 3-second timeout? | The command moved to the background and finished normally. |
| P9 | A stopped background command? | The whole process tree in its scope ended. |
| P10 | A process the command leaves behind (`setsid`)? | It kept running after the session ended, inside its scope, and still counted against the pool. |
| P11 | A gate started by a pooled command? | `systemd-run --slice=<pool>` put it beside the command's scope, not inside it. |
| P12 | The off file? | With it in place the wrapper ran the command plainly, outside the pool. |

P7 used project settings and `-p`. User settings, a `--bg` session, the status line, and thinkpad-x1 were not
tested. Neither was a Claude daemon first started by a pooled command. Today the daemon runs in the scope of
whichever terminal tab ran `claude --bg`, so in the pool it would share one command's memory limit with its
background sessions, which hold about 0.3 each.

## Probes of the memory limits

| # | Test | What happened |
| --- | --- | --- |
| M1 | A command over its own limit (200 MB limit, 400 MB program) | Only that program died, exit 137. Its shell and a neighbour lived. Its scope read `oom 1`, `oom_kill 1`. |
| M2 | M1 through Claude (600 MB limit, 2 GB program) | Exit 137, which Claude saw. |
| M3 | The joint ceiling, one large and two small commands | Only the large one died. |
| M4 | The joint ceiling, a gate scope beside a command | Both lost a process. The gate's scope read `oom 0`, `oom_kill 1`. |
| M5 | CPU weight 20 beside an app at 100, one CPU, 5 s | 17 percent against 83 percent |
| M6 | `MemoryMax=62%`, and 33 percent through `MemoryMaxScale` | 19.28 and 10.26 |

M4 gives the test for whose fault a kill was. A process killed at its own scope's limit reads `oom` 1 or more. One
killed at the pool's ceiling reads `oom` 0 and `oom_kill` 1 or more. It also shows that a kill at the ceiling can
hit a neighbour, which is why each command has a limit of its own.

The journal gains one `Started` line for each scope, and a `Consumed … memory peak` line for each that did notable
work. For 47,000 calls that adds 4 to 8 percent to the 1.16 million user lines of 14 days. The `Consumed` lines are
the missing record of what commands outside gates use.

## The built-in limit

`CLAUDE_CODE_TOOL_MEMORY_LIMIT` is documented as one cap for "all of a session's Bash, PowerShell, and Monitor
commands" (<https://code.claude.com/docs/en/tools-reference>). In probes:

- It made one cgroup with a fixed name, `app.slice/claude-code-bash`. Two sessions at once shared it, and the
  last one to start set the limit for both. The docs call it a cap for each session.
- It set no swap limit. Under a 600 MB limit, a 3 GB program finished by swapping, with `oom_kill 0`. The same
  thing on 2026-12-10 froze the machine.
- Its CPU weight stayed at 100, and gates sat outside it.

It can't be a second layer, because the wrapper moves each command out of its cgroup.

## Why not `systemd-run`

`systemd-run --user --scope` is the plain way to start a command in a slice. Two faults rule it out here. With no
D-Bus it exits 1 without running the command, which looks the same as a command that failed. By default it also
writes the whole command line to the journal as the unit's description, which could hold a secret. The gate wrapper
keeps `systemd-run`, since its commands are fixed strings.

## Published practice

| Source | What it says | Used for |
| --- | --- | --- |
| [Claude Code environment variables](https://code.claude.com/docs/en/env-vars) | `CLAUDE_CODE_SHELL_PREFIX` is a "Command prefix that wraps shell commands Claude Code spawns", and "the wrapper must re-evaluate `$1` with a shell, for example `exec bash -c "$1"`" | The pool |
| [Claude Code tools reference](https://code.claude.com/docs/en/tools-reference) | Claude Code leaves permission hooks out of its own cap, so "the kernel killing a permission-gating hook can't allow the action it was blocking" | Hooks stay outside the pool |
| [Claude Code best practices](https://code.claude.com/docs/en/best-practices) | "For a rule you don't want left to Claude's judgment, use a hook, a deny rule, or a managed setting." | A mechanism, not messages between agents |
| [Claude Code issue 115308](https://github.com/anthropics/claude-code/issues/115308), open | A community request for "Machine-wide coordination for heavy build and test commands across concurrent agents and sessions" | No built-in exists that we found |
| [Bazel](https://bazel.build/reference/be/common-definitions) | A test's size sets "assumed peak local resource usages", so as to "not overwhelm the local machine by running lots of heavy tests at the same time" | Admission by expected peak |
| [shipmill issue 657](https://github.com/shipmill/shipmill/issues/657) | A suite with a 5.5-minute median took 8 beside one other, and hit the 10-minute timeout beside two or more | At most two gates |
| [coding-kit pull request 306](https://github.com/WolfieLeader/coding-kit/pull/306) | Heavy suites take turns on a lock, and each run's workers are capped | One lock, the conventional answer |
| [Issue 984](https://github.com/remigiusz-antczak/deep-code-review/issues/984), which now redirects to `protocol/perun` | "throttle by measured load + re-run in isolation" | The rerun-alone advice |
| [Linux cgroup v2](https://docs.kernel.org/admin-guide/cgroup-v2.html) | `memory.max` is a "hard limit". Over `memory.high`, "the processes of the cgroup are throttled" | No `MemoryHigh` on the pool |

## The wrapper

Probes P3 to P5 and M6 ran this script with probe names in place of the real ones. `1417339207` is 33 percent on
systemd's 32-bit scale.

```bash
#!/usr/bin/bash
# Run one Claude Code shell command inside the shared pool. $1 is the command line.
if [ -z "${CLAUDE_PROJECT_DIR:-}" ] && [ ! -e "$HOME/.local/state/claude-pool-off" ]; then
  u=claude-cmd-$$-$EPOCHSECONDS.scope
  if busctl --user --timeout=2 -q call org.freedesktop.systemd1 /org/freedesktop/systemd1 \
      org.freedesktop.systemd1.Manager StartTransientUnit 'ssa(sv)a(sa(sv))' "$u" fail 6 \
      PIDs au 1 $$ Slice s app-claude.slice Description s "Claude command" \
      CollectMode s inactive-or-failed MemoryMaxScale u 1417339207 MemorySwapMax t 2147483648 0 \
      </dev/null >/dev/null 2>&1; then
    for _ in {1..50}; do
      read -r cg </proc/self/cgroup
      [[ $cg == */"$u" ]] && break
      sleep 0.002
    done
  fi
fi
exec bash -c "$1"
```

The slice file, which `systemd-analyze --user verify` accepted under a probe name:

```ini
[Unit]
Description=Every command Claude Code runs

[Slice]
MemoryMax=62%
MemorySwapMax=4G
CPUWeight=20
```

## Searches

`git grep -il` over the repo on 2026-12-25, leaving out `docs/specs`, `docs/research`, and `docs/audits`.

| Term | Files | Change | Dismissed |
| --- | --- | --- | --- |
| `cairn-run-gate` | 57 | The script, `tests/cairn-run-gate.test.sh`, `claude/.claude/docs/unattended-work-guards.md`, `claude/.claude/docs/oom-defense.md` | Callers whose command line stays the same (the pass skills, `scripts/gate.sh`, `ci-green`, `site-implementer.md`); `task-report`, which ignores new row fields; `claude-kill`, below; plans, history, evals |
| `one full gate`, `one heavy gate`, `heavy lane` | 5 | The script, the guards doc | `cairn-pass/SKILL.md:25`, still true; two old plans |
| `unattended-work-guards` | 28 | The doc itself | Links, prompts, evals |
| `oom-defense` | 6 | The doc itself | Comments that point to it, one old plan |
| `CAIRN_RUN_GATE_ACTIVE` | 3 | The script and its test | `BACKLOG.md` (#68) |
| `CLAUDE_CODE_SHELL_PREFIX` | 0 | None yet | None |
| `systemd-run` | 15 | The script, the two docs | Other scripts that make their own scopes, evals, plans |
| `cgroup`, in scripts and units | 6 | The script | `claude-kill` and `claude-respawn-idle`, below, with their tests and a unit comment |

- `claude-kill` refuses anything under `run-*.scope`, the gates' names. Pooled commands are named `claude-cmd-*`, so
  a session can still stop its own. Its check for a process over 8 in the caller's tab stops matching pooled
  commands and refuses them, which matters less once each command has a limit.
- `claude-respawn-idle` reads the daemon's cgroup from `/proc`, whatever its name.
- `claude-show-merge` holds its Ask-only list in `WORKSTATION_PROCESS`, line 72. The mirrors are
  `tests/test_claude_show_merge.py` near line 56 and `.claude/skills/dotfiles-pass/SKILL.md` line 56.

## Denials

The 30-day log holds 229 rows. One bears on this work: on 2026-12-11 auto mode refused a chained `stow -R … &&
systemctl --user daemon-reload && systemctl --user enable --now …`. The spec's settings step therefore runs each
command as its own call. Nothing refused `busctl`, `systemd-run`, or `flock`, and no probe was refused.

## Minutes

`task-report` for this repo reads a median of 45 planned and 21 actual minutes over 58 tasks, with an actual p90 of
48. Local gates run 6.2 minutes at the median. The timed test's minutes come from the green run times above: a round
is one of each gate alone, about 23 minutes, and a pair, about 17, so three rounds take 120.

## The timed test

Pairing: keep

Two gates run together finished 6 to 8 percent slower than each did alone, well under the 40 percent limit. All
twelve runs passed, and the kernel killed nothing in any of them. The test ran on pavilion on 2026-12-26, from 10:56
to 13:15.

| Gate | Median alone | Median paired | Median slowdown | Slowdown by round |
| --- | --- | --- | --- | --- |
| cairn-cms | 12.5 min | 13.4 min | 8 percent | 11, 7, 6 |
| dubplate | 15.3 min | 16.1 min | 6 percent | 6, 6, 7 |

The median slowdown is the paired median over the alone median. A pair took 16.1 to 16.3 minutes, where the two
gates one after the other took about 28.

Each row is one run, in the order they started. Peaks are the gate scope's `memory.peak`, in GiB.

| Round | Gate | Run | Minutes | Peak | Exit code |
| --- | --- | --- | --- | --- | --- |
| 1 | cairn-cms | alone | 12.0 | 7.5 | 0 |
| 1 | dubplate | alone | 15.3 | 5.4 | 0 |
| 1 | cairn-cms | paired | 13.4 | 8.4 | 0 |
| 1 | dubplate | paired | 16.1 | 5.1 | 0 |
| 2 | cairn-cms | paired | 13.4 | 7.9 | 0 |
| 2 | dubplate | paired | 16.1 | 4.1 | 0 |
| 2 | dubplate | alone | 15.2 | 4.1 | 0 |
| 2 | cairn-cms | alone | 12.5 | 9.5 | 0 |
| 3 | dubplate | alone | 15.3 | 5.2 | 0 |
| 3 | cairn-cms | paired | 13.7 | 7.8 | 0 |
| 3 | dubplate | paired | 16.3 | 4.1 | 0 |
| 3 | cairn-cms | alone | 12.9 | 8.5 | 0 |

The gates were:

- cairn-cms at `26a498d19`, `npm run lane:fast -- --range 50360337d..HEAD` with the range's full hash. This range
  runs every unit test and the whole browser component project.
- dubplate at `e141bf16`, `bash scripts/check.sh --merge`.

Each ran in its own detached worktree through `cairn-run-gate`, with `CAIRN_GATE_PARALLEL=1`, `GOFLAGS=-count=1`,
and `--fresh`. The test held `machine.lock` throughout the counted runs. The Go build and lint caches were filled
before round 1, so that the first run wasn't slowed by a cold start.

### The pair that was stopped

The first try at round 1's pair has no result and isn't in the table. About five minutes in, a `go test` that
another session ran in a dubplate worktree grew to about 8 GiB. The machine's available memory fell to 4.1 GiB, and
Claude Code stopped the test's background script because memory was low. Both gates ended with it, without a run
record. Their scopes had peaked at 6.6 and 0.9 GiB, and the kernel log shows no kill. The pair started again once
that `go test` had gone, and passed.

It isn't counted as a memory kill, because neither the pair nor the kernel caused it. It does show that a third
command can end a pair, and that Claude Code can stop a gate that a background command started.

### What the test doesn't cover

- Other sessions kept working. Only heavy gates waited, so some runs shared the machine with other commands. The
  lowest available memory during a counted run was 6.3 GiB, in round 2 with dubplate alone.
- It timed one commit of each repo. The largest cairn-cms peak here was 9.5 GiB, and the 14-day record holds 12.8.
- It didn't time two cairn-cms gates together, or two dubplate gates.

## Proposed decision records

The first task writes the first record and the last task the second, each before the code that builds on it. The
other choices (the per-command limit, the kill verdict, the numbers) change in one line and don't pass the screen.

### Record 0014

```markdown
# Every command Claude runs shares one capped pool

## Status

Accepted

## Context

Each terminal tab may use 18 GB and a gate 15 GB, so the caps on one 31 GB machine add up to more than it holds. A
command outside a gate had no priority below a game's and no limit shared with other sessions.

## Decision

`CLAUDE_CODE_SHELL_PREFIX` names `claude-pool`, which moves each Bash and Monitor command into its own scope in
`app-claude.slice`. Gates join the same slice. Hooks, MCP servers, and Claude itself stay outside.

- Each tab's own cap, the plainest option, was the state before. The caps don't add up to the machine.
- Claude Code's built-in memory limit sets no swap limit and leaves gates out.
- Starting each session inside the slice needs no wrapper on every command, but puts Claude under the ceiling, where
  a command's memory can get Claude killed.

## Consequences

One small script stands in front of every command, so it falls back to running the command plainly, and the file
`~/.local/state/claude-pool-off` turns it off in open sessions. If the script is missing, every command is blocked.
The wrapper tells a command from a hook by an unset `CLAUDE_PROJECT_DIR`, which Claude Code doesn't document.
```

### Record 0015

Written only if the timed test keeps pairing.

```markdown
# A second gate starts when its own past peaks say it fits

## Status

Accepted

## Context

Gates waited 78 hours in 14 days on a lock that let one run at a time, and most pairs fit in memory.

## Decision

`cairn-run-gate` keeps two slots as kernel locks. The first is always open to a gate. The second opens when both
gates' expected peaks fit. An expected peak is read from that repo and command's own recent runs.

- One at a time, the plainest option, costs the 78 hours.
- A size marked by hand in each repo goes stale and names repos.
- Agents that agree by message leave the rule to judgment and cost a turn for each message.

## Consequences

A gate with fewer than three recorded runs has no pair. A crashed gate frees its slot, because the kernel drops
its lock. A gate can now fail because of its neighbour, so an overlapped failure says so.
```
