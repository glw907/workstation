# Notes search

Status: proposed

This spec adds `bin/notes search <word>` as `brief.md` settled it, in one task and one pull request, with one
departure: it builds no SQLite index, because no stated requirement needs one ("Approaches"). Geoff accepts or
reverses that departure when he approves the spec.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goals are the brief's behavior lines, which done items 1, 2, 3, 6, and 7 restate. The non-goals are an index,
ranked results, and whole-word or pattern matching. The work fails if a word is read as a pattern or an option,
if a search writes anything, or if `add` or `list` behaves differently.

## Approaches

1. Scan the notes file with `grep -iF`. This is the plainest conventional approach and the pick. It stores
   nothing, so `add` stays as it is, and a note written by hand is found like any other. A file of 1,000,000
   notes (60 MB) scans in 0.04 seconds on this machine.
2. Keep a SQLite full-text index in `~/.notes.db` that `add` updates, the brief's mechanism. It needs `sqlite3`
   with FTS5, a backfill for today's notes, and a rule for a notes file edited by hand. Its file stays in the home
   folder when `NOTES_FILE` points elsewhere, so the tests would write under `~`. FTS5 matches whole tokens: on
   sqlite3 3.54.1, `match '"rope"'` missed `buy ropes`.

The guide lets another pick stand only on a stated requirement that needs it. Geoff's sentence and the brief
state none, and approach 1 meets every behavior line. The index returns as a new spec when a requirement names
it, such as ranked results or a search measured as slow.

## When it goes wrong

An unreadable notes file ends in grep's message and exit 2. Case folding follows the locale, and the tests use
ASCII.

The time clause is 80 minutes. `task-report` prints minutes only, so no share of the weekly limit is measured.
The build is one Sonnet session and one Opus review, with no Fable.

## Sources

`grep -iF -e` is documented: GNU grep 3.12 `--help` reads "-F, --fixed-strings PATTERNS are strings" and "-i,
--ignore-case ignore case distinctions in patterns and data". On the fixture below, `grep -iF -e '.*'` prints
nothing and exits 1, and `grep -iF -e -v` prints `-v flag`.

No choice passes the screen, so there is no decision record. The repo has no `docs/decisions/` and no
`BACKLOG.md`, so no milestone closes.

## Files

`git grep -c -e 'notes list' -e 'notes add' -e 'usage'` gives 10 hits. `bin/notes` (1): the usage line changes.
`tests/run.sh` (5): the loop's list on line 15 changes. `README.md` (2): the paragraph on the commands gains a
sentence. `brief.md` (2): dismissed as this design's input. `git grep -c NOTES_FILE` gives 4 hits in the same
three files, and none changes.

## Commands and the denials log

The log holds two refusals since 2026-11-05: `rm -rf ~/.notes.bak` and a fetch from an unknown host. The task
runs `bash scripts/gate.sh` and the rows below. Its tests write only `mktemp` files and delete nothing
recursively.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none

The tier is Ask: `claude-show-merge` is not on this session's PATH, so the Ask-only list is unread. The task
makes four changes.

1. In `bin/notes`, one variable holds the usage line, which reads
   `usage: notes add <text> | notes list | notes search <word>`.
2. In `bin/notes`, a new `search` branch joins its arguments with spaces, as `add` does. An empty result prints
   the usage line to stderr and exits 2. A missing notes file exits 1. Otherwise the branch runs
   `grep -iF -e "$word" "$file"` and exits with grep's status.
3. In `tests/run.sh`, seven tests named `test_search_*` cover rows 1 to 10, each on a fresh `mktemp` file, and
   the loop names them.
4. In `README.md`, one new sentence says what `search` prints and when it exits 1 and 2.

The done items run from the repo's root, in order, after this fixture:

```bash
export NOTES_FILE=$(mktemp)
printf 'buy rope\nCall Ann\nRope for the boat\na.c\nabc\n-v flag\n' > "$NOTES_FILE"
```

On 2026-12-05, rows 1 to 10 each print `usage: notes add <text> | notes list` and `2`.

| # | Claim | Command | Prints when it holds |
| --- | --- | --- | --- |
| 1 | A search prints each note that contains the word, oldest first. | `bin/notes search rope; echo $?` | `buy rope`, `Rope for the boat`, `0` |
| 2 | The match ignores case. | `bin/notes search ANN; echo $?` | `Call Ann`, `0` |
| 3 | A dot in the word matches only a dot. | `bin/notes search a.c; echo $?` | `a.c`, `0` |
| 4 | A word that looks like an option is still a word. | `bin/notes search -v; echo $?` | `-v flag`, `0` |
| 5 | Several arguments make one phrase. | `bin/notes search for the; echo $?` | `Rope for the boat`, `0` |
| 6 | No match prints nothing and exits 1. | `bin/notes search zebra; echo $?` | `1` |
| 7 | A missing word exits 2 with the usage line. | `bin/notes search 2>&1; echo $?` | the usage line of change 1, `2` |
| 8 | An empty word is a missing word. | `bin/notes search "" 2>&1; echo $?` | the usage line of change 1, `2` |
| 9 | A missing notes file exits 1. | `NOTES_FILE=$NOTES_FILE.none bin/notes search rope; echo $?` | `1` |
| 10 | A note is found as soon as `add` writes it. | `bin/notes add 'New sail'; bin/notes search SAIL; echo $?` | `New sail`, `0` |
| 11 | The gate passes with the new tests. Today it prints three `ok` lines and `0`. | `bash scripts/gate.sh; echo $?` | ten `ok` lines, no `FAIL` line, `0` |
| 12 | The README names the command. Today it prints `0`. | `grep -c 'notes search' README.md` | `1` |

The remote runs no CI on pull requests, so the pull request body quotes row 11's run on its head commit
(`SKILL.md` "Merging" step 2).

The reviewer is `standards:diff-reviewer`. The task takes no outside input. It builds on Sonnet at medium: each
change is named, and the task touches no sign-in path and writes no data.

Minutes: 40. `task-report` gives two like tasks: "Add notes list" took 34 minutes, and "Let notes add read
stdin" took 41 with one fix round. No CI wait adds to them.

## Calls Claude made

1. The search builds no index, against the brief's fourth line. It is the cheaper pick to undo, since it
   leaves no file and no dependency. To reverse it, Geoff names the requirement the
   index serves.
2. "Contains the word" means the text appears anywhere in a note, so `rope` finds `ropes`.
3. Several arguments make one phrase, joined with spaces as `add` joins them.
4. An empty word counts as a missing word, and a missing notes file exits 1, as no match does.
5. `README.md` joins the brief's two files, because it describes each command.
