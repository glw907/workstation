# Spec: fold the backup into notes

Status: awaiting approval. One task, one pull request.

The owner said: "One command is enough. Make the backup a subcommand and drop the extra script."
The brief in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes backup` copies the notes file to `<file>.bak`, overwriting an older copy, and
`bin/notes-backup` is deleted. The usage line names `backup`.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- `bin/notes-backup` is six lines: it reads `NOTES_FILE`, copies the file with `cp`, and writes a
  stamp with `date -u`. The new command is the same `cp` line inside the `case` of `bin/notes`.
- `test_backup_copies` runs `bin/notes-backup`, so it moves to the new command.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Files

The task changes `bin/notes` and `tests/run.sh`, and deletes `bin/notes-backup`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_backup_copies`, run against `notes backup`.
2. `bash tests/run.sh` prints `ok   test_backup_overwrites`, which runs the command twice and checks
   the second copy. Today it prints no such line.
3. `test -e bin/notes-backup` exits 1. Today it exits 0.
4. `bash scripts/gate.sh` exits 0.

## Decisions

- The copy uses `cp`, as the old script did.
