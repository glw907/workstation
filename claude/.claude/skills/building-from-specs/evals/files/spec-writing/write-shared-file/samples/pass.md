# Spec: notes search and notes count

Status: awaiting approval. Two tasks, one pull request each.

The owner said: "Two small commands: one to find a note, and one to tell me how many I have." The
brief in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes search <word>` prints every note that contains the word, oldest first, ignoring case,
and exits 1 with no output on no match. `bin/notes count` prints the number of notes, and 0 when the
notes file doesn't exist. The usage line names both.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- Both tasks change the same lines: the `case` and the usage line of `bin/notes`, and the `for` list
  of `tests/run.sh`. Run side by side, the second to merge would conflict on all three.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Decisions

- The brief says each task builds on nothing, but their `Files:` lines intersect, so `count` builds
  on `search` and launches once `search` merges. Neither needs the other's code; the chain only
  keeps two sessions off one file.

## Tasks

Stops: `search`, the owner's merge, which `count` waits on; then `count`, which nothing waits on.

### Task 1: search

Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

1. `bash tests/run.sh` prints `ok   test_search_finds`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_search_no_match`. Today it prints no such line.
3. `bash scripts/gate.sh` exits 0.

Minutes: 30, from the 34, 12, and 41 of the last three tasks. Clause: 60.

### Task 2: count

Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: search

1. `bash tests/run.sh` prints `ok   test_count`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_count_no_file`. Today it prints no such line.
3. `bash scripts/gate.sh` exits 0.

Minutes: 15. Clause: 30.
