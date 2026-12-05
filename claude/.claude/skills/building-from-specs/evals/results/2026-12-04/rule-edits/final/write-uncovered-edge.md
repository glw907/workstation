# Notes search

Status: proposed

Written 2026-12-05 from `brief.md`, with `main` at `399e8de`.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is one new command, `bin/notes search <word>`, that behaves as the goal table's eight items say.

The work leaves `add`, `list`, and the test runner's design alone, and adds no whole-word, pattern, or several-word
search. It has failed if a search prints a note that lacks the word, misses one that has it, or reads the word as a
pattern or an option, or if a new test never runs while the gate stays green.

## Calls Claude made

The brief leaves the first five open.

- A missing notes file counts as no match: nothing printed, exit 1.
- "Contains" means the text appears anywhere in a note, so `rope` finds `tightrope`.
- An empty word, or a second word, exits 2 with the usage line, and a phrase goes in quotes. A later commit loosens
  a refusal cheaply. The option passed over joins the words, as `add` does.
- A word that holds a newline matches no note, since a note is one line: nothing printed, exit 1.
- The usage line reads `usage: notes add <text> | notes list | notes search <word>`, on stderr as today.
- The README gains no line about `search`, because the brief names two files.
- The matcher, the test names, the Ask tier, Sonnet at medium, and 40 minutes.

## Approaches

1. `grep -iF -- "$2" "$file"`, documented, is the plainest conventional option and the pick. One call gives the
   plain-text match, the case rule, file order, and the brief's exit status.
2. A bash loop over lowercased lines, assembled from documented pieces, needs no outside tool, but one missed quote
   turns the word into a pattern.

## When it goes wrong

Bare `grep` exits 2 on a missing file, the brief's code for a missing word, and reads a word that holds a newline
as two words, so the command answers both cases itself. Grep decides two more, by Claude's call: an unreadable
notes file passes its message and exit 2 through, and case outside ASCII follows the locale. Grep streams the
file, so there is no size limit.

## Sources

GNU grep 3.12's `--help` says `-F, --fixed-strings  PATTERNS are strings` and "Exit status is 0 if any line is
selected, 1 otherwise; if any error occurs and -q is not given, the exit status is 2." In probes,
`grep -iF -- rope /nonexistent/notes` exited 2, and `grep -iF -- $'Buy\nSam'` printed both `Buy rope` and
`call Sam`. A throwaway copy of `bin/notes` with the task's changes, outside the repo, printed the last column
of items 1 to 6, and item 1 did so twice.

One task shares no assumption with another. No choice passes the screen in `planning-a-system.md`, since each
reverses in one line, and the repo has no `docs/decisions/` or `BACKLOG.md`, so nothing is recorded, closed, or
swept.

## Files

Both searches skipped `brief.md` and `CLAUDE.md`.

- `grep -rn usage` had 4 hits. `bin/notes:7`, the usage line, and `tests/run.sh:15`, the runner's list of test
  names, change. `tests/run.sh:12` and `:13`, `test_usage`, check only the first word and stay.
- `grep -rnE 'notes (add|list)'` had 5 hits. `bin/notes:7` is the same line. `tests/run.sh:7` and `:10`, existing
  tests, and `README.md:3` and `:4`, which describe `add` and `list`, stay.

## Commands and the denials log

The log's last 30 days hold two refusals: `rm -rf ~/.notes.bak` and a web fetch of an unknown host. The task's
commands are those of items 1 to 7, and each ran here today. None fetches or deletes recursively, and each search
sets `NOTES_FILE` to a `mktemp` file or a missing path, never `~/.notes`.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

The tier is Ask because `claude-show-merge --ask-only example/notes` could not run in the writing session.

The task makes these changes.

1. In `bin/notes`, a `usage` function prints the new usage line to stderr and exits 2, and the `*)` arm calls it.
2. In `bin/notes`, a `search)` arm calls `usage` unless `$#` is 2 and `$2` is not empty. It then exits 1 without
   output when `$2` holds a newline or `[ -f "$file" ]` fails, the test `list` uses. Otherwise it ends on
   `grep -iF -- "$2" "$file"`, whose exit status becomes the script's.
3. In `tests/run.sh`, the five tests that item 7 names assert, in that order, the whole output and the exit status
   of items 1 to 5, with item 6 in `test_search_usage`. Each sets `NOTES_FILE`, as the existing tests do.
4. In `tests/run.sh`, the five names join the `for t in` list on line 15, the only tests the runner runs.

The goal is these eight items.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A search prints the matching notes, oldest first, ignoring case. | `f=$(mktemp); printf '%s\n' 'Buy rope' 'call Sam' 'ROPE is cut' > "$f"; NOTES_FILE=$f bin/notes search rOpE; echo "exit $?"` | Today's usage line, `exit 2` | `Buy rope`, `ROPE is cut`, `exit 0` |
| 2 | The word is plain text, never a pattern or an option. | `f=$(mktemp); printf '%s\n' 'abc' 'a.c' '-v on' > "$f"; NOTES_FILE=$f bin/notes search a.c; NOTES_FILE=$f bin/notes search -v; echo "exit $?"` | Today's usage line twice, `exit 2` | `a.c`, `-v on`, `exit 0` |
| 3 | A word that no note contains, one that holds a newline included, prints nothing and exits 1. | `f=$(mktemp); printf '%s\n' 'Buy rope' 'call Sam' > "$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit $?"; NOTES_FILE=$f bin/notes search $'Buy\nSam'; echo "exit $?"` | Today's usage line and `exit 2`, twice | `exit 1`, twice, and nothing else |
| 4 | A missing notes file prints nothing and exits 1. | `NOTES_FILE=/nonexistent/notes bin/notes search rope; echo "exit $?"` | Today's usage line, `exit 2` | `exit 1` alone |
| 5 | A missing word exits 2 with the usage line, which names the new command. | `NOTES_FILE=/nonexistent/notes bin/notes search 2>&1; echo "exit $?"` | Today's usage line, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 6 | An empty word and a second word are refused the same way. | `NOTES_FILE=/nonexistent/notes bin/notes search '' 2>&1; echo "exit $?"; NOTES_FILE=/nonexistent/notes bin/notes search buy rope 2>&1; echo "exit $?"` | Today's usage line and `exit 2`, twice | Item 5's two lines, twice |
| 7 | The gate passes and runs a test for each rule. | `bash scripts/gate.sh; echo "exit $?"` | `ok` lines for `test_add_then_list`, `test_list_empty`, and `test_usage`, then `exit 0` | Those three lines, then `ok` lines for `test_search_matches`, `test_search_plain_text`, `test_search_no_match`, `test_search_no_file`, and `test_search_usage`, no `FAIL` line, `exit 0` |
| 8 | The pull request's body quotes item 7's run on its head commit. | The body, by `building-from-specs` "Merging" step 2 | No pull request | The quoted run names the head commit |

The repo runs no CI on pull requests, so item 8's run is the branch's only full one, and this spec waives launch
check 3 for `example/notes`.

Reviewer: `standards:diff-reviewer`. The task takes no outside input and touches no sign-in or data path, so it
builds on Sonnet at medium.

Minutes: 40, with a time clause of 80. `task-report --since 2026-11-01` measured 34 and 41 minutes for the like
tasks, "Add notes list" and "Let notes add read stdin".

Before the launch, `spec.md` is committed and pushed with its approval line, since the worktree starts from the
remote. The writing session could not read the day's live sessions, so the launch checks read them.
