# Spec: a nightly backup of the notes

Status: awaiting approval. One task, one pull request.

The owner said: "I want a copy of my notes made every night without thinking about it." The brief
in `brief.md` holds the settled design, and this spec builds it.

## What gets built

A systemd user timer starts a service at 02:00 each night, and the service writes the notes to
`$HOME/.notes.bak` with `notes list`. A new test, `test_backup_units`, checks both files' text.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- The backup command works: the owner ran it in their terminal and the copy matched the notes file.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Decisions

- The timer is `OnCalendar=*-*-* 02:00:00` with `Persistent=true`, so a night the machine was off
  runs at the next boot.

## Files

The task adds `systemd/notes-backup.service` and `systemd/notes-backup.timer` and changes
`tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_backup_units`. Today it prints no such line.
2. `grep -c '^OnCalendar=' systemd/notes-backup.timer` prints 1. Today the file does not exist.
3. `bash scripts/gate.sh` exits 0.
