# Spec-writer brief: a brainstorm offers to start its chain in a new tab, then closes clean

Geoff settled this design in a brainstorm on 2026-12-13. Nobody is at the terminal while you work, so ask
nothing. A question only Geoff can answer goes in a short "Questions for Geoff" section after the opening
paragraph, with the option the spec is drafted on, so his yes approves the spec as written.

## What to write

One spec, `docs/specs/2026-12-13-chain-tab-handoff-design.md`, at `Status: proposed`, written by
`claude/.claude/skills/building-from-specs/references/writing-a-spec.md`. Write its evidence to
`docs/research/2026-12-13-chain-tab-handoff.md`. Work in this worktree,
`/var/home/glw907/.dotfiles/.claude/worktrees/chain-tab-spec`, on branch `chain-tab-spec`. Commit nothing and
push nothing; the session that dispatched you reviews the draft first.

Read first: `building-from-specs` `SKILL.md` ("Chains", "Models", "Direct changes"), `references/chains.md`,
`references/launching.md`, `references/writing-a-spec.md`, `.claude/skills/dotfiles-pass/SKILL.md`,
`bin/.local/bin/claude-as`, `tests/claude-as.test.sh`, `scripts/check.sh`, `docs/decisions/`, and `BACKLOG.md`.

## Intent, in Geoff's words

"I'd like to make a quality-of-life development process improvement. When a brainstorm is complete, I'd like
claude to ask if I'd like to start the chain effort. When it launches that effort, I'd like it to begin in a new
tab, and then I'd like claude to clean up after the brainstorming session for a clean close."

Asked what he cleans up by hand today, he said: "I ask the session to clean up and prep to clear." He showed a
cairn-cms session where "Are you ready to clear?" got "No, not yet": a spec-writer subagent was still running,
the brief was uncommitted, and the session promised the pull request link and a pickup line once it was ready.

Today the brainstorm session writes `Status: approved` and commits it. Geoff then opens a terminal, runs
`claude-as chain`, and pastes the STATUS launch prompt, and that session runs the launch checks and arms the loop.

## Settled design (Geoff picked option 2 and approved this playback)

1. **`claude-as chain --tab <spec path>`.** Opens a Ptyxis tab in the active window, titled with the spec's
   name, in the repo's main checkout (the top level of the spec's repo, never a worktree). The tab runs
   `claude-as chain` with a start prompt the script writes from the spec path: run the launch checks and the
   usage read, then arm `/loop 15m Run one chain tick for <spec path>, by building-from-specs "Chains".` The
   brainstorm passes only the path. With no display or no `ptyxis`, it exits non-zero and prints the plain
   command for Geoff. The tab's own call is `claude-as chain` without `--tab`.
2. **A short closing section in `building-from-specs`.** After Geoff approves a spec in the session, the
   session writes `Status: approved`, commits, and pushes, since `launching.md` check 5 refuses an `ahead` main
   checkout at a chain's start. It asks one question: start the chain in a new tab? On a yes, it runs the
   command and waits for the new session's row in `claude-sessions`. With no row, it tells Geoff and leaves the
   STATUS launch prompt as the way in, and it never opens a second tab. On a no, or for a spec left at
   `proposed`, nothing launches. Either way it then runs the ready-to-clear list and ends with "Safe to clear"
   and a line for picking the work up later. A session can't run `/clear` itself, because built-in commands are
   typed only by Geoff.
3. **Ready to clear** means: no subagent or background command the session started is still running; every
   file it wrote is committed and pushed; its pull request or spec is open; any visual-companion server it
   started is stopped (`stop-server.sh` in the brainstorming skill's `scripts/`); its scratchpad files are
   deleted; and it has given Geoff the pickup line.
4. **Wording to amend.** `SKILL.md` "Chains" says Geoff starts the chain session himself with `claude-as chain`
   and that the STATUS launch prompt names "his session, never a separately launched one". It must also allow
   the tab start, and say the tab becomes the session he talks to and merges from. Read `references/chains.md`
   "A restart, a dead session, or a pause" ("a chain that was started any other way") and change it only if
   the tab start would trip it.

## Points the design must pin down

1. **The spec reaches the default branch first.** A tick reads `Status:` and `Parent:` from the main checkout,
   and a push of a worktree branch doesn't put the spec there. The closing section says how the approved spec
   reaches `origin/<default>` and the main checkout, and the offer comes only after it has. The script takes the
   spec path, turns it into a repo-relative path, and finds the main checkout from inside a worktree
   (`git rev-parse --show-toplevel` returns the worktree; `--git-common-dir` leads to the main one).
2. **The tab's session has a name.** Interactive rows in `claude-sessions` carry auto-titles, so a row can't be
   matched without one. The script passes a name derived from the spec (check `claude --help` for the flag),
   prints it, and the closing section matches the row by that name and a `startedAt` after the launch.
3. **One start prompt.** `chains.md` step 7 and the restart path use the STATUS launch prompt. The script's
   prompt and the STATUS launch prompt are one text, so a restart and a tab start do the same thing. The
   ready-to-clear list includes the STATUS hand-over.
4. **Quoting.** The loop line holds double quotes and backticks. The prompt travels as a positional argument
   through the login shell, as in `bash -lic 'exec claude-as chain "$@"' _ "$prompt"` (adjust for the name
   flag), and is never spliced into the command string. The rehearsal sends a prompt holding quotes and
   backticks to a stub that records its arguments, and compares the bytes.
5. **The tab outlives the brainstorm.** `SKILL.md` "A session at work" says a session that starts other
   sessions stops each one before it ends. Name that line as wording to amend, so the chain tab is exempt.
6. **Start conditions.** Work from `origin/main` as it stands. The interactive session `dotfiles-8b` is live in
   the main checkout `~/.dotfiles` and landed `ba7f2022` in `SKILL.md` today; name it in the start conditions.
7. **First real run.** The auto-mode verdict on a real launch is unproven, so the first real tab start is a
   step for Geoff's sitting after the merge, never a task done item.

## Facts already probed (2026-12-13, on pavilion)

- A cairn-cms session launched a chain session (`themes-chain-2`) from an interactive session today, so a
  session can start another one; whether auto mode allows the Ptyxis form is unproven.
- `ptyxis --tab -T <title> -d <dir> -- bash -c '...'` opens a tab and returns exit 0 at once. In that tab
  `command -v claude-as` printed nothing, because `~/.local/bin` is not on a bare shell's PATH.
- The same line with `bash -lic '...'` found `/var/home/glw907/.local/bin/claude-as`, and `claude` resolved to
  the `~/.bashrc` function. Use `bash -lic`, and rehearse your exact line once (it opens a visible tab; give it
  a command that writes to a file under `/tmp/claude-1000/` and exits, never a real chain).
- `claude-as chain` passes its remaining arguments to `claude`, so `--tab` must be consumed before them.

## Calls Claude made (put each in the spec's list)

- The rule lives in `building-from-specs`, never the published `standards:brainstorming` plugin, which already
  hands off to "the repository's guide for building from a spec".
- No eval round for this change: it is small and follows the documented flow.
- One task. Opus at high writes the spec (no architecture decision); the task builds on Sonnet at medium if
  the spec names each change. Check the tier with `claude-show-merge --ask-only glw907/workstation`: the skill
  and the tests reach Ask-only paths, so expect `Tier: ask`.
- No allow rule unless the denials log or the brainstorm seat's permission mode shows the call would be refused;
  a permission prompt right after Geoff's yes is acceptable. Say which you found.
- Ruled out, in a line each: arming the loop inside the brainstorm session (the Opus seat would run the ticks,
  and Geoff asked for a tab), and a `claude --bg` chain session (it has no terminal for him to merge from).

## Size and scope

Keep it small (Geoff rejects ballooning designs). The goal's done items should include `tests/claude-as.test.sh`
cases for `--tab` against a fake `ptyxis` on PATH (the argument vector, the title, the directory, the prompt, and
the no-display exit), and a grep that shows the new "Chains" wording and the closing section. Read minutes from
`task-report` for like tasks. Non-goals: changing the brainstorming plugin, closing or clearing the tab
automatically, and any change to how a tick runs.
