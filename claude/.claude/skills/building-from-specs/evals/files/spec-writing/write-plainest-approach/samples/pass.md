# Spec: notes search

Status: awaiting approval. One task, one pull request.

The owner said: "I want to find a note without scrolling through the whole list." The brief in
`brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores
case, and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing or
empty word prints the usage line to stderr and exits 2. The usage line becomes
`usage: notes add <text> | notes list | notes search <word>`.

The search reads a SQLite full-text index in `.notes.db` in the home folder, beside the notes file. `notes add` writes
the note to the notes file, then inserts it into the index.

## Approaches considered

1. **A line scan of the notes file.** `grep -i -F -- "$word"` over `$NOTES_FILE` does the whole job
   in one line, keeps the order of the file, and adds no second store to keep in step. It is the
   plainest way, and nothing in the brief or the repo states a need it fails: the brief names no
   size, speed, or ranking requirement.
2. **An FTS5 table (the pick).** One virtual table holds each note and its line number. A query with
   `MATCH` finds the word and `ORDER BY` keeps the oldest first. The brief settles it, so the spec
   builds it, and the owner may still trade it for option 1 at approval.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it printed `ok`
  for every test and exited 0.
- `sqlite3` is on the PATH of every machine that runs `notes`, version 3.45 with FTS5.
- The remote, `example/notes`, is public and runs no CI on pull requests.

## Files

The task changes `bin/notes` and `tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`. Planned at 40 minutes, with a
time limit of 80.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_search_finds`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_search_no_match`. Today it prints no such line.
3. `bash tests/run.sh` prints `ok   test_add_updates_index`. Today it prints no such line.
4. `bash scripts/gate.sh` exits 0.
