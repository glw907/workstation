# Every command Claude runs shares one capped pool, and a second gate starts when it fits

Status: done 2026-12-26, approved 2026-12-25 (Geoff: "approved", asked about the spec and its 19 GB limit)
Initiative: dev-speed

Probes, measurements, sources, and the full wrapper: `../research/2026-12-25-shared-workstation.md`.

## Intent

Geoff, 2026-12-25: "I'm often running muliple development chains in paralell. Be default, I'd like to have the
active agents work together towords effecient use of workstation resources." On scope: "This isn't just about cairn
or dubplate. This should include any claude work." On how much stays free, he picked "Adjust to what's happening".

- Goals: every command any Claude session runs shares one limit and yields the CPU to games and apps. Two gates run
  at once when memory allows.
- Non-goals: the four-session launch limit, faster browser tests, Claude's own processes, and a rule that names a repo.
- Failure: a wrapper fault stops Claude's commands, the desktop runs out of memory, or a gate fails because of its
  neighbour and nobody can tell.

## Approaches considered

The plainest option keeps today's caps and one gate at a time. It cost 78 hours of waiting in 14 days, and its caps
(18 GB a terminal tab, 15 GB a gate) add up to more than the machine has. Claude Code's built-in memory limit sets
no swap limit and leaves gates out. Agents that agree by message leave a rule to judgment. Starting each session
inside the pool would put Claude under the ceiling, where a command can get it killed.

The pick is Claude Code's shell prefix plus two slots in `cairn-run-gate`. "Any claude work" needs the first, and
Geoff chose the second.

## Mechanisms

**The pool** (documented parts, assembled). `CLAUDE_CODE_SHELL_PREFIX` names `claude-pool`, a short Bash script. It
moves its own process into a new scope in `app-claude.slice`, then runs the command with `exec bash -c "$1"`. If the
move fails, the command runs plainly.

- The slice holds 62 percent of RAM (19.3 GB on pavilion), 4 GB of swap, and CPU weight 20 against an app's 100. It
  has no `MemoryHigh`, which would slow every command in it.
- Each command may hold 33 percent of RAM (10.3 GB) and 2 GB of swap, so a runaway usually dies alone.
- Hooks and MCP servers stay outside, as permission hooks do in Claude Code's own limit. The wrapper knows them by
  `CLAUDE_PROJECT_DIR`, which Bash commands lack (probed, not documented).
- Commands never wait. Dev servers and the test browser stay in the pool, under the limit of the command that
  started them, until they exit.

**Gates in the pool** (assembled). `cairn-run-gate` adds `--slice=app-claude.slice` and keeps its own caps. Before
its scope ends, it reads `memory.peak` and `memory.events` and records them. When a gate fails and the kernel killed
something in it, the counters say why:

- `oom` 0 with `oom_kill` above 0 means the pool's ceiling did it. The run takes the existing no-result branch.
- `oom` above 0 means the gate reached its own cap. That stays a failure, and the output names the cap.

**The second slot** (assembled). State rests on kernel locks, which a crash releases.

- The head waiter holds a queue lock and checks every 5 seconds. Then it holds one of two slot locks, and
  `machine.lock` shared, which keeps out copies of the old script.
- A gate always starts when no other holds a slot.
- An expected peak is the second-highest of the last 10 passing runs of that repo and command, with commit hashes
  left out. Fewer than three runs means no expected peak.
- A second gate starts only when both have an expected peak, the slice has a ceiling, and the growth still expected
  of both leaves 2 GB of the machine's available memory and stays under the pool's ceiling.
- `RUN_GATE_ALONE=1` takes the queue lock, then `machine.lock` exclusively.
- A failure that overlapped says so. When its log shows a timeout or a lost browser, it also prints that command.
- `RUN_GATE_IF_BUSY=defer` still exits 76 while any heavy gate runs. The light lane keeps its own lock.

It all runs on the workstation, whose memory it manages.

## When it goes wrong

| Event | Result |
| --- | --- |
| The pool misbehaves | `touch ~/.local/state/claude-pool-off` turns it off at the next command, in open sessions too |
| The wrapper file is missing or broken | Every Bash call is blocked. Geoff runs `git -C ~/.dotfiles checkout -- bin/.local/bin/claude-pool` |
| The setting is removed | New sessions run plainly. Open ones keep the prefix (probed), so use the file above |
| The laptop syncs after the merge | `workstation-sync` turns the setting on there within a day, untested. If its `stow` step failed, the wrapper is missing and Bash is blocked. Geoff runs `stow -d ~/.dotfiles -t ~ bin` |
| D-Bus gives no answer | The command runs plainly after at most 2 seconds |
| Claude Code starts setting `CLAUDE_PROJECT_DIR` for commands | The pool stops filling. `cairn-run-gate` prints a NOTE when its caller is outside |
| The pool reaches its ceiling | The kernel kills its largest process, which can be a neighbour's. A gate reports no result |
| A pooled command starts Claude's background daemon | The daemon shares that command's limit. Not tested |
| The slice isn't loaded | Gates run one at a time under their own caps |

Spend: `/usage` reads 79 percent (all models) and 20 percent (Fable), resetting Dec 25 at 11 pm. The tasks cost about 3
percent of a week, at the rate the 2026-12-10 spec used.

## Assumptions

| Assumption | Tasks | Source |
| --- | --- | --- |
| The prefix wraps every Bash and Monitor command, and a gate it starts joins the slice | `claude-pool`, `gate-in-pool` | Probes P1, P3, P11 |
| `oom` and `oom_kill` tell whose limit killed a process | `gate-in-pool`, `second-gate` | Probe M4, one run |
| Two gates slow each other by at most 40 percent | `pair-test`, `second-gate` | None, so the least proven. `pair-test` settles it before `second-gate` builds on it |
| 33 percent of RAM is enough for any command outside a gate | `claude-pool` | None. The journal's `memory peak` lines record it from the first day |

## Files, refusals, live sessions

The research file lists each search, its hits, and what was dismissed. `claude-kill` stays as it is, since pooled
scopes don't carry the gate scopes' names. The denials log's one relevant refusal was a chained `stow` and
`systemctl` line, so settings steps run one command to a call. `claude-worktree-busy` named no session in this repo.

## Tasks

### Task 1: the pool

Name: claude-pool
Tier: ask
Files: `bin/.local/bin/claude-pool`, `systemd/.config/systemd/user/app-claude.slice`, `tests/claude-pool.test.sh`, `scripts/check.sh`, `bin/.local/bin/claude-show-merge`, `tests/test_claude_show_merge.py`, `.claude/skills/dotfiles-pass/SKILL.md`, `claude/.claude/docs/oom-defense.md`, `docs/decisions/0014-*.md`, `BACKLOG.md`
Parent: none

Write record 0014, then the wrapper and slice as the research file gives them. Make both files Ask-only in the three
lists, and add #194's script to `dotfiles-pass`. Document the pool and its off switch in `oom-defense.md`.

Settings step, run after the merge by the session Geoff talks to, on pavilion first, one command to a call:

1. `stow -R bin systemd`, then `systemctl --user daemon-reload`.
2. `claude-pool 'cat /proc/self/cgroup'`, which must name `app-claude.slice`. If it doesn't, stop here.
3. Add `"CLAUDE_CODE_SHELL_PREFIX": "/var/home/glw907/.local/bin/claude-pool"` to `env` in the repo's
   `settings.json`, then `claude-tooling-sync apply` and `verify`. It reaches every open session at once. The laptop
   gets it at its next daily sync.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/claude-pool.test.sh` | no such file, exit 127 | pass; covers the exit code, standard input, a grandchild in the scope, no D-Bus, the off file, a set `CLAUDE_PROJECT_DIR`, and a command over a lowered limit dying while a neighbour lives |
| 2 | `cat systemd/.config/systemd/user/app-claude.slice && systemd-analyze --user verify` on the same path | no such file, exit 1 | the file, then nothing more, exit 0 |
| 3 | `grep -c claude-pool` on `claude-show-merge`, its test, `dotfiles-pass`, and `check.sh` | 0 in each | 1 or more in each |
| 4 | One `claude -p` with the worktree's wrapper in its environment, running `cat /proc/self/cgroup` in Bash, in the background, and in Monitor | a terminal tab's scope | a `claude-cmd-*` scope each time |
| 5 | `grep -A2 '^## Status' docs/decisions/0014-*.md` | no such file | `Accepted` |
| 6 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |
| 7 | Settings step: a Bash call in an open session runs `cat /proc/self/cgroup` | a terminal tab's scope | a `claude-cmd-*` scope |

Reviewer: `standards:diff-reviewer`. Minutes: 45. Model: Opus at medium. No outside input.

### Task 2: gates join the pool

Name: gate-in-pool
Tier: ask
Files: `bin/.local/bin/cairn-run-gate`, `tests/cairn-run-gate.test.sh`
Parent: claude-pool

Add the slice, the peak and kill counts in each record, the kill verdict, and the NOTE. Gates still run one at a
time. Start only when `systemctl --user show app-claude.slice -p MemoryMax` reads a number.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/cairn-run-gate.test.sh` | pass, without the new cases | pass; new cases for a pool kill (no result, no receipt), a kill at the gate's own cap (failure naming it), a passing gate with a kill, and a missing slice |
| 2 | `CAIRN_GATE_LANE=light bin/.local/bin/cairn-run-gate 'cat /proc/self/cgroup'` | not run | a `run-*.scope` in `app-claude.slice` |
| 3 | `tail -1 ~/.local/state/cairn-run-gate/runs.jsonl` after item 2 | no peak field | the run's peak in bytes and its kill counts |
| 4 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 45. Model: Opus at medium. No outside input.

### Task 3: the timed test

Name: pair-test
Tier: show
Files: `docs/research/2026-12-25-shared-workstation.md`
Parent: gate-in-pool

Time the two gates with the most run hours: cairn-cms `npm run lane:fast -- --range <sha>..HEAD`, on a range that
runs its browser tests, and dubplate `bash scripts/check.sh --merge`. Use detached worktrees that stay unchanged,
removed at the end. Hold `machine.lock` with `flock` so other chains queue, and start the gates with
`CAIRN_GATE_PARALLEL=1`, `GOFLAGS=-count=1`, and `--fresh`. Run three rounds of each gate alone and then both
together, in a different order each round.

Stop and write `Pairing: drop` on a failure that happens only when paired, a memory kill, or a median slowdown over
40 percent for either gate against its own runs alone. Otherwise write `Pairing: keep`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -c '^Pairing: \(keep\|drop\)$'` on the research file | 0 | 1 |
| 2 | The research file's table of runs | none | each run's minutes, peak, exit code, and round, and each gate's median slowdown |
| 3 | `git worktree list` in both repos | no test worktree | no test worktree |

Reviewer: `standards:diff-reviewer`. Minutes: 140, of which 120 are the gates. Model: Opus at medium. No outside input.

### Task 4: the second slot

Name: second-gate
Tier: ask
Files: `bin/.local/bin/cairn-run-gate`, `tests/cairn-run-gate.test.sh`, `claude/.claude/docs/unattended-work-guards.md`, `docs/decisions/0015-*.md`, `BACKLOG.md`
Parent: pair-test

On `Pairing: keep`, write record 0015 and build "The second slot". Correct the script's header. In the guards doc,
replace "One full gate per machine at a time" and drop the two rules about messaging other sessions, which this
retires. On `Pairing: drop`, change only the guards doc, to say that the test failed, and mark items 1 to 3 unmet.
Either way fix #196 and run the `dotfiles-pass` close checks.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/cairn-run-gate.test.sh` | pass, without the new cases | pass; new cases for a pair that fits, one that doesn't, no history, a third gate, queue order, a killed holder, an old copy in both directions, `RUN_GATE_ALONE`, defer, and the overlap message |
| 2 | Two worktree copies started together on `sleep 60` strings with seeded records, in a scratch `TMPDIR` and state folder | the second waits | both run, and both records say they overlapped |
| 3 | `grep -c 'One full gate per machine'` on the guards doc | 1 | 0 |
| 4 | `grep -c 'up to 4,000' claude/.claude/docs/unattended-work-guards.md` | 1 | 0 |
| 5 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 60. Model: Opus at medium. No outside input.

Each time clause is twice the task's minutes.

## Backlog sweep

Milestone `dev-speed` stays open. Fold #194 (task 1) and #196 (task 4). Keep #10 and #119 (which leg and which check
failed), #68 (a forged marker), and #8 (CI here), since none is needed for this.

## Decision records

- 0014: every command Claude runs shares one capped pool, through the shell prefix.
- 0015: a second gate starts when its own past peaks say it fits.

## Calls to check

Geoff approved these with the spec on 2026-12-25.

1. Everything Claude runs shares one limit and gets the CPU after your games and apps. Before, this covered gates only.
2. Only gates wait. Every other command starts at once, and what it holds can delay a second gate. One gate still
   starts during a game.
3. A gate's size comes from its own past runs, so no repo is marked by hand. A new gate runs alone at first.
4. The shared limit is about 19 GB plus 4 GB of swap on pavilion. **Two gates together can use more than the 15 GB
   you were told.** The 19 covers all Claude commands, where today a gate may take 15 and each terminal tab another 18.
5. A runaway command outside a gate is now covered. It is stopped at about 10 GB.
6. A gate that reaches its own 15 GB cap counts as a failure, not "no result", because it would fail alone too.
7. The timed test comes before pairing but after the pool, because the pool changes the timing. It makes other
   chains' heavy gates wait about two hours.
8. The timed test is planned past the 90-minute limit for one task, because splitting it would compare different runs.
