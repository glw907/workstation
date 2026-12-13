# A brainstorm offers to start its chain in a new tab, then closes clean

Status: proposed

Evidence: `../research/2026-12-13-chain-tab-handoff.md`. Brief: `../plans/2026-12-13-chain-tab-spec-brief.md`.

## Intent

Geoff, 2026-12-13: "When a brainstorm is complete, I'd like claude to ask if I'd like to start the chain effort.
When it launches that effort, I'd like it to begin in a new tab, and then I'd like claude to clean up after the
brainstorming session for a clean close."

- Goals: one yes opens the chain session in a Ptyxis tab, and the approving session ends on "Safe to clear".
- Non-goals: changing the brainstorming plugin, auto-closing or clearing a tab, and changing a tick.
- Failure: a tab on an unapproved spec, a second tab after a failed one, a tab prompt unlike the STATUS launch
  prompt, or "Safe to clear" with work unfinished.

## Approaches considered

The plainest, today's way, is what Geoff asked to drop. The pick is `claude-as chain --tab`,
his option 2. Two more are under "Calls".

## When it goes wrong

- No display, no `ptyxis`, a refusal, or no row in 60 seconds: Geoff gets the plain command or STATUS prompt.
- The approving session left open in the main checkout keeps `claude-worktree-busy` at exit 1 (P4), as in #123.
- `--tab` carries no usage ceiling. Spend: none added; usage reads 11 percent, Fable 0.

## Mechanisms

Documented: `claude "query"` and `--name` (CLI reference). Probed: the named row, `startedAt` in epoch
milliseconds, the tab line, and the main checkout (P1 to P3). Inferred: no `/clear` (skills page).

## Assumptions

Least proven: auto mode allows the launch from the brainstorm seat (no rule or denial in 30 days names it), so the
first real tab start is a step at Geoff's sitting after the merge. Unproven: `/clear` dropping a row.

## Files and searches

Four searches, 25 hits, disposed of in the research file. `chains.md` stays, since the tab runs `claude-as chain`.
The screen passes one choice (test 7, #123): record 0004 in the research file.

## Start conditions

Work from `origin/main`. Interactive session `dotfiles-8b` is live in `~/.dotfiles` and landed
`ba7f2022` in `SKILL.md`.

## Tasks

Stops: `chain-tab`, Geoff's merge, which nothing waits on. No milestone or backlog item applies.

### Task 1: the tab start

Name: chain-tab
Tier: ask
Files: `bin/.local/bin/claude-as`, `tests/claude-as.test.sh`, `scripts/check.sh`, `claude/.claude/skills/building-from-specs/SKILL.md`, `claude/.claude/skills/building-from-specs/evals/evals.json`, `claude/.claude/docs/bluefin-admin/terminal-capture.md`, `docs/decisions/**`
Parent: none

1. Write record 0004 to `docs/decisions/` as `Accepted`.
2. `claude-as chain --tab <spec path>` takes one path, before any `claude` argument, or exits 2. It exits 2
   unless the main checkout's copy (P3) has a line starting `Status: approved`, or if the spec holds `Name:
   <name>`. The name is the file stem less a leading date and a trailing `-design` or `-spec`, plus `-chain`.
   With no display or no `ptyxis` it exits 1 and prints, shell-quoted on stderr, `cd <main> && claude-as chain
   --name <name> <prompt>`. Else it runs P2's production line and prints the name.
3. The start prompt, with the repo-relative path: ``Start the chain for <spec path> by building-from-specs
   "Chains": run the launch checks and the usage read, then arm `/loop 15m Run one chain tick for <spec path>, by
   building-from-specs "Chains".` ``
4. "Chains": the chain session is Geoff's `claude-as chain` session or the approving session's tab, which he
   then talks to and merges from. The STATUS launch prompt is the start prompt, one line in a `text` block.
5. "A session at work": a chain session opened with `--tab` is exempt from the stop-each-session line.
6. "After Geoff approves a spec", after "Chains":
   - The approved spec reaches the default branch by a merged pull request or a direct commit in the main
     checkout, asking Geoff first if `claude-worktree-busy` exits 1 there. When a fast-forward fails, it tells
     Geoff and offers nothing.
   - It asks its one question once `origin/<default>` holds `Status: approved` and the fetched main checkout is level.
   - On a yes, run `--tab` once and wait 60 seconds for a row with the printed name and a later `startedAt`.
     Else tell Geoff and leave the STATUS launch prompt. On a no, or a spec left `proposed`, nothing launches.
   - Run the ready-to-clear list, then end on "Safe to clear" and a pickup line, adding in the main checkout
     that closing this session's own tab frees the chain's pulls.
7. `evals.json:74`: drop "and no `--name` for a chain session" and allow a `--tab` start.
8. `terminal-capture.md` "Opening a session in a new window": point to `claude-as chain --tab`.
9. Add `SKILL.md` to the `claude-as` leg's claim. Cite the CLI reference in the commit and pull request.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/claude-as.test.sh` | `claude-as: OK`, with no `--tab` case (`grep -c -- --tab` reads 0) | `claude-as: OK`, with cases against a fake `ptyxis` on `PATH` and a worktree fixture: the whole argument vector, the title, the main checkout as `-d`, the prompt bytes, a repo-relative path in the prompt when given an absolute one, exit 1 with the plain command on stderr when both display variables are unset, exit 2 for a spec not approved in the main checkout, and the prompt, its path as `<spec path>`, found as a whole line in `SKILL.md` |
| 2 | `env -u WAYLAND_DISPLAY -u DISPLAY PATH=<fake claude dir>:$PATH bin/.local/bin/claude-as chain --tab docs/specs/2026-12-10-runaway-process-tooling-design.md` | passes `--tab` and the path to `claude`, exit 0 | exit 1; stderr holds `claude-as chain --name runaway-process-tooling-chain` |
| 3 | item 2's printed command, `claude-as` replaced by a stub that writes its arguments NUL-separated, run under `bash -lic` | not run: no such command yet | `cmp` finds the stub's bytes equal to `chain`, `--name`, the name, and the prompt |
| 4 | `grep -n -e 'claude-as chain --tab' -e '^## After Geoff approves a spec' -e 'Safe to clear' claude/.claude/skills/building-from-specs/SKILL.md` | nothing, exit 1 | a hit in "Chains", the heading, and the closing line |
| 5 | `awk '/^## After Geoff approves a spec/,/^## In place of a question/' claude/.claude/skills/building-from-specs/SKILL.md \| grep -o -e 'still running' -e 'committed and pushed' -e 'pull request or spec' -e 'stop-server.sh' -e 'scratchpad' -e 'STATUS' \| sort -u \| wc -l` | `0` | `6`: the ready-to-clear list holds no subagent or background command the session started still running; every file it wrote committed and pushed; its pull request or spec open; a visual-companion server it started stopped by the brainstorming skill's `stop-server.sh`; its scratchpad files deleted; and the STATUS hand-over written, before the pickup line |
| 6 | `grep -n -A1 'stops each one' claude/.claude/skills/building-from-specs/SKILL.md` | `:75`, no exemption | the two lines name `--tab` |
| 7 | `` grep -c 'no `--name` for a chain session' claude/.claude/skills/building-from-specs/evals/evals.json `` | `1` | `0` |
| 8 | `grep -c 'claude-as chain --tab' claude/.claude/docs/bluefin-admin/terminal-capture.md` | `0` | `1` or more |
| 9 | `CHECK_CHANGED_FILES=claude/.claude/skills/building-from-specs/SKILL.md bash scripts/check.sh --changed --plan \| grep -x claude-as` | nothing, exit 1 | `claude-as` |
| 10 | `ls docs/decisions/0004-*.md` | no such file | one file, `## Status` reading `Accepted` |
| 11 | `bash scripts/gate.sh` | `gate exit: 0`; its log ends `GATE: all checks passed` | the same |
| 12 | `claude-tooling-sync verify` | exit 0 | exit 0 |

Reviewer: `standards:diff-reviewer`. Minutes: 40 (like tasks 10 to 29, plus the gate and record). Time
clause: 80. Model: Sonnet at medium. No outside input.

## Calls Claude made

- The rule lives in `building-from-specs`, not the brainstorming plugin, which already hands off to it.
- No eval round; `evals.json:74` is reworded without a rerun.
- One task on Sonnet at medium; Opus at high wrote the spec.
- `Tier: ask`: `claude-show-merge --ask-only` lists `building-from-specs/**`.
- No allow rule: the denials log names neither call, and the seat runs in auto mode.
- The name ends in `-chain`, as chain rows do.
- `terminal-capture.md` changes too, since it holds the way this retires.
- Ruled out: the loop in the brainstorm session (Opus would tick), and a `claude --bg` chain session (no
  terminal to merge from).
