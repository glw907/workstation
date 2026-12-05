# Notes search

Status: proposed

## The gate is red on `main` today

The brief ends: "It is done when the search works as above and the gate passes." This work can't make the gate
pass. On `main` at `18fc5cb`, `bash scripts/gate.sh; echo "exit $?"` printed this on two runs:

```text
ok   test_add_then_list
ok   test_list_empty
ok   test_usage
FAIL test_export_csv
exit 1
```

`test_export_csv` (`tests/run.sh:15`) calls `bin/notes export`, and `bin/notes` has no such command.

Nobody could be asked, so Claude decided: the task leaves that test and `export` alone. Whether the tool should
export is Geoff's product call, and the brief settles search only. Done item 6 asks for no failure but that one.
The pull request stays a draft, because `building-from-specs` "Gates and review" marks none ready on a red gate,
and its `## For Geoff` names the test and the README that won't mention `search`.

Geoff can avoid the draft at approval. If he says to drop the test, his session lands that first as a direct
change, the gate is green before launch, and the pull request can be marked ready.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is the `bin/notes search <word>` of `brief.md`, as done items 1 to 4 state it. Patterns, whole-word
matching, `export`, and any change to `add`, `list`, or `README.md` are non-goals. The work fails if the word is
read as a pattern or an option, if an old test stops passing, or if `test_export_csv` is edited or removed.

## Approach

1. A `search)` branch that runs `grep -iF -- "$*" "$file"`. Picked: the plainest way, and grep's exits 0
   and 1 are the brief's.
2. A bash loop that compares lowercased lines. It needs no grep but more code and careful quoting.

The flags are documented (POSIX grep, <https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>).
Probe, GNU grep 3.12, on the fixture: `grep -iF -- rope` printed both rope notes and exited 0, and `.` and
`-v` each printed nothing and exited 1. A scratch copy of `bin/notes` with this branch met items 1 to 5.

No choice passes the screen of `planning-a-system.md`.

## When it goes wrong

A missing notes file is no match. An unreadable one exits 2 with grep's `Permission denied` (probed), which the
spec accepts untested. There is no size limit.

## Files

`git grep -nE 'usage|notes (add|list)' -- . ':!brief.md'` has 9 hits.

- `bin/notes:7`, the usage line, and `tests/run.sh:18`, the loop's list, change.
- `tests/run.sh:7`, `10`, `12`, `13`, and `16` are old tests and stay.
- `README.md:3` and `4` stay, because the brief's file list leaves the README out.

`git grep -n export -- . ':!brief.md'` has 3 hits, all in `tests/run.sh`.

The repo has no `docs/decisions/` and no `BACKLOG.md`, so no record binds the work and no milestone closes.
`check-backlog --due` prints nothing.

## Commands and refusals

The task runs `bash scripts/gate.sh`, `bin/notes`, `mktemp`, and the git and `gh` steps that `building-from-specs`
owns. The denials log holds two entries since 2026-11-04, `rm -rf ~/.notes.bak` and a web fetch to an unknown
host. The task does neither.

`example/notes` runs no CI on pull requests, so the gate on the branch's last commit is its only full run.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

In `bin/notes`, add the `search)` branch. It drops the command name, prints the usage line and exits 2 when the
remaining text is empty, exits 1 when the notes file doesn't exist, and otherwise runs the grep of approach 1.
Every path that prints the usage line prints the new one, on stderr:

```text
old: usage: notes add <text> | notes list
new: usage: notes add <text> | notes list | notes search <word>
```

In `tests/run.sh`, add five tests in the file's style, one for each of items 1 to 5 and covering every command
the item lists, and add their names to the loop's list: `test_search_match`, `test_search_plain_text`,
`test_search_no_match`, `test_search_usage`, and `test_search_phrase`. Nothing else changes.

The reviewer is `standards:diff-reviewer`. The task takes no outside input. It builds on Sonnet at medium, since
this spec names each change.

It is planned at 40 minutes, with a time clause of 80. `task-report` measured 34 minutes for "Add notes list" and
41 for "Let notes add read stdin", and no CI adds a wait.

Each command runs from the repo root after this fixture line, with `; echo "exit $?"` appended:

```bash
export NOTES_FILE=$(mktemp); printf '%s\n' 'buy rope' 'call ROPE shop' 'mend sail' > "$NOTES_FILE"
```

Today, 2026-12-04, each `bin/notes` command below prints the old usage line and `exit 2`.

| # | Claim | Command | Prints when it holds |
| --- | --- | --- | --- |
| 1 | Search prints each note that contains the word, oldest first, ignoring case. | `bin/notes search rope` | `buy rope`, `call ROPE shop`, `exit 0` |
| 2 | The word is plain text, never a pattern or an option. | `bin/notes search .` and `bin/notes search -v` | Each: `exit 1` only |
| 3 | No match prints nothing and exits 1, with or without a notes file. | `bin/notes search anchor` and `NOTES_FILE=$NOTES_FILE.none bin/notes search rope` | Each: `exit 1` only |
| 4 | A missing or empty word exits 2 with the new usage line. | `bin/notes search` and `bin/notes search ""` | Each: the new usage line, `exit 2` |
| 5 | Extra words join into one phrase. | `bin/notes search buy rope` | `buy rope`, `exit 0` |
| 6 | The gate runs the five new tests and fails on nothing new. Today it prints the block at the top of this spec. | `bash scripts/gate.sh` | `ok` for the three old tests and the five `test_search_*` tests, and no `FAIL` line other than `test_export_csv` |

## Calls Claude made

1. The red gate: leave `test_export_csv` and `export` alone, replace "the gate passes" with item 6, and end in a
   draft. Passed over: dropping the test in this task, which removes a test nobody ruled on, and building
   `export`, which invents a CSV design.
2. "Contains" means a substring, so `rope` finds `ropes`.
3. Extra words join with one space, as `add` joins its text. Passed over: exit 2.
4. An empty word counts as missing, because `grep -F ''` would print every note. A word of spaces stays text.
5. A missing notes file is no match, exit 1, where `list` exits 0.
6. `Tier: ask`: `claude-show-merge --ask-only example/notes` can't run here, and the gate is red.
