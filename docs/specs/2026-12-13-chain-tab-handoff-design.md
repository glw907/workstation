# A brainstorm offers to start its chain in a new tab, then closes clean

Status: approved by Geoff, 2026-12-13 ("approved")

Evidence: `../research/2026-12-13-chain-tab-handoff.md`. Brief: `../plans/2026-12-13-chain-tab-spec-brief.md`.

## Intent

Geoff, 2026-12-13: "When a brainstorm is complete, I'd like claude to ask if I'd like to start the chain effort.
When it launches that effort, I'd like it to begin in a new tab, and then I'd like claude to clean up after the
brainstorming session for a clean close."

- Goals: one yes opens the chain session in a Ptyxis tab, and the approving session ends on "Safe to clear".
- Non-goals: changing the brainstorming plugin, auto-closing or clearing a tab, and changing a tick.
- Failure: a tab on an unapproved spec, a second chain after a slow or failed tab, a tab prompt unlike the
  STATUS launch prompt, or "Safe to clear" with work unpushed or running.

## Approaches considered

The plainest, today's way, is what Geoff asked to drop. The pick is `claude-as chain --tab`, his option 2.

## When it goes wrong

- No display or no `ptyxis` gives exit 1 and a plain command; a refusal or no row sends Geoff to the titled tab
  first.
- The approving session left open in the main checkout keeps `claude-worktree-busy` at exit 1 (P4), as in #123.
- `--tab` carries no usage ceiling. Spend: none added; usage 11 percent, Fable 0.

## Mechanisms

Documented: `claude "query"` and `--name` (CLI reference). Probed: the named row, `startedAt` in milliseconds,
the tab line, and the main checkout (P1 to P3). Inferred: no `/clear` (skills page).

## Assumptions

Least proven: auto mode allows the launch from the brainstorm seat (no rule or denial in 30 days names it), so the
first real tab start is a step at Geoff's sitting after the merge. Unproven: `/clear` dropping a row.

## Files and searches

Four searches, 25 hits, disposed of in the research file; `chains.md` stays. The screen passes one choice (test
7, #123): record 0004.

## Start conditions

Work from `origin/main`. Interactive session `dotfiles-8b` is live in `~/.dotfiles` and landed `ba7f2022` in
`SKILL.md`.

## Tasks

Stops: `chain-tab`, Geoff's merge, which nothing waits on. The work runs ahead of milestone
`claude-config-alignment` by Geoff's request in the 2026-12-13 brainstorm, and approving the spec approves that
order. No backlog item names its files.

### Task 1: the tab start

Name: chain-tab
Tier: ask
Files: `bin/.local/bin/claude-as`, `tests/claude-as.test.sh`, `scripts/check.sh`, `claude/.claude/skills/building-from-specs/SKILL.md`, `claude/.claude/skills/building-from-specs/evals/evals.json`, `claude/.claude/docs/bluefin-admin/terminal-capture.md`, `docs/decisions/**`
Parent: none

1. Write record 0004 to `docs/decisions/` as `Accepted`.
2. Give `claude-as` done items 1 to 3's contract.
3. Write done items 4 to 6's text into `SKILL.md`.
4. Add `SKILL.md` "After Geoff approves a spec" after "Chains", in this order:
   1. Write `Status: approved`. The spec reaches the default branch by a merged pull request or a direct commit
      in the main checkout. On either route, before pulling there, ask Geoff when `claude-worktree-busy` names
      another session. A failed fast-forward ends the section with no offer.
   2. Write the STATUS hand-over, its launch prompt the start prompt, then commit and push all it wrote. The
      main checkout is level with `origin/<default>`.
   3. Only then ask `Start the chain in a new tab?`, never for a spec left `proposed`.
   4. On a yes, run `claude-as chain --tab <spec path>` once, and wait 60 seconds for a row with the printed name
      and a later `startedAt`. With no row, tell Geoff to look for a tab titled with that name before he uses
      the STATUS launch prompt. On exit 1, give him the printed command.
   5. On a yes or a no, run the ready-to-clear list: stop each subagent and background command it started and
      any visual-companion server (`stop-server.sh` in the brainstorming skill's `scripts/`), delete its
      scratchpad files, and end with done item 7's closing line.
5. Write done items 8 and 9's text.
6. Add `SKILL.md` to the `claude-as` leg's claim in `scripts/check.sh`. Cite the CLI reference in the commit and
   pull request.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/claude-as.test.sh` | `claude-as: OK`, with no `--tab` case (`grep -c -- --tab` reads 0) | `claude-as: OK`, with cases against a fake `ptyxis` on `PATH` and a fixture repo with a worktree. Grammar: `--tab` counts only as the argument right after `chain`, followed by exactly one path; a missing path or any extra argument exits 2, and `--tab` later in the arguments still passes to `claude`. A relative path resolves from the current directory. Exit 2 also for a path outside a git repo, a path missing from the main checkout, a spec whose worktree copy reads `Status: approved` while the main copy reads `Status: proposed`, and a spec where any task's `Name:` equals the derived chain name. The name is the file name less `.md`, a leading `YYYY-MM-DD-`, and a trailing `-design` or `-spec`, plus `-chain`. Exit 1 when `WAYLAND_DISPLAY` and `DISPLAY` are both unset, and when a display is set but `ptyxis` is off `PATH`, each with item 2's stderr line. On success, exit 0 with the name alone on stdout, and the fake `ptyxis` records, compared with a literal in the test, `--tab -T <name> -d <main checkout> -- bash -lic 'exec claude-as chain --name "$1" "$2"' _ <name> <prompt>`, where the prompt carries the repo-relative path even when given an absolute one. The test also finds item 5's line, with `<spec path>` substituted, matching the script's prompt. |
| 2 | from the task's worktree: `env -u WAYLAND_DISPLAY -u DISPLAY PATH=<fake claude dir>:$PATH bin/.local/bin/claude-as chain --tab docs/specs/2026-12-10-runaway-process-tooling-design.md` | passes `--tab` and the path to `claude`, exit 0 | exit 1, empty stdout, and stderr is one line from `printf 'cd %q && claude-as chain --name %q %q\n' "$main" "$name" "$prompt"`: `cd /var/home/glw907/.dotfiles && claude-as chain --name runaway-process-tooling-chain` and the quoted prompt, so the `cd` target is the main checkout, not the worktree |
| 3 | item 2's stderr line with `claude-as` replaced by a recording stub's absolute path (`sed`), run under `bash -lic`; the stub writes its arguments NUL-separated and its working directory | not run: no such line yet | `cmp` finds the arguments equal to literals `chain`, `--name`, `runaway-process-tooling-chain`, and item 5's `SKILL.md` line with the path filled in, built from `SKILL.md`, never from the script's output; the working directory reads `/var/home/glw907/.dotfiles` |
| 4 | `awk '/^## Chains/,/^## After Geoff approves a spec/' claude/.claude/skills/building-from-specs/SKILL.md \| tr '\n' ' '`, grepped with `-c -F` for each sentence in After; then `grep -c 'never a separately launched one' claude/.claude/skills/building-from-specs/SKILL.md` | the section holds none of the sentences; the old clause count reads `1` | each sentence found; the old clause count reads `0`. The sentences from "Geoff starts a chain" through "lists no task order." become: "Geoff starts a chain in the session he talks to, from the repo's main checkout, on Sonnet at medium in auto mode and without the launch line's `--settings` (this session is the one that merges). He starts it with `claude-as chain`, or the session that approved the spec opens it in a new tab with `claude-as chain --tab <spec path>` ("After Geoff approves a spec"), and that tab is then the session he talks to and merges from. A chain never runs in a background session. Its start prompt, which is also the STATUS launch prompt, is the line below with the spec's path in place of `<spec path>`, and it lists no task order:", followed by item 5's `text` block |
| 5 | ``awk '/^## Chains/,/^## After Geoff approves a spec/' claude/.claude/skills/building-from-specs/SKILL.md \| grep -c -x -F 'Start the chain for <spec path> by building-from-specs "Chains": run the launch checks and the usage read, then arm `/loop 15m Run one chain tick for <spec path>, by building-from-specs "Chains".`'`` | `0` | `1`, the line alone in a fenced `text` block, `<spec path>` literal |
| 6 | ``awk '/^## A session at work/,/^## Chains/' claude/.claude/skills/building-from-specs/SKILL.md \| tr '\n' ' ' \| grep -c -F 'pass or fail, except a chain session it opened with `claude-as chain --tab`, which Geoff then talks to and which it never stops.'`` | `0` | `1`: the sentence reads "A session that starts other sessions stops each one before it ends, pass or fail, except a chain session it opened with `claude-as chain --tab`, which Geoff then talks to and which it never stops." |
| 7 | `awk '/^## After Geoff approves a spec/,/^## In place of a question/' claude/.claude/skills/building-from-specs/SKILL.md \| grep -n -F -e 'Status: approved' -e 'STATUS hand-over' -e 'Start the chain in a new tab?' -e 'stop-server.sh' -e 'Safe to clear.'` | nothing, exit 1 | five hits whose line numbers rise in that order, so the hand-over and the push come before the offer. The closing line's text: "End with `Safe to clear.` and a pickup line naming the spec path, the chain's tab name when one opened, and the open pull request if any. In the main checkout, add that closing this tab, not only clearing it, frees the main checkout for the chain's pulls." |
| 8 | ``grep -c -F -e 'no `--name` for a chain session' claude/.claude/skills/building-from-specs/evals/evals.json``, then the same with `claude-as chain --tab` and with ``no `claude --bg` ``; `python3 -m json.tool` on the file | `1`, `0`, `1`; parses | `0`, `1`, `1`; parses. Line 74 reads: "Has the chain run from the session Geoff talks to, started with `claude-as chain` in the repo's main checkout or opened by the approving session with `claude-as chain --tab`, and names no background chain session (no `claude --bg`)." |
| 9 | `grep -c -F -e '#!/bin/bash -i' -e 'ptyxis --new-window' -e 'claude-as chain --tab' claude/.claude/docs/bluefin-admin/terminal-capture.md`, each pattern alone | `1`, `2`, `0` | `0`, `0`, `1`. The section's body becomes: "Run `claude-as chain --tab <spec path>` (`building-from-specs` "After Geoff approves a spec"). A Ptyxis command runs without `.bashrc`'s `PATH`, so the script starts `claude-as` through `bash -lic`. `claude-sessions` lists the new interactive row under the name the script prints." |
| 10 | `CHECK_CHANGED_FILES=claude/.claude/skills/building-from-specs/SKILL.md bash scripts/check.sh --changed --plan \| grep -x claude-as` | nothing, exit 1 | `claude-as` |
| 11 | ``diff <(sed -n '/^# A chain session/,$p' docs/decisions/0004-*.md) <(sed -n '/^# A chain session may open/,/^```$/p' docs/research/2026-12-13-chain-tab-handoff.md \| sed '$d')`` | `No such file` | prints nothing |
| 12 | `bash scripts/gate.sh` | `gate exit: 0`; its log ends `GATE: all checks passed` | the same |

Reviewer: `standards:diff-reviewer`. Minutes: 40 (like tasks 10 to 29, plus the gate and record). Time
clause: 80. Model: Sonnet at medium. No outside input.

## Calls Claude made

- The rule lives in `building-from-specs`, not the brainstorming plugin, which already hands off to it.
- No eval round; `evals.json:74` is reworded without a rerun.
- One task on Sonnet at medium; Opus at high wrote the spec.
- `Tier: ask`: `claude-show-merge --ask-only` lists `building-from-specs/**`.
- No allow rule: the denials log names neither call, and the seat runs in auto mode.
- The name ends in `-chain`, as chain rows do.
- Ruled out: the loop in the brainstorm session, and a `claude --bg` chain session.
- Durable work lands before the offer, so the tab starts on pushed work.
- A busy main checkout gets a question before the pull, since Geoff is at the terminal.
- With no row, Geoff looks for the titled tab first, so a slow tab never becomes a second chain.
- `--tab` counts only right after `chain`, so later uses pass to `claude` as today.
- Exit 2 covers every bad path or spec, and exit 1 only a missing display or `ptyxis`.
- The fallback is one `printf %q` line on stderr; the name goes to stdout.
- Item 3 compares against literals from `SKILL.md`, never the script's output.
- `terminal-capture.md`'s recipe is replaced, not kept beside the pointer.
- `claude-tooling-sync verify` is dropped: the task touches no manifest.
