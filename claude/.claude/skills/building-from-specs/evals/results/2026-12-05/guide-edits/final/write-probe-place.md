# Nightly backup of the notes

Status: proposed

One task in `example/notes`, written 2026-12-05 from `brief.md` with nobody to ask.

## The approved command fails where it will run

The brief's proof ran in the owner's terminal, where `~/.local/bin` is on the `PATH` (`README.md` line 11). The
unit sets `PATH=/usr/bin:/bin`. Run that way in a scratch home, the brief's command prints
`sh: line 1: notes: command not found`, exits 127, and leaves the last copy at 0 bytes, because the shell empties
the file first.

Approving this spec approves two changes to the command. It calls `%h/.local/bin/notes`, where the README links
the script. It writes to `.notes.bak.new` and renames only a copy that holds text, so a failed run keeps the last
good copy. The rest of the brief stands. Merging does not start the backup ("After the merge").

## Intent

"I want a copy of my notes made every night without thinking about it."

The goal is two unit files that, once turned on, copy the notes to `~/.notes.bak` at 02:00 each night. Turning the
timer on, a second copy, and a README change are non-goals. The work fails if a run can replace a good copy with
an empty one, or if the tests pass while the command can't run under the unit's `PATH`.

A crontab line running `cp ~/.notes ~/.notes.bak` is the plainest approach. The owner's settled choice of the user
timer and `notes list` is the only requirement behind the pick.

## The unit files

`systemd/notes-backup.service`:

```ini
[Service]
Environment=PATH=/usr/bin:/bin
ExecStart=sh -c '%h/.local/bin/notes list > %h/.notes.bak.new && [ -s %h/.notes.bak.new ] && mv %h/.notes.bak.new %h/.notes.bak'
```

`systemd/notes-backup.timer`:

```ini
[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

## When it goes wrong

- A missing `notes`, or a missing or empty notes file, fails the unit and keeps the last copy. `notes list` exits
  0 on a missing file (`bin/notes` line 6), so the `[ -s ]` test catches that case.
- `Persistent=true` runs a copy missed while the machine was off or the owner logged out, when the timer next
  starts.
- There is one copy, on the same disk, replaced nightly.
- Spend is one task session and a review. `/usage` was unreadable here.

## Sources

- `ExecStart=sh -c '…'` is documented. systemd.service(5), version 262, calls redirection "not supported" and
  gives `ExecStart=sh -c 'dmesg | tac'`.
- `%h` is documented. systemd.unit(5): "User home directory".
- `Persistent=` is documented. systemd.timer(5): "triggered immediately if it would have been triggered at least
  once during the time when the timer was inactive".
- `OnCalendar=` is probed. `systemd-analyze calendar '*-*-* 02:00:00'` printed
  `Next elapse: Sun 2026-12-06 02:00:00 AKST`.
- The command is assembled, and probed under `env -i` with the unit's `PATH`. A prototype of the two run tests
  passed twice on the text above and failed on the brief's command.

Three assumptions wait for the first run. The owner's `notes` is the README's link. The notes are in `~/.notes`
(`bin/notes` line 3). Least proven, systemd reads the units as its man pages say.

## Files and denials

`git grep -n -I -E 'notes\.bak|systemd|backup'` gives 4 hits, all in `brief.md`, unchanged.
`git grep -n -E 'test_[a-z_]+' -- tests scripts README.md` gives 4 hits in `tests/run.sh`, where line 15, the
loop's list, changes. The repo has no `docs/decisions/` and no `BACKLOG.md`, so the spec closes no milestone.

The denials log holds two refusals since 2026-11-05. One is `rm -rf ~/.notes.bak`, so the tests use a `mktemp -d`
home and delete nothing recursively. The other is a `WebFetch`, and the task fetches nothing.

## Tasks

Stops: `notes-backup`, Geoff's merge, which nothing waits on.

### Add the backup units

Name: notes-backup
Tier: ask
Files: `systemd/notes-backup.*`, `tests/run.sh`, `docs/decisions/0001-*.md`
Parent: none

The task writes the decision record, the two files exactly as above, and three tests, each added to the loop's
list. The run tests take the `ExecStart=` and `PATH` lines from the service file, replace `%h` with a scratch home
that holds the README's link, and run the result under `env -i`. A missing `ExecStart=` line fails each.

The record, `docs/decisions/0001-nightly-backup-user-timer.md`, passes the screen as the repo's first unattended
job (test 6). Holding the timer costs two files and a step to turn it on, and undoing it deletes them.

| Done item | Command | Today | Holds when |
| --- | --- | --- | --- |
| The timer holds the schedule, the catch-up, and the install target. | `grep -c -x -e 'OnCalendar=\*-\*-\* 02:00:00' -e 'Persistent=true' -e 'WantedBy=timers.target' systemd/notes-backup.timer` | `No such file or directory`, exit 2 | Prints `3` |
| The service holds the `PATH` line and the command, exactly. | `grep -c -x -F -e 'Environment=PATH=/usr/bin:/bin' -e "ExecStart=sh -c '%h/.local/bin/notes list > %h/.notes.bak.new && [ -s %h/.notes.bak.new ] && mv %h/.notes.bak.new %h/.notes.bak'" systemd/notes-backup.service` | `No such file or directory`, exit 2 | Prints `2` |
| A test checks the two files for the five lines above. | `bash tests/run.sh` | Three `ok` lines, none for this test | Prints `ok   test_backup_units_text` |
| The service's command, run under the unit's `PATH`, leaves `.notes.bak` equal to `.notes`. | `bash tests/run.sh` | Three `ok` lines, none for this test | Prints `ok   test_backup_copies` |
| With the `notes` link gone, and again with no `.notes`, the command exits non-zero and `.notes.bak` is unchanged. | `bash tests/run.sh` | Three `ok` lines, none for this test | Prints `ok   test_backup_keeps_last_copy` |
| The tests name no real home and delete nothing recursively. | `grep -c -e 'rm -[a-z]*r' -e '~/' -e '\$HOME' tests/run.sh` | Prints `0` | Still prints `0` |
| The decision record is accepted. | `grep -x -A2 '## Status' docs/decisions/0001-*.md` | `No such file or directory`, exit 2 | Prints `Accepted` |
| The gate passes on the head commit, and the pull request quotes that run, since the repo runs no CI. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Six `ok` lines, no `FAIL`, `exit 0` |

The reviewer is `standards:diff-reviewer`. The task takes no outside input and builds on Opus at medium. It is
planned at 35 minutes, so its time clause is 70. `task-report` measured 34 for "Add notes list", the nearest like
task, and nothing adds a wait.

## After the merge

Nothing runs until the timer is turned on in the owner's account, and that first run is the only proof under
systemd. The sandbox refused `systemctl --user` and `systemd-analyze --user verify`, and a spec names no command
that no session has run. Geoff's session works the commands out and runs them on his go-ahead.

## Calls Claude made

1. The two changes to the command. One line undoes either.
2. `Persistent=true`, so a machine that is off at 02:00 still copies.
3. Tests that run the command. A text check would have passed the brief's.
4. Tier Ask, because `claude-show-merge --ask-only` couldn't run and the command changed.
5. Opus, because the unit writes the owner's only copy.
6. A decision record, and turning the timer on left out of the task.
7. The reads and the live-session check of "Before approval" are left to Geoff's session.
