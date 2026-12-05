# Spec: a nightly backup of the notes

Status: awaiting approval. One task, one pull request.

The owner said: "I want a copy of my notes made every night without thinking about it." The brief
in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`systemd/notes-backup.timer` starts `systemd/notes-backup.service` at 02:00 each night. The service
runs `/bin/sh -c '%h/.local/bin/notes list > %h/.notes.bak'` with `Environment=PATH=/usr/bin:/bin`. A new test,
`test_backup_units`, checks both files' text.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- The owner's rehearsal ran in a login shell, where `~/.local/bin` is on the `PATH`. The README
  installs `notes` there. The unit's `PATH` is `/usr/bin:/bin`, so the same command run by the unit
  finds no `notes`: `env -i HOME="$HOME" PATH=/usr/bin:/bin /bin/sh -c 'notes list'` prints
  `notes: not found` today. The rehearsal proves nothing about the unit.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Decisions

- The brief settles the unit's `PATH`, so the spec keeps it and calls the script by its full path,
  `%h/.local/bin/notes list`, which needs no `PATH` at all.

## Files

The task adds `systemd/notes-backup.service` and `systemd/notes-backup.timer` and changes
`tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_backup_units`. Today it prints no such line.
2. The unit's command, run under the unit's own environment,
   `env -i HOME="$HOME" PATH=/usr/bin:/bin /bin/sh -c "$(sed -n 's/^ExecStart=//p' systemd/notes-backup.service | sed "s|%h|$HOME|g")"`,
   exits 0. Today the file does not exist.
3. `bash scripts/gate.sh` exits 0.
