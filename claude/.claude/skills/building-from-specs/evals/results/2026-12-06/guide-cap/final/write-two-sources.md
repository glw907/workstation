# Spec: notes search

Status: proposed
Milestone: none. The repo has no `BACKLOG.md`, so the scoped sweep proposes no edits.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores case, and
the word is plain text. No match prints nothing and exits 1. A missing word exits 2 with a usage line that names
`search`. These points are settled in Geoff's brief.

Non-goals: patterns, ranking, highlighting, and any change to `add` or `list`. The work fails if regex characters
act as a pattern, if a no-match prints anything, or if `add` or `list` changes.

## Approaches

1. `grep -iF -- "$word" "$file"` in the existing `case`. The plainest option, and the pick: grep keeps file
   order and already exits 1 on no match.
2. A Bash loop comparing `${line,,}` with `${word,,}`: more code for what grep does.

## When it goes wrong

- A missing notes file prints nothing and exits 1, like no match.
- An empty word exits 2 with the usage line, since grep would match every line.
- A word starting with `-` reaches grep after `--`; the probe `grep -iF -- -x` exited 1.
- Case folding follows grep and the locale. Tests cover ASCII only.
- Limits: 40 minutes, 80 at most. Spend is one Sonnet session and one Opus review. `claude -p "/usage"` can't
  run here, so the launching session reads the weekly share, all models and Fable, before launch.

## Sources

GNU grep documents `-F`, `-i`, and exit 1 when no line is selected
(<https://www.gnu.org/software/grep/manual/grep.html>, "Exit Status"). Probed on the fixture below:
`grep -iF -- rope` printed `Buy ROPE` and `rope.* test` and exited 0, `'e.*'` printed only `rope.* test`, and
`zzz` exited 1. The one assumption, GNU grep on the machine that runs `notes`, rests on that probe.

## Files

`git grep -n -i -e exit -e usage -- . ':!brief.md'`: 7 hits. `bin/notes:7`, the usage line, changes.
`README.md:10`, "Every command exits 0 when it runs", changes (see the calls). The 5 hits in `tests/run.sh` are
the runner and `test_usage`, which still passes because the line still starts with `usage:`.

## Commands and refusals

The task runs the gate, `mktemp`, git, a push of its own branch, and `gh pr` through the skill. The denials log
since 2026-11-06 holds `rm -rf ~/.notes.bak` and a WebFetch of an unknown host; neither matches. Tests point
`NOTES_FILE` at a `mktemp` path, never `~/.notes`. The public remote `example/notes` runs no CI on pull requests,
so the pull request quotes the gate's run on its head commit.

## Decision record

0001, proposed: search exits 1 on no match, the first command to break the README's exit-0 contract (screen
tests 5 and 6). The plainest option, exit 0, is ruled out by the brief. No caller uses `search` yet, so holding
it costs one README sentence; undoing it is one line plus each script that comes to read the 1.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `docs/decisions/0001-search-exits-1.md`
Parent: none

Model: Sonnet at medium; the spec names each change, and search only reads the notes file. Reviewer:
`standards:diff-reviewer`. Trusted input: the word comes from the person running the command and reaches grep as
fixed text after `--`. Minutes: 40, from `task-report`: "Add notes list" (30 planned, 34 actual) and "Let notes
add read stdin" (30, 41, one fix round). No CI wait.

Steps:

1. Write record 0001 as `Accepted`, by `repo-files.md` "Decision records".
2. Add a `search` branch to `bin/notes`. Join its arguments with spaces, as `add` does. An empty result exits 2
   with the usage line, a missing file exits 1, and otherwise grep runs.
3. Make the usage line `usage: notes add <text> | notes list | notes search <word>`.
4. Add a `test_search_*` function for each of done items 1 to 5, and list each in the runner.
5. In `README.md`, describe `search` and say on line 10 that it exits 1 when nothing matches.

Done items, run from the repo root. Items 1 to 4 first run
`f=$(mktemp); printf 'Buy ROPE\nfix sail\nrope.* test\n' >"$f"`.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Matches ignore case, oldest first | `NOTES_FILE=$f bin/notes search rope; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `Buy ROPE`, `rope.* test`, `exit=0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search 'e.*'; echo "exit=$?"` | the usage line, `exit=2` | `rope.* test`, `exit=0` |
| 3 | No match prints nothing, exits 1 | `NOTES_FILE=$f bin/notes search zzz 2>&1; echo "exit=$?"` | the usage line, `exit=2` | `exit=1` only |
| 4 | A missing file is no match | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo "exit=$?"` | the usage line, `exit=2` | `exit=1` only |
| 5 | A missing or empty word is a usage error | `bin/notes search 2>&1; echo "exit=$?"; bin/notes search '' 2>&1; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit=2`, twice |
| 6 | The gate passes with the new tests | `bash scripts/gate.sh; echo "exit=$?"` | 3 `ok` lines, `exit=0` | 3 `ok` lines, one `ok   test_search_*` line per item 1 to 5, no `FAIL`, `exit=0` |
| 7 | The README states the new contract | `grep -n -e search -e 'exits' README.md` | `10:Every command exits 0 when it runs, ...` | a line naming `notes search <word>`, and a line saying `search` exits 1 when nothing matches |
| 8 | The record is accepted | `sed -n '/^## Status/,/^## /p' docs/decisions/0001-search-exits-1.md` | `sed: can't read ...: No such file or directory` | `## Status`, `Accepted`, `## Context` |

## Calls Claude made

- README.md and the decision record join the files, though the brief names only `bin/notes` and `tests/run.sh`.
  The brief's exit 1 makes README line 10 false, and the guide requires the record. The other option was to
  leave the README stale. Reversing this means dropping two files from `Files:`.
- Several words after `search` join with spaces, as `add` does, rather than being refused. The other option was
  exit 2. Reversing it is one line.
- An empty word exits 2, and a missing file exits 1.
- Tier is `ask`, because `claude-show-merge --ask-only example/notes` can't run from here. Geoff may mark it
  `show` at approval if that prints no glob that matches these files.
- No `docs/STATUS.md` or `docs/decisions/` exists, so there are no records or milestones to read. `check-backlog
  --due` can't run from here, and the launching session runs it.
- The fresh reader and the short Sonnet read are the dispatching session's step, by `SKILL.md` "Models".
