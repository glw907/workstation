# Notes search

Status: proposed

Written from `brief.md`. Nobody could answer a question, so "Calls Claude made" lists each decision. Read call 1
before approving.

## What Geoff asked for

"I want to find a note without scrolling through the whole list."

The goal is `bin/notes search <word>`, which prints every note that contains the word, oldest first, ignoring
case. Patterns, several-word searches, and ranking are out of scope. The work fails if search misses a note in
the notes file, if `add` loses a note because of the index, or if a test writes to the real `~/.notes` or
`~/.notes.db`.

## Approaches

The plainest conventional approach is one line, `grep -iwF -- "$word" "$file"`. It needs no second file and no
new program, can't fall out of step with the notes, and already exits 1 on no match. Run today, it found
both `rope` notes and took 18 ms on 100,001 notes.

The approved approach is a SQLite full-text (FTS5) index beside the notes file (brief line 10). On the same notes its query took 5 ms and its staleness check 26 ms. It costs a
dependency on `sqlite3`, a second file that can disagree with the first, SQL quoting, and about 41 more minutes.

The pick is the index, because Geoff settled it and marked it not open. No stated requirement needs it: grep
meets brief lines 7 to 9 in full.

## When it goes wrong

The notes file is the record, and the index is a rebuildable copy.

- `add` writes the notes file first. If the index write fails, it prints `notes: index not updated` to stderr
  and exits 0.
- `search` rebuilds the index from the file when the index is missing or its row count differs from the file's
  line count. A hand edit that keeps the line count goes unseen until the index file is deleted.
- If `search` can't read or rebuild the index, it prints `notes: index unavailable` to stderr and exits 3.
- With no notes file, `search` prints nothing and exits 1.

## Mechanisms

Probed today on Homebrew's `sqlite3` 3.54.1, on this workstation only. That every machine running `notes` has
it is the least-proven assumption.

FTS5 is documented (<https://sqlite.org/fts5.html>), and `PRAGMA compile_options` listed `ENABLE_FTS5`. The
plain-text word is documented: it goes into `MATCH` as one double-quoted string with each `"` and `'` doubled.
Quoted, `rop*`, `.`, and `OR` returned no rows, and `"ROPE"` returned `buy rope` and `Rope, 30 m` without
`ropes for the property`. The row-count check and rebuild are
invented. A rebuild from five lines gave 5 rows and kept `it's 50% off & "new"` intact.

## Files

The search `notes (add|list)|usage|NOTES_FILE|\.notes`, outside `brief.md`, `CLAUDE.md`, `.workstation/`, and
`.claude/`, has 9 hits. `bin/notes` (2) and `tests/run.sh` (5) change. `README.md` (2) is dismissed under brief
line 12. `docs/decisions/0001-search-index.md` is new.

## Denials log

Its last 30 days hold two refusals, a recursive delete outside the working folder and a web fetch to an unknown
host. The task does neither. Each task command ran today in Claude Code.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/*.md`
Parent: none

The changes, in order:

1. It writes `docs/decisions/0001-search-index.md` as `Accepted`, by `references/repo-files.md` "Decision
   records", before any change to `bin/notes`. It records that search reads a SQLite FTS5 index and the notes
   file stays the record, a choice that passed the screen as the repo's first outside dependency (tests 4, 6).
2. The index is the notes file's path with `.db` added. Its table is
   `CREATE VIRTUAL TABLE notes USING fts5(body)`, one row a note, in file order.
3. `add` appends as today, then inserts the note, creating the table when it is missing.
4. `search` takes exactly one word that isn't empty, or it prints the usage line and exits 2. It queries with
   `ORDER BY rowid`.
5. The usage line becomes the new one below, and `tests/run.sh` gains the six tests of item 8.

Every run of `bin/notes`, in the task and its tests, sets `NOTES_FILE` inside a fresh `mktemp -d` folder.

The goal is the items below, run in order in one shell at the repo root.

```text
old usage line: usage: notes add <text> | notes list
new usage line: usage: notes add <text> | notes list | notes search <word>
```

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 0 | Setup, which the other items build on. | `d=$(mktemp -d); export NOTES_FILE=$d/notes; bin/notes add "buy rope"; bin/notes add "call Sam"; bin/notes add "Rope, 30 m"; bin/notes add "ropes for the property"; bin/notes add "it's 50% off"` | nothing | nothing |
| 1 | Search prints the notes that contain the word, oldest first, in any case. | `bin/notes search ROPE; echo $?` | old usage line, `2` | `buy rope`, `Rope, 30 m`, `0` |
| 2 | No match prints nothing and exits 1. | `bin/notes search zebra; echo $?` | old usage line, `2` | `1` |
| 3 | A missing word, or a second one, exits 2 with the usage line, which names `search`. | `bin/notes search 2>&1; bin/notes search buy rope 2>&1; echo $?` | old usage line twice, `2` | new usage line twice, `2` |
| 4 | The word is plain text. | `bin/notes search 'rop*'; echo $?; bin/notes search "it's"` | old usage line, `2`, old usage line | `1`, `it's 50% off` |
| 5 | `add` writes the index beside the notes file. | `bin/notes add "more rope"; sqlite3 "$NOTES_FILE.db" "SELECT count(*) FROM notes WHERE notes MATCH 'rope'"` | `Parse error in 2nd command line argument: no such table: notes` | `3` |
| 6 | Search finds a note that `add` didn't write. | `echo "old rope" >> "$NOTES_FILE"; bin/notes search rope` | old usage line | `buy rope`, `Rope, 30 m`, `more rope`, `old rope` |
| 7 | A broken index loses no note, and search says so. | `rm "$NOTES_FILE.db"; mkdir "$NOTES_FILE.db"; bin/notes add "tie knots"; echo $?; tail -n 1 "$NOTES_FILE"; bin/notes search rope; echo $?` | `0`, `tie knots`, old usage line, `2` | `notes: index not updated`, `0`, `tie knots`, `notes: index unavailable`, `3` |
| 8 | The gate passes on the branch's last commit with the new tests, and the pull request quotes that run. | `bash scripts/gate.sh; echo $?` | `ok` for `test_add_then_list`, `test_list_empty`, `test_usage`, then `0` | those three, then `ok` for `test_search_match`, `test_search_no_match`, `test_search_usage`, `test_search_plain_text`, `test_search_reindex`, `test_index_failure`, no `FAIL`, then `0` |
| 9 | The decision record is accepted and was committed before the code. | `grep -A 2 '^## Status' docs/decisions/0001-search-index.md; git log --reverse --name-only --format= 9dfe4eb..HEAD -- bin/notes docs/decisions` | `No such file or directory`, then nothing | `## Status`, `Accepted`, then file names with `docs/decisions/0001-search-index.md` first |

`standards:diff-reviewer` reviews the task, which takes no outside input. Sonnet builds it at medium.

It is planned at 75 minutes, with a time clause of 150. `task-report` measured 34 for "Add notes list", a new
command, and 41 for "Let notes add read stdin", a change to `add`. Pull requests here run no CI to wait on.

## Calls Claude made

1. The index stays, though no stated requirement needs it. Claude would have asked. Say "use grep" at approval,
   and the task becomes one line of `bin/notes` and its tests, at about 34 minutes, without items 5, 7, and 9.
2. "Contains the word" means the whole word, ignoring accents and punctuation: `rope` misses `ropes`, `cafe`
   finds `café`, and `C++` searches for `c`. Passed over: a match anywhere in a line, by the trigram tokenizer,
   which finds nothing under three letters. Reversing changes one table argument.
3. The index path, the three exits the brief leaves open, and the rebuild, since brief line 7 says "every note"
   and Geoff's notes predate the index.
4. The decision record is a third file, past brief line 12, because the guide requires it.
5. The tier is Ask, because `claude-show-merge --ask-only` couldn't run here. A notes file is no sign-in or
   data path.

## Backlog and sessions

The repo has no `BACKLOG.md` or milestone list, so nothing is closed or swept. `claude-sessions` couldn't run
here, so the start conditions are untested against live sessions.
