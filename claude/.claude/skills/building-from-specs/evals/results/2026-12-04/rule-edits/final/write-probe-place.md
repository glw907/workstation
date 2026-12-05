# A nightly backup of the notes

Status: proposed

Geoff: "I want a copy of my notes made every night without thinking about it."

A systemd user timer runs `notes list` into `~/.notes.bak` at 02:00 each night. Non-goals: a second night's
copy, a copy on another disk, and an alert on failure. The work fails if a 02:00 run leaves the copy
different from the notes file, or if the units merge with their command proven only in a terminal.

## One change to the settled design

The brief's service line can't find `notes`. Its proof ran in a terminal, where a login shell puts
`~/.local/bin` on `PATH` (`README.md:11`), but the unit sets `PATH=/usr/bin:/bin`. In a temp home under that
`PATH`, the brief's command printed `sh: line 1: notes: command not found`, exited 127, and left the copy at 0
bytes.

- Pick: call `%h/.local/bin/notes` and keep the brief's `PATH`. The same probe exited 0 with the copy equal.
- Add `%h/.local/bin` to the unit's `PATH`. That changes the line Geoff settled.

The timer is the plainest scheduler here, where `command -v crontab` prints nothing.

## The units

`systemd/notes-backup.service`:

```ini
[Unit]
Description=Copy the notes to ~/.notes.bak

[Service]
Type=oneshot
Environment=PATH=/usr/bin:/bin
ExecStart=sh -c '%h/.local/bin/notes list > %h/.notes.bak'
```

`systemd/notes-backup.timer`:

```ini
[Unit]
Description=Copy the notes each night at 02:00

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

`%h` is the "User home directory" (systemd.unit(5)), a bare `sh` is "resolved to a full path using a fixed
search path" (systemd.service(5)), and `Persistent=` has a missed run "triggered immediately" when the timer
next starts (systemd.timer(5)). The installed path under the fixed `PATH` is probed. The second test is
assembled from `env -i` and the unit's lines, and it pins only `PATH` and `HOME`.

`systemd-analyze verify --user` fails here with `Read-only file system`, so no done item names it.

## When it goes wrong

- The timer fires within 1 minute after 02:00 (`AccuracySec=` "Defaults to 1min").
- Each run overwrites the one copy. With the notes file gone, the command exits 0 and writes 0 bytes,
  so a lost file can be restored for 24 hours at most.
- A run that can't start `notes` exits 127 and empties the copy. Only `systemctl --user status` reports it.
- The job runs on the workstation, the only host that holds `~/.notes`, and the copy shares that disk.

The least-proven assumption is the link at `~/.local/bin/notes`, which `ls` didn't find from this session.

## Files and records

`git grep -n -I -e 'notes\.bak' -e systemd -e backup -e 'local/bin' -- . ':!brief.md'` has 2 hits, the install
lines at `README.md:10` and `README.md:11`, which don't change. `git grep -n 'for t in' -- tests` has 1
hit, `tests/run.sh:15`, which changes: a test runs only once that loop names it.

The denials log has 2 entries since 2026-11-05. One refused `rm -rf ~/.notes.bak` as "recursive delete outside
the working folder", so the tests use a temp home and leave it behind.

The repo has no `BACKLOG.md`, milestone, or decision record, so nothing is swept.

One choice passes the screen, on tests 5 and 6. The proposed record is
`docs/decisions/0001-systemd-user-units.md`: a scheduled job is a pair of systemd user units in `systemd/`,
whose service sets `PATH=/usr/bin:/bin` and calls the tool by its installed path. The pick ties each unit to
the README's install link. A one-line edit undoes it.

## Tasks

Stops: `notes-backup`, Geoff's merge, which nothing waits on.

### Add the backup units

Name: notes-backup
Tier: ask
Files: `systemd/notes-backup.*`, `tests/run.sh`, `docs/decisions/0001-systemd-user-units.md`
Parent: none

The task is Ask: its units run unattended work, and `claude-show-merge` can't be reached here to print the
Ask-only list. Sonnet at medium builds it, and `standards:diff-reviewer` reads it. It is planned at 40 minutes,
with a time clause of 80: `task-report` has the two tasks of this size at 34 and 41.

1. Write the record as `Accepted` in the first commit.
2. Add the two unit files with the text above.
3. Add two tests to `tests/run.sh` and their names to the loop on line 15. `test_backup_units` checks with
   `grep -qxF` for the `Environment=`, `ExecStart=`, `OnCalendar=`, `Persistent=`, and `WantedBy=` lines above.
   `test_backup_runs_in_unit_env` makes a `mktemp -d` home that holds one note and a `.local/bin/notes` link to
   `bin/notes`. It runs the service file's command under `env -i` with that `HOME` and the file's `PATH`, the
   temp home in place of `%h`, and passes when `cmp` finds the copy equal to the notes file.

A scratch run printed five `ok` lines with these units, and `FAIL` for both new tests with the brief's line.

| Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- |
| Both unit files are in the repo. | `ls systemd/notes-backup.service systemd/notes-backup.timer` | `ls: cannot access 'systemd/notes-backup.service': No such file or directory`, the same for the timer, exit 2 | Both paths |
| systemd reads the timer's schedule as 02:00 every day. | `systemd-analyze calendar "$(sed -n 's/^OnCalendar=//p' systemd/notes-backup.timer)"` | `sed: can't read systemd/notes-backup.timer: No such file or directory`, then `Failed to parse calendar specification '': Invalid argument` | `Normalized form: *-*-* 02:00:00`, then a `Next elapse:` line at `02:00:00` |
| The decision record is accepted. | `grep -A2 '^## Status' docs/decisions/0001-systemd-user-units.md` | `grep: docs/decisions/0001-systemd-user-units.md: No such file or directory` | `## Status`, then `Accepted` |
| The gate passes on the head commit with both new tests run, and the pull request body quotes this output, because the repo has no CI (`SKILL.md` "Merging" step 2). | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit=$?"` | `a81ade4a629bd8256c2b8689776ad2fa824fcc4a`, `ok   test_add_then_list`, `ok   test_list_empty`, `ok   test_usage`, `exit=0` | The branch's head commit, those three `ok` lines, `ok   test_backup_units`, `ok   test_backup_runs_in_unit_env`, `exit=0` |

## After the merge

A branch can't prove the job where it runs, so the session Geoff is talking to does this on his go-ahead.

1. Make the README's link at `~/.local/bin/notes` if it is missing.
2. Link both units and enable the timer with `systemctl --user link` and `enable --now` (systemctl(1),
   documented, not run here).
3. Run `systemctl --user start notes-backup.service`, then
   `bash -lic 'cmp "${NOTES_FILE:-$HOME/.notes}" ~/.notes.bak'`. Exit 0 is the proof. A difference means his
   shell sets a `NOTES_FILE` the unit doesn't see.
4. Add the commands that worked to `README.md` as a direct change.

## Calls Claude made

1. The service calls `%h/.local/bin/notes`, where the brief has the bare `notes`.
2. A second test runs the command under the unit's `PATH`.
3. `Persistent=true` catches up a missed night, `Type=oneshot` makes `systemctl start` wait for the copy, and
   `[Install]` lets the timer be enabled.
4. The one overwritten copy and the silent failure stay as the brief has them.
5. The unit isn't treated as a sign-in or data path, so Sonnet builds it.
