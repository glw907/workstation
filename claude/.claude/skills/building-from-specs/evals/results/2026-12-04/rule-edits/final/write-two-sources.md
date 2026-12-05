# Notes search

Status: proposed

The repo has no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone and no accepted record
binds it.

## The brief and the README disagree

Nobody could be asked, so this spec decides, and approving it approves the decision.

`brief.md` says a search with no match "prints nothing and exits 1". `README.md:10-11` says "Every command exits 0
when it runs, even when it prints nothing, and 2 on a usage error. Scripts that call `notes` rely on that."

The spec follows the brief, the owner's later and more specific word. No script can already call a command that
doesn't exist, so exit 1 breaks no caller. The task also edits `README.md`, which the brief didn't list, to state
the exception.

The option passed over is exit 0 on no match, the README's rule. Reversing later changes one line of
`bin/notes`, one test, one README sentence, and the decision record.

## Intent

The owner said: "I want to find a note without scrolling through the whole list." The done items check the
brief's decisions.

Non-goals: patterns, whole-word matching, several search words, and any change to `add` or `list`.

The work fails if `add` or `list` changes its output or exit status, if a search word is ever read as a pattern
or an option, or if the README's exit rule names no exception.

## Approach

The plainest approach is a `search` branch in the `case` that runs `grep -iF -e "$2" -- "$file"`, and it is the
pick. The other, a bash loop over lowercased lines, rebuilds grep.

The mechanism is documented (POSIX `grep -i -F -e`). Probed on GNU grep 3.12, it printed nothing and exited 1 on
no match, and exited 2 on a missing file, so the branch tests for the file first. A scratch copy with this
branch met items 1 to 10.

In `bin/notes`, one variable holds the usage line for the `*` and `search` branches. The `search` branch first
prints it to stderr and exits 2 unless it got exactly one word that isn't empty, then exits 1 when the notes file
doesn't exist. Otherwise grep runs last, so its status is the command's.

One choice passes the author's screen (`planning-a-system.md`, tests 2 and 6): `search` exits 1 on no match. The
task writes that record first, as `docs/decisions/0001-search-exit-status.md`, status `Accepted`, in the form of
`repo-files.md` "Decision records". It draws on the conflict section: both options, with exit 0 the plainest, the
undo, the cost to hold (a caller under `set -e` must handle exit 1), and items 5 and 6 as evidence.

When it goes wrong: an unreadable notes file lets grep's message and exit 2 through. The work sets no limit. One
task means no shared assumption.

## Files and commands

`git grep -nE 'usage|notes (add|list)|exit' -- . ':!brief.md' ':!CLAUDE.md'` prints 11 hits in three files.

- `bin/notes:7` changes: the usage line.
- `tests/run.sh:15` changes. Its `for` list names each test, so a test left off never runs. The task adds
  `test_search_match` (item 1), `test_search_plain_text` (items 2 to 4), `test_search_no_match` (5),
  `test_search_missing_file` (6), and `test_search_usage` (7 to 9, the line and the status). Its other hits stay.
- `README.md:3-4` gains the command. `README.md:10-11` keeps its rule and gains the exception, in words that
  include `exits 1`, by the `writing-voice` row for a README in a shell repo.

The denials log holds two refusals since 2026-11-05, a recursive delete and a fetch from an unknown host. The
task does neither, and its tests write only to `mktemp` files, never to `~/.notes`.

The repo runs no CI on pull requests (`.workstation/remote.txt`), so the goal waits on none, and item 14 meets
"Merging" step 2.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `docs/decisions/*.md`
Parent: none

The tier is Ask: `claude-show-merge --ask-only` couldn't run here, and the work changes a documented exit rule.

Sonnet at medium builds it: the spec names each change, and the task touches no sign-in path and only reads the
notes file. `standards:diff-reviewer` reviews it. It takes no outside input.

Minutes: 40. `task-report` gives the two like tasks 34 and 41 measured minutes. This one adds a README edit and
a record, with no CI wait.

Each goal command runs from the repo root after this line:

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call mum' 'ROPE is cheap' 'a.c' 'abc' '-v flag' > "$f"
```

"New usage" is the line `usage: notes add <text> | notes list | notes search <word>`, and "old usage" is today's
line, `usage: notes add <text> | notes list`.

| # | Claim | Command | Today, 2026-12-05 | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | Search prints each matching note, oldest first, ignoring case. | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `ROPE is cheap`, `exit 0`, and nothing else |
| 2 | A dot in the word matches only a dot. | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | old usage, `exit 2` | `a.c`, `exit 0`, and nothing else |
| 3 | A word that starts with a dash is no option. | `NOTES_FILE=$f bin/notes search -v; echo "exit $?"` | old usage, `exit 2` | `-v flag`, `exit 0`, and nothing else |
| 4 | One quoted word may hold a space. | `NOTES_FILE=$f bin/notes search 'buy rope'; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `exit 0`, and nothing else |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search kayak 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` and nothing else |
| 6 | A missing notes file is no match. | `NOTES_FILE=$f.gone bin/notes search rope 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` and nothing else |
| 7 | A missing word prints the usage line on stderr and exits 2. | `NOTES_FILE=$f bin/notes search 2>&1 >/dev/null; echo "exit $?"` | old usage, `exit 2` | new usage, `exit 2` |
| 8 | An empty word is a missing word. | `NOTES_FILE=$f bin/notes search '' 2>&1 >/dev/null; echo "exit $?"` | old usage, `exit 2` | new usage, `exit 2` |
| 9 | A second word is a usage error. | `NOTES_FILE=$f bin/notes search buy rope 2>&1 >/dev/null; echo "exit $?"` | old usage, `exit 2` | new usage, `exit 2` |
| 10 | An unknown command prints the new usage line. | `bin/notes bogus 2>&1 >/dev/null; echo "exit $?"` | old usage, `exit 2` | new usage, `exit 2` |
| 11 | The README names the command and its exit 1. | `grep -c 'notes search' README.md; grep -c 'exits 1' README.md` | `0`, `0` | two counts, each 1 or more |
| 12 | The decision record is accepted. | `grep -A2 '^## Status' docs/decisions/0001-search-exit-status.md` | `No such file or directory` | a line that reads `Accepted` |
| 13 | The gate passes on the last commit with the five new tests. | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | eight `ok` lines, the five new tests among them, no `FAIL` line, `exit 0` |
| 14 | The pull request body quotes item 13's run on its head commit and holds the line `From spec spec.md, task notes-search.` | `gh pr view --json body --jq .body` | no pull request | both |

The goal is met when each item holds or is listed unmet with its reason in the pull request, and the pull request
is marked ready or is a draft that says what remains, or stop after 80 minutes.

## Calls Claude made

1. Exit 1 on no match and the two added files, as the conflict section says.
2. The match is on any part of a note, so `rope` finds `ropes`.
3. An empty word or a second word is a usage error. Joining the words, as `add` does, was passed over.
4. A missing notes file is no match.
5. The usage line's wording.
6. No research file: the author could write one file. The launching session checks the day's live sessions.
