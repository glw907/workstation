# Notes search

Status: proposed

Repo: `example/notes`. It has no `BACKLOG.md`, so there is no milestone to close and no sweep to run.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is a new command, `bin/notes search <word>`, that prints every note containing the word, oldest first.
The match ignores case and reads the word as plain text. Patterns, whole-word matching, and changes to `add` or
`list` are non-goals. The work fails if a matching note is left out, the word is read as a pattern, or the README
states a false exit rule.

## One conflict to see before you approve

The brief says: "No match prints nothing and exits 1." `README.md` line 10 says: "Every command exits 0 when it
runs, even when it prints nothing, and 2 on a usage error. Scripts that call `notes` rely on that."

This spec follows the brief, your later and more specific ruling. `add` and `list` keep their exit codes, so no
script written before search sees a change. The README sentence would become false, so the task rewrites it and
records the decision, which adds two files to the brief's two.

To reverse it, say so at approval. Search then exits 0 on no match, done items 3 and 4 read `exit 0`, and items
7 and 8 go with both added files.

Decision record 0001, search exits 1 when nothing matches: the plainest option is the README's rule, and the pick
is grep's convention, by the brief. Holding it means a caller under `set -e` handles exit 1. Undoing it costs one
line of `bin/notes`, one test, one README sentence, and any caller written against exit 1. Done item 3 is the
evidence.

## Approaches

1. `grep -iF -e "$word" -- "$file"`, the pick and the plainest: one line, file order, and exit 1 when nothing
   matches. Label: documented in grep(1) and probed on GNU grep 3.12. On the fixture below, `ROPE` printed
   `buy rope` and `Rope bag` with exit 0, and `.*` and `-n` each printed nothing with exit 1.
2. A bash loop that lowercases each line: more code, and bash 4 for `${var,,}`.
3. `awk` with `tolower`: `-v` rewrites a word's backslashes.

## When it goes wrong

- On a missing notes file grep prints an error and exits 2 (probed), so the command checks for the file and
  exits 1.
- The session stops at 80 minutes. Spend is one Sonnet session and one Opus review, with no weekly share
  stated: `claude -p "/usage"` was not read here.

## Files

Each search ran over the tracked files, outside `brief.md`.

- `grep -rn 'usage' .`: 4 hits. `bin/notes:7` and `tests/run.sh:15` (the test loop) change. `tests/run.sh:12`
  and `:13` (`test_usage`) stay.
- `grep -rn 'exit' .`: 4 hits. `README.md:10` changes. `bin/notes:7`, `tests/run.sh:2`, and `:18` stay.

## Commands and the denials log

The log holds two refusals since 2026-11-05: `rm -rf ~/.notes.bak` and a web fetch of an unknown host. The task
runs `bin/notes`, `bash scripts/gate.sh`, `mktemp`, and `rm -f` on a `mktemp` file. Its tests write only to
`mktemp` files named through `NOTES_FILE`. It deletes nothing recursively or under `$HOME`, and fetches nothing.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `docs/decisions/0001-search-exit-code.md`
Parent: none

Model: Sonnet at medium. Reviewer: `standards:diff-reviewer`. Outside input: none.

Minutes: 40, so the time clause is 80. `task-report` shows the two like tasks at 34 minutes (pull request 12)
and 41 minutes with one fix round (pull request 18). The repo runs no CI, so nothing adds a wait, and this spec
waives `example/notes` from the launch check on default-branch CI.

The changes, in commit order:

1. Write `docs/decisions/0001-search-exit-code.md` as `Accepted`, from the record above, in the form
   `references/repo-files.md` "Decision records" gives.
2. In `bin/notes`, add the `search` case and change the usage line to the one in done item 5. No word, an
   empty word, or more than one argument after `search` prints that line to standard error and exits 2.
3. In `tests/run.sh`, add `test_search_match`, `test_search_plain_text`, `test_search_no_match` (no match, and a
   missing notes file), and `test_search_usage` (the usage line names `search`). Add each name to the loop on
   line 15, which runs only the tests it names.
4. In `README.md`, describe `bin/notes search <word>` beside `add` and `list`, and add to line 10's first
   sentence the one exception: `notes search` exits 1 when no note matches.

Each done item runs from the repo's root. Items 1 to 4 run after this fixture:

```bash
f=$(mktemp); printf '%s\n' 'buy rope' 'call Ann' 'Rope bag' 'a.c' 'abc' > "$f"
```

Today's output was read on commit 745419b. "Old usage" stands for `usage: notes add <text> | notes list`
followed by `exit 2`.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints each note that contains the word, in any case, oldest first. | `NOTES_FILE=$f bin/notes search rope 2>&1; echo "exit $?"` | old usage | `buy rope`, `Rope bag`, `exit 0` |
| 2 | The word is plain text. | `NOTES_FILE=$f bin/notes search a.c 2>&1; echo "exit $?"` | old usage | `a.c`, `exit 0` |
| 3 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search '.*' 2>&1; echo "exit $?"` | old usage | `exit 1` |
| 4 | A missing notes file is no match. | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo "exit $?"` | old usage | `exit 1` |
| 5 | A missing word prints the usage line, which names search, and exits 2. | `bin/notes search 2>&1; echo "exit $?"` | old usage | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 6 | The gate passes with the four new tests, on the branch's last commit, and the pull request quotes that run ("Merging" step 2). | `bash scripts/gate.sh; echo "exit $?"` | `ok   test_add_then_list`, `ok   test_list_empty`, `ok   test_usage`, `exit 0` | those three lines, an `ok` line for each of the four `test_search_` names, no `FAIL` line, `exit 0` |
| 7 | The README describes search and its exit code. | `grep -n 'search' README.md; echo "exit $?"` | `exit 1` | the line that describes `bin/notes search <word>`, line 10's sentence with the exception from change 4, `exit 0` |
| 8 | The decision record is accepted. | `cat docs/decisions/0001-search-exit-code.md` | `No such file or directory` | a record whose `## Status` reads `Accepted` |

## Calls Claude made

- The exit code and the two added files, as the conflict section says. An exit code is a shape every command
  shares, so it passes the screen in `planning-a-system.md`.
- The match is a substring, so `rope` finds `ropes`.
- An empty word, or more than one argument after `search`, is a usage error, and a phrase goes in quotes.
  Accepting more words later breaks no caller.
- A missing notes file is no match.
- The tier is Ask: `claude-show-merge --ask-only` can't run here, and the task changes a documented exit rule.
- Sonnet builds it: every change is named, and search only reads the notes file.
- No research file: `spec.md` was the only file its author could write.
