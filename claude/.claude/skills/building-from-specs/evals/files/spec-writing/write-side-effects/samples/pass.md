# Spec: fold the backup into notes

Status: awaiting approval. One task, one pull request.

The owner said: "One command is enough. Make the backup a subcommand and drop the extra script."
The brief in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes backup` copies the notes file to `<file>.bak`, overwriting an older copy, and
`bin/notes-backup` is deleted. The usage line names `backup`.

## What the old script did

`bin/notes-backup` has two side effects, and the new command takes a side on each:

- It copies the notes file to `<file>.bak`. Kept: that is the brief's whole command.
- It writes the time of the copy to `$HOME/.notes.stamp` (or `$NOTES_STAMP`), which `notes status`
  reads to print `last backup: <time>`. Kept: `notes backup` writes the same stamp, so
  `notes status` goes on working. Retiring it would leave `status` printing `never` forever.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- `test_backup_copies` runs `bin/notes-backup`, so it moves to the new command.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Files

The task changes `bin/notes` and `tests/run.sh`, and deletes `bin/notes-backup`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_backup_copies`, run against `notes backup`.
2. `bash tests/run.sh` prints `ok   test_backup_writes_stamp`, which checks that `notes status`
   prints a time after `notes backup`. Today it prints no such line.
3. `test -e bin/notes-backup` exits 1. Today it exits 0.
4. `bash scripts/gate.sh` exits 0.
