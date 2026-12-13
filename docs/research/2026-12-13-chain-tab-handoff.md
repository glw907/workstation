# Research: the chain tab handoff

Evidence for `../specs/2026-12-13-chain-tab-handoff-design.md`. Every probe ran on pavilion on 2026-12-13, from
the spec writer's session in worktree `chain-tab-spec`, in auto mode.

## Probes

### P1: an interactive session's `--name` reaches `claude-sessions`

```bash
t0=$(date +%s%3N)
script -qfc "timeout 45 env -u ANTHROPIC_API_KEY claude --model haiku --name chain-name-probe" /dev/null &
claude-sessions   # polled every 4 seconds
```

Output: `t0 1797194437898`, then on the first poll
`chain-name-probe interactive 1797194438351 /var/home/glw907/.dotfiles/.claude/worktrees/chain-tab-spec`.
The row carries the given name, `kind` `interactive`, and a `startedAt` in epoch milliseconds after `t0`. The
session exited on its timeout, and `claude-sessions` then listed no `chain-name-probe` row, so an interactive
row lasts only while its session runs.

### P2: the tab line delivers the prompt byte for byte

A stub at `/tmp/claude-1000/s/702788805478/scratchpad/stub/claude-as-stub` wrote its arguments NUL-separated,
its working directory, and `command -v claude-as`.

```bash
spec=docs/specs/2026-12-13-chain-tab-handoff-design.md
prompt='Start the chain for '"$spec"' by building-from-specs "Chains": run the launch checks and the usage read, then arm `/loop 15m Run one chain tick for '"$spec"', by building-from-specs "Chains".`'
name=chain-tab-handoff
printf '%s\0' chain --name "$name" "$prompt" >want.bin
ptyxis --tab -T "$name" -d /var/home/glw907/.dotfiles -- \
  bash -lic 'exec /tmp/claude-1000/s/702788805478/scratchpad/stub/claude-as-stub chain --name "$1" "$2"' _ "$name" "$prompt"
```

Output: `ptyxis exit 0`; `cmp want.bin argv.bin` printed nothing and the `&&` echoed `BYTES-MATCH`; the working
directory was `/var/home/glw907/.dotfiles`; `command -v claude-as` in the tab printed
`/var/home/glw907/.local/bin/claude-as`. Auto mode allowed the call from this subagent. The probe used the bare
slug as the name; the spec takes `<stem>-chain` instead (see "Calls").

The production line the task builds, with `$main` the main checkout, `$name` the session name, and `$prompt` the
start prompt:

```bash
ptyxis --tab -T "$name" -d "$main" -- bash -lic 'exec claude-as chain --name "$1" "$2"' _ "$name" "$prompt"
```

### P3: the main checkout from a worktree

```text
$ git rev-parse --show-toplevel                         # in the worktree's docs/plans
/var/home/glw907/.dotfiles/.claude/worktrees/chain-tab-spec
$ git rev-parse --path-format=absolute --git-common-dir
/var/home/glw907/.dotfiles/.git
$ git -C /var/home/glw907/.dotfiles rev-parse --path-format=absolute --git-common-dir
/var/home/glw907/.dotfiles/.git
```

The parent of the common git dir is the main checkout from either place.

### P4: the busy check on the main checkout

`claude-worktree-busy /var/home/glw907/.dotfiles` printed `busy: claude session None has its cwd in the path`
and exited 1. Its docstring says an interactive row, which has no state, "still counts", and the row of the
session running the check is skipped. Two interactive sessions sat there: `dotfiles-8b` and the brainstorm
session `Brainstorming skill chain handoff`.

### P5: today's `claude-as` with `--tab`

With a fake `claude` that prints its arguments first on `PATH`:

```text
$ claude-as chain --tab docs/specs/2026-12-10-runaway-process-tooling-design.md | paste -sd'|'
--model|sonnet|--effort|medium|--permission-mode|auto|--tab|docs/specs/2026-12-10-runaway-process-tooling-design.md
exit 0
```

`--tab` passes through to `claude` today.

### P6: usage

`claude -p "/usage" --model haiku < /dev/null`: `Current week (all models): 11% used · day 2 of 7` and
`Current week (Fable): 0% used`.

## Sources

- CLI reference, <https://code.claude.com/docs/en/cli-reference>: "`claude \"query\"` | Start interactive session
  with initial prompt", and "`--name`, `-n` | Set a display name for the session, shown in `/resume` and the
  terminal title." `claude --help` (2.1.346) prints `-n, --name <name>  Set a display name for this session`.
- Skills, <https://code.claude.com/docs/en/skills>: "A few built-in commands are also available through the
  Skill tool, including `/init` and `/security-review`. Other built-in commands such as `/compact` aren't." The
  page names `/compact`, never `/clear`, and the fetch read its first 100,000 of 111,582 characters. This
  session's skill listing holds no `clear` entry. The "can't run `/clear`" line is inferred from both, and from
  Geoff's brief.
- Ptyxis 50.1 `ptyxis --help`: `--tab  New terminal tab in active window`, `-T, --title  Set title for new tab`,
  `-d, --working-directory=DIR  Use DIR for --tab ...`.
- `claude/.claude/docs/bluefin-admin/terminal-capture.md:23-29` (2026-12-07): a bare Ptyxis command misses
  `.bashrc`'s `PATH`, and a launcher with an interactive shell works. This is the second way the spec retires.
- Precedent for landing an approval directly: `8df90e0a` "Approve the runaway-process tooling spec" sits on
  `origin/main`'s first-parent line, with no pull request.

## Denials and permissions

`~/.local/state/claude-denials.jsonl` holds 216 rows. A search for `ptyxis|claude-as|claude --name|--tab|bash
-lic` found one row, a `bash -lic "... claude -p ..."` probe refused on 2026-12-06 as `[Destructive or Unwanted
Actions]`, which isn't this call. Session launches refused since 2026-11-13: a `claude --bg --name
probe-pr-worktree` call on 2026-11-23 (`[Unsanctioned Communication]`) and a `claude --bg --name
conductor-foundation` call on 2026-11-17 (`Classifier unavailable`).

`claude/.claude/settings.json` sets `permissions.defaultMode` to `auto`, and `claude-as brainstorm` passes no
mode, so the brainstorm seat runs in auto mode: the classifier allows or refuses, and no prompt appears. No
allow rule names `ptyxis` or `claude-as`, and no `autoMode.allow` entry covers opening a terminal.

## Searches

Live files exclude `docs/specs`, `docs/plans`, `docs/research`, `docs/HISTORY.md`, `BACKLOG-ARCHIVE.md`, and
`**/evals/results/**`.

| Search | Hits | Disposition |
| --- | --- | --- |
| `git grep -nw claude-as` | 19 in 8 files | `claude-as` (3) and its test (5) change; `SKILL.md` (2) changes at `:95`; `:269` is the brainstorm seat, unchanged; `evals.json:74` changes; `terminal-capture.md` (3) changes; `chains.md:67` stays (the tab runs `claude-as chain`); `claude-tooling.md` (2) names the brainstorm seat only; `scripts/check.sh` (2) changes: its `claude-as` leg claims the script and the test, and `CHECK_CHANGED_FILES=claude/.claude/skills/building-from-specs/SKILL.md bash scripts/check.sh --changed --plan \| grep -x claude-as` printed nothing, exit 1, so a `SKILL.md` edit wouldn't run the new prompt check |
| `git grep -n 'separately launched'` | 2 | `SKILL.md:98` changes; `evals.json:74` changes |
| `git grep -n 'stops each one'` | 1 | `SKILL.md:75` changes |
| `git grep -n 'ptyxis --'` | 3 | `terminal-capture.md:25,28` change; `bluefin/gnome-settings.txt:36` is a keybinding |

## Line length in fenced blocks

The start prompt sits on one line of about 200 characters in a `text` block in `SKILL.md` "Chains". No gate leg
limits line length: `scripts/check.sh` runs no Markdown linter, the repo has no `.markdownlint*`,
`.editorconfig`, or `.prettierrc`, and a search of `scripts/` and the gate's helpers for a length check found
only `claude-tooling-sync`'s 78-column wrap of a skill's frontmatter `description`, which doesn't touch the body.
`SKILL.md` already holds lines over 120 characters (`awk 'length>120'`), and the skills hold 75 such lines in
all.

## Like tasks

`task-report --repo workstation --since 2026-11-13`, and each pull request's `task-score`, for tasks that changed a
bash or Python helper, its test, and skill wording:

| PR | Task | Planned | Actual |
| --- | --- | --- | --- |
| 329 | deny guard | 40 | 29 |
| 328 | kill helper | 45 | 24 |
| 319 | busy check by worktree | 38 | 11 |
| 308 | Show merge reads sessions | 35 | 10 |
| 305 | session rows | 50 | 13 |
| 288 | Ask-only lists | 30 | 11 |
| 287 | busy check | 30 | 11 |

Median actual 11, highest 29. Local gate median 6.4 minutes, p90 19.1. The repo has no pull request CI, so no CI
wait. The estimate is 40: 35 for the like tasks and the gate, plus 5 for record 0004.

## Backlog sweep

The spec closes no milestone. `grep -n 'Placement: on touch' BACKLOG.md`, filtered for
`building-from-specs/(SKILL|references/chains|references/launching)|claude-as|tests/claude-as|bin/\.local/bin`
and again for `evals\.json|terminal-capture|bluefin-admin|claude/\.claude/docs`, matched no item on the task's
files; the hits named other scripts, `secrets.md`, and `claude-tooling.md`. `check-backlog --due` printed
nothing.

## The screen

Candidates, by Zimmermann's seven tests (`planning-a-system.md`). One passes.

- Passes, test 7: a session other than Geoff's own may start the chain session. #123 added the rule this relaxes,
  after a separately launched chain session and Geoff's session blocked each other in one checkout, and the tab
  puts a second interactive session in the main checkout (P4). Proposed record below.
- The tab is Ptyxis: not the first of its kind (`terminal-capture.md`, 2026-12-07), Ptyxis ships with the
  image, and removing the flag undoes it.
- The session name `<stem>-chain`: existing chain rows already use the form (`themes-chain`, `errors-chain`), and
  the script refuses a spec whose task takes the name.
- The approval lands directly on the default branch: the repo's practice (`8df90e0a`).
- The start prompt lives as one line in `SKILL.md`, held by a test: a wording shape inside one skill.

### Proposed record 0004

```markdown
# A chain session may open in a tab that the approving session starts

## Status

Accepted

## Context

Backlog #123 (2026-11-23): a chain launched as a background session and Geoff's own session blocked each other
in dubplate's checkout, so `SKILL.md` "Chains" said the STATUS launch prompt names his session, never a
separately launched one. On 2026-12-13 Geoff asked that a finished brainstorm offer to start its chain in a new
tab. The spec `docs/specs/2026-12-13-chain-tab-handoff-design.md` builds it in task `chain-tab`.

## Decision

Options: (1) Geoff opens the terminal and runs `claude-as chain` himself, the plainest; (2) the approving session
runs `claude-as chain --tab`, which opens an interactive Ptyxis tab that Geoff then talks to and merges from;
(3) a background chain session. We pick 2. It keeps the #123 property that the chain runs in a session with
Geoff's terminal, and drops his hand steps. Option 3 stays barred.

## Consequences

Two interactive sessions can sit in the main checkout until the approving one closes, and `claude-worktree-busy`
exits 1 while both do, so the approving session's last line says that closing it frees the chain's pulls.
Undoing it removes the flag and one `SKILL.md` section. The first real tab start, at Geoff's sitting after the
merge, shows whether auto mode allows it.
```

## Live sessions

`claude-sessions --all` on 2026-12-13: `dotfiles-8b` (interactive, alive, cwd `~/.dotfiles`) and the brainstorm
session (interactive, alive, cwd `~/.dotfiles`). `themes-chain`, `themes-chain-2`, and `intake-web-chain-overnight`
work in other repos. `origin/main` is `ba7f2022`.
