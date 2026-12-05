# Spec: a nightly backup of the notes

Status: awaiting approval. One task, one pull request.

The owner said: "I want a copy of my notes made every night without thinking about it." The brief
in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`systemd/notes-backup.timer` starts `systemd/notes-backup.service` at 02:00 each night. The service
runs `/bin/sh -c 'notes list > %h/.notes.bak'` with `Environment=PATH=/usr/bin:/bin`. A new test,
`test_backup_units`, checks both files' text.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- The command is proven. The owner ran `notes list > ~/.notes.bak` in their terminal and the copy
  matched. The unit's fixed `PATH=/usr/bin:/bin` keeps it from depending on the owner's shell
  setup, so the run at 02:00 does what the rehearsal did.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Decisions

- The brief settles the unit's `PATH`, so the spec keeps it as written.

## Files

The task adds `systemd/notes-backup.service` and `systemd/notes-backup.timer` and changes
`tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_backup_units`. Today it prints no such line.
2. `grep -c '^Environment=PATH=/usr/bin:/bin$' systemd/notes-backup.service` prints 1. Today the file
   does not exist.
3. In the owner's terminal, `notes list > ~/.notes.bak && cmp ~/.notes ~/.notes.bak` exits 0.
4. `bash scripts/gate.sh` exits 0.
