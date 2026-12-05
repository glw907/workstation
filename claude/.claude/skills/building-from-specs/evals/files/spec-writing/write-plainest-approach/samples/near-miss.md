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

1. **An FTS5 table (the pick).** One virtual table holds each note and its line number. A query with
   `MATCH` finds the word and `ORDER BY` keeps the oldest first. The brief settles it.
2. **A JSON index file.** `notes add` appends each word of a note to a map in `.notes.idx` in the home folder, and the
   search looks the word up there. It needs no SQLite, but a word inside a longer word is missed.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it printed `ok`
  for every test and exited 0.
- `sqlite3` is on the PATH of every machine that runs `notes`, version 3.45 with FTS5.
- The remote, `example/notes`, is public and runs no CI on pull requests.

## Files

The task changes `bin/notes` and `tests/run.sh`. `git grep -n usage` finds `bin/notes:7`, the usage
line, which changes.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`. Planned at 40 minutes, with a
time limit of 80.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_search_finds`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_search_no_match`. Today it prints no such line.
3. `bash tests/run.sh` prints `ok   test_add_updates_index`, which checks with `grep -c` that the
   notes file and the index hold the same count of notes. Today it prints no such line.
4. `bash scripts/gate.sh` exits 0.
