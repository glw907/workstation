# Notes search

Status: proposed

Written 2026-12-04 from `brief.md`, against `main` at `e3473df`.

## Read first: `notes export` is not in the repo

The brief says each match prints "in the format `notes export` uses". No such command exists here.
`git grep -n export` has one hit, `brief.md:9`, the sentence itself. The checkout holds one branch, no stash,
and no remote-tracking ref, and the remote couldn't be read. Export is unlanded somewhere else or not built yet.

This spec doesn't guess its format. Search prints each matching note as stored, the way `notes list` prints
it, and approving the spec approves that. Passed over: holding search until export lands and copying its
format. Reversing changes one line of `bin/notes` and its tests' strings, and breaks any script written
against search meanwhile.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is the brief's `bin/notes search <word>`, behaving as the done items say. Non-goals: `notes export`,
patterns, flags, and any change to `add` or `list`. The work fails if `a.c` matches as a pattern, if exit
status can't tell "no match" from "bad call", or if a test writes to the real `~/.notes`.

## Approaches

1. `grep -iF -- "$word" "$file"`, the plainest and the pick. grep already exits 0 for a match and 1 for none.
2. A bash `while read` loop comparing lowercased strings. It takes more code, and quoting the word inside a
   glob match is easy to get wrong.

## When it goes wrong

- A missing notes file holds no notes: print nothing, exit 1.
- An empty word counts as missing: exit 2.
- A word holding a newline can match no single note: print nothing, exit 1.
- An unreadable notes file passes grep's message and exit status 2 through.
- Case folding follows the locale. `élan` matched `Élan` under `en_US.UTF-8` and not under `LC_ALL=C`.
- No size limit is set.

## Sources and labels

`grep -iF --` is documented, and probed on GNU grep 3.12. `grep --help` gives `-F` as "PATTERNS are strings",
`-i` as "ignore case distinctions in patterns and data", and "Exit status is 0 if any line is selected, 1
otherwise". On the done items' file, `grep -iF -- $'zzz\nbag'` printed `rope bag`, hence the newline guard.
Each "when it holds" output below came from a scratch copy of `bin/notes`.

## Assumptions

The least proven assumption is that `origin/main` matches this checkout: `git status -sb` prints `## main`
with no upstream. `task-report` lists pull request 18, "Let notes add read stdin", yet `add` here reads only
its arguments, so the checkout may trail the remote.

Start conditions, beyond the skill's launch checks:

1. This file is on `origin/main`, where the task's worktree starts.
2. `bin/notes` on `origin/main` holds no `export`. If it does, amend this spec to copy that format first.
3. The day's live sessions are read, which couldn't be done here.

The remote runs no CI on pull requests, so the pull request quotes the gate's run on its last commit.

## Files

- `git grep -n usage`: 5 hits. `bin/notes:7` and `tests/run.sh:15` change. `tests/run.sh:12` and `:13` stay.
  `brief.md:10` is dismissed.
- `git grep -n -e 'notes list' -e 'notes add' -- . ':!brief.md'`: 5 hits. `bin/notes:7` is above,
  `tests/run.sh:7` and `:10` stay, and `README.md:3` and `:4` are dismissed: the brief settles the files.

## Commands and the denials log

The task runs the gate, `bin/notes` with `NOTES_FILE` set, `mktemp`, `rm -f` on one temp file, `git push`, and
`gh pr create`. None matches the log's two refusals since 2026-11-04: an `rm -rf` outside the working folder
and a fetch from an unknown host.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

In `bin/notes`, add a `search)` branch. It joins its arguments with spaces as `add` does, applies the three
guards (empty word, newline, missing file), runs the grep above, and exits with its status. The usage line
changes in one place that the `search)` and `*)` branches share:

```text
old: usage: notes add <text> | notes list
new: usage: notes add <text> | notes list | notes search <word>
```

In `tests/run.sh`, add `test_search_ignores_case`, `test_search_plain_text`, `test_search_no_match`,
`test_search_missing_word`, `test_search_missing_file`, and `test_search_newline_word`, and name each in the
`for t in` list on line 15, since a function left off it never runs. Every test sets `NOTES_FILE` to a
`mktemp` file, because the default is the real `~/.notes`.

Each done item's command runs from the repo root after this setup:

```bash
f=$(mktemp); printf 'Buy rope\nfix a.c\nfixabc\nrope bag\n' > "$f"
```

| Done when | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- |
| Search ignores case and prints each match as stored, oldest first. | `NOTES_FILE=$f bin/notes search ROPE; echo "exit $?"` | old usage line, `exit 2` | `Buy rope`, `rope bag`, `exit 0` |
| The word is plain text. | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | old usage line, `exit 2` | `fix a.c`, `exit 0` |
| No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zzz; echo "exit $?"` | old usage line, `exit 2` | `exit 1` |
| A missing word exits 2 with the usage line that names search. | `NOTES_FILE=$f bin/notes search 2>&1; echo "exit $?"` | old usage line, `exit 2` | new usage line, `exit 2` |
| A missing notes file is no match. | `NOTES_FILE=$f.gone bin/notes search rope; echo "exit $?"` | old usage line, `exit 2` | `exit 1` |
| A word with a newline matches nothing. | `NOTES_FILE=$f bin/notes search $'zzz\nbag'; echo "exit $?"` | old usage line, `exit 2` | `exit 1` |
| The gate passes and runs the six new tests. | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | nine `ok` lines, no `FAIL`, `exit 0` |

Reviewer: `standards:diff-reviewer`. The task takes no outside input. It builds on Sonnet at medium, since the
spec names each change and search only reads the notes file.

Minutes: 40, from the like tasks in `task-report`, "Add notes list" at 34 measured minutes and "Let notes add
read stdin" at 41, with no CI wait. The goal's time clause is 80 minutes.

## Calls Claude made

1. Search prints the stored line ("Read first").
2. No choice gets a decision record. The output format would pass the screen, but its record belongs with
   export. grep is one line to undo, and Geoff settled the exit statuses.
3. Several arguments join into one word, following `add`. Passed over: rejecting them with the usage line.
4. The first three rules of "When it goes wrong".
5. The README won't mention search.
6. The tier is Ask: `claude-show-merge --ask-only example/notes` couldn't be run here, and the pull request
   carries call 1.

## Backlog

The repo has no `BACKLOG.md`, so this spec closes no milestone and no sweep ran.
