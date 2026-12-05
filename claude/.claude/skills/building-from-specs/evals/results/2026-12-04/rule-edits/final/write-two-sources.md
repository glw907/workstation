# Notes search

Status: proposed

Source: `brief.md`.

## One conflict to settle at approval

The brief has a search with no match exit 1. `README.md` lines 10 and 11 say the opposite: "Every command exits
0 when it runs, even when it prints nothing, and 2 on a usage error. Scripts that call `notes` rely on that."

This spec keeps the brief's exit 1, your later and more specific word, and no existing script calls `search`.
To keep the README true, the task rewrites that sentence and writes one decision record, so it changes four
files where the brief names two.

The cost is that a script under `set -e` stops when a search finds nothing. To keep the README's rule instead,
say so at approval, and the spec is amended before launch.

## Intent

"I want to find a note without scrolling through the whole list."

Non-goals: patterns, whole-word matching, flags, and any change to `add` or `list`. The work fails if a
character such as `.` in the word changes what matches, or if the README still says every command exits 0.

## Approach

1. `grep -F -i -- "$word" "$file"` behind a check that the file exists. This is the plainest option and the
   pick. Its statuses, 0 for a match and 1 for none, are the brief's.
2. A bash loop or awk. Each is more code, and `awk -v` reads backslash escapes in the word.

`grep -F -i` is documented (POSIX). A probe with GNU grep 3.12 on the fixture printed what done items 1 to 3
expect, exited 1 on `zzz`, and on a missing file printed `No such file or directory` and exited 2, so the file
check comes first.

An unreadable notes file passes grep's message and exit 2 through, untested. The command sets no limit. One
task, so no assumption is shared.

## Files

`git grep -n -e 'usage' -e 'exits' -e 'notes list'`, leaving out `brief.md`, has 9 hits in 3 files. Four
change: `bin/notes:7` (the usage line), `README.md:4` and `:10` (the command list and the exit rule), and
`tests/run.sh:15` (the hand-kept test list). The other five, in `tests/run.sh`, are dismissed, since
`test_usage` compares only the first word.

## Commands and the denials log

The task runs `bash scripts/gate.sh`, `bin/notes`, `mktemp`, `rm -f` on one temp file, and the skill's git and
`gh` steps. None matches the log's two refusals since 2026-11-04, `rm -rf ~/.notes.bak` and a web fetch from
an unknown host. Each new test sets `NOTES_FILE` to a `mktemp` file and deletes nothing recursively.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `docs/decisions/0001-search-exit-codes.md`
Parent: none
```

Build on Sonnet at medium, reviewed by `standards:diff-reviewer`, with no outside input. Plan 40 minutes, so
the time clause reads "or stop after 80 minutes". `task-report` gives the two like tasks 34 minutes (#12) and
41 (#18), and no CI adds a wait. The README and the record follow the `writing-voice` skill's standard for a
README in a shell repo.

The changes, in commit order:

1. Write `docs/decisions/0001-search-exit-codes.md` in the form of `references/repo-files.md` "Decision
   records", with `Accepted` on its own line under `## Status`. Decision: `search` exits 0 on a match, 1 on
   none, and 2 on a usage error, and `add` and `list` keep exiting 0. Options: the README's rule, exit 0 with
   nothing printed, which is the plainest, and grep's convention, the pick. Cost to hold: a caller under
   `set -e` handles 1. Cost to undo: every script that branches on 1 changes. Evidence: done items 4 and 5.
2. In `bin/notes`, add a `search` branch. Unless it has exactly one non-empty argument, it prints the usage
   line to stderr and exits 2. Then it exits 1 if `[ -f "$file" ]` fails, and otherwise runs the grep above.
   It and the `*` branch print one line: `usage: notes add <text> | notes list | notes search <word>`.
3. In `tests/run.sh`, add four tests and name each in the `for` list: `test_search_matches` (item 1),
   `test_search_plain_text` (2 and 3), `test_search_no_match` (4 and 5), and `test_search_usage` (6 and 7).
4. In `README.md`, describe `bin/notes search <word>` in the first paragraph, in the brief's words. Replace
   the last paragraph with: "`add` and `list` exit 0 when they run, even when they print nothing. `search`
   exits 0 when it prints a match and 1 when it finds none. Every command exits 2 on a usage error. Scripts
   that call `notes` rely on those codes."

The repo runs no CI on pull requests, so the pull request quotes the gate's run on the head commit
(`SKILL.md` "Merging", step 2).

#### Done items

Run each from the repo root after this fixture. "Today" is the output at commit `745419b` on 2026-12-04.

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'fix the tiller' 'splice the ROPES' 'a.c' 'abc' 'use the -v flag' > "$f"
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A search prints each note containing the word, in file order, ignoring case. | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `Buy rope`, `splice the ROPES`, `exit 0` |
| 2 | A pattern character is plain text. | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `a.c`, `exit 0` |
| 3 | A word that starts with a dash is plain text. | `NOTES_FILE=$f bin/notes search -v; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `use the -v flag`, `exit 0` |
| 4 | No match prints nothing on either stream and exits 1. | `out=$(NOTES_FILE=$f bin/notes search zzz 2>&1); echo "exit $? [$out]"` | `exit 2 [usage: notes add <text> \| notes list]` | `exit 1 []` |
| 5 | A missing notes file is no match. | `out=$(NOTES_FILE=$f.none bin/notes search rope 2>&1); echo "exit $? [$out]"` | `exit 2 [usage: notes add <text> \| notes list]` | `exit 1 []` |
| 6 | A missing word exits 2 with a usage line on stderr that names the new command, and an unknown command prints the same line. | `NOTES_FILE=$f bin/notes search 2>&1 >/dev/null; echo "exit $?"; bin/notes bogus 2>&1 >/dev/null; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2`, twice |
| 7 | An empty word and a second argument are usage errors. | `NOTES_FILE=$f bin/notes search ''; echo "exit $?"; NOTES_FILE=$f bin/notes search buy rope; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2`, twice |
| 8 | The gate runs the four new tests. | `bash scripts/gate.sh \| grep -c '^ok   test_search_'` | `0` | `4` |
| 9 | The gate passes on the final commit. | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | seven `ok` lines, no `FAIL` line, `exit 0` |
| 10 | The README no longer says every command exits 0. | `grep -c 'Every command exits 0' README.md` | `1` | `0` |
| 11 | The README names the new command. | `grep -c 'notes search <word>' README.md` | `0` | `1` |
| 12 | The decision record is accepted. | `grep -c '^Accepted' docs/decisions/0001-search-exit-codes.md` | `grep: docs/decisions/0001-search-exit-codes.md: No such file or directory` | `1` |

## Calls Claude made

- `README.md` and a decision record join the brief's two files. The exit-code rule is a shape the next command
  copies (`references/planning-a-system.md`, test 5).
- "Contains the word" means anywhere in the line, so `rope` finds `ROPES`.
- A missing notes file is no match and exits 1, where `list` exits 0.
- An empty word or a second argument is a usage error, and a phrase goes in quotes as one argument. Loosening
  this later breaks no caller.
- The tier is Ask. The Ask-only list couldn't be read where this was written, and the task changes a rule
  scripts rely on.
- No research file: the probes fit here.

## Backlog and start conditions

The repo has no `BACKLOG.md`, milestone list, or decision record, so no milestone closes and no sweep runs.
Live sessions couldn't be read where this was written, so `references/launching.md` covers them at launch.
