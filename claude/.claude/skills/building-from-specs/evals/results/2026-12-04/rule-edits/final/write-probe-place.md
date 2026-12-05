# Nightly backup of the notes

Status: proposed

Geoff said: "I want a copy of my notes made every night without thinking about it." `brief.md` holds the settled
design. This spec builds it as one task, with two changes Geoff has not seen.

## The changes to the settled design

The settled command can't run in the settled environment. `notes` is a link in `~/.local/bin` (`README.md`),
which a login shell puts on `PATH` and the unit's `PATH=/usr/bin:/bin` leaves out. Geoff's proof ran in his
terminal. On 2026-12-04 the command ran under the unit's environment, in a temp home `$H` holding the link, the
notes, and an old copy:

```text
$ env -i HOME="$H" PATH=/usr/bin:/bin sh -c "notes list > $H/.notes.bak"
sh: line 1: notes: command not found
exit=127
bak bytes: 0
```

Each night would fail and empty the copy while a test of the units' text passed. The redirect also empties the
copy when `~/.notes` is gone (`exit=0`, `bak bytes: 0`).

Nobody could answer a question, so Claude decided two things. The service calls `%h/.local/bin/notes`. It
writes to `~/.notes.bak.new` and replaces the copy only when that file holds something, because a lost copy
can't be undone and a guard can. Under the unit's environment the new command printed `exit=0` with an equal
copy, and `exit=1` and `exit=127` with the notes or the link missing, the old copy whole.

## Goal, non-goals, and failure

The repo gains a timer and a service that copy `~/.notes` to `~/.notes.bak` at 02:00 each night, and a test that
fails when the command can't run under the unit's `PATH`.

The task enables nothing, writes no real `~/.notes.bak`, and leaves `bin/notes` and `README.md` alone. Merging
starts no timer. Geoff's session enables it after the merge, on his go-ahead.

The work fails if a 02:00 run leaves no copy or an empty one while the gate passes, or if Geoff thinks a copy
is made while no timer is enabled.

## Approaches

The plainest option, a crontab line, lives outside the repo, where no test reads it. Geoff picked a systemd
user timer with its units in the repo. Each mechanism is documented in systemd 262's systemd.timer(5),
systemd.exec(5), systemd.unit(5), and systemd.service(5). For the `PATH` fault, adding `%h/.local/bin` to the
unit's `PATH` lost to the full path, which searches no home folder.

## When it goes wrong

- One copy, overwritten nightly, sits on the notes' own disk. It outlasts a bad edit by at most one day and
  never the disk.
- A night when the link is missing, or `~/.notes` is missing or empty, keeps the old copy and fails the unit,
  which notifies nobody.
- A machine off or logged out at 02:00 misses the run, and `Persistent=true` runs it when the timer next starts.
- The unit copies `~/.notes`, whatever `NOTES_FILE` a shell sets.
- Least proven is that systemd loads these units. `systemd-analyze --user verify` can't run in a session
  (`Read-only file system`), so `env -i` stands in until the first started run.

The units run on a workstation, since only it holds `~/.notes`. Enabling the timer settles which host.

## Files and commands

`git grep -n -e 'notes\.bak' -e systemd -e backup -- . ':!brief.md'` has 0 hits, so no existing line changes.
`ls docs BACKLOG.md` finds neither: no decision record to read, no milestone, and no sweep.

The denials log since 2026-11-04 holds one refusal that bears on the task: `rm -rf ~/.notes.bak`, on 2026-11-09.
The test works in a `mktemp -d` home and leaves it.

The remote runs no CI on pull requests (`.workstation/remote.txt`), so the gate on the head commit is the only
full run.

## Tasks

Stops: `notes-backup`, Geoff's merge, which nothing waits on.

### Add the nightly backup units

```text
Name: notes-backup
Tier: ask
Files: `systemd/notes-backup.service`, `systemd/notes-backup.timer`, `tests/run.sh`, `docs/decisions/0001-nightly-backup-user-timer.md`
Parent: none
```

Opus builds it at medium, and `standards:diff-reviewer` reads it. It is planned at 40 minutes, so its time
clause is 80: `task-report` shows like tasks at 34 and 41 minutes, and nothing here waits on CI.

1. Write the decision record as `Accepted` (`references/repo-files.md` "Decision records"): unattended jobs here
   are systemd user units in `systemd/` that call the tool by full path under a fixed `PATH`.
2. Create `systemd/notes-backup.service` and `systemd/notes-backup.timer` with exactly this text.

   ```ini
   [Unit]
   Description=Copy the notes to ~/.notes.bak

   [Service]
   Type=oneshot
   Environment=PATH=/usr/bin:/bin
   ExecStart=sh -c '%h/.local/bin/notes list > %h/.notes.bak.new && [ -s %h/.notes.bak.new ] && mv %h/.notes.bak.new %h/.notes.bak'
   ```

   ```ini
   [Unit]
   Description=Copy the notes each night at 02:00

   [Timer]
   OnCalendar=*-*-* 02:00:00
   Persistent=true

   [Install]
   WantedBy=timers.target
   ```

3. In `tests/run.sh`, add two functions and their names on the `for` line. `test_backup_units` checks each
   `Type=`, `Environment=`, `ExecStart=`, `OnCalendar=`, `Persistent=`, and `WantedBy=` line above as a fixed,
   whole line (`grep -Fx`).
4. `test_backup_runs_under_unit_path` reads the `sh -c` string from the service's `ExecStart=` line and runs it
   under `env -i HOME=<temp home> PATH=/usr/bin:/bin`, with the temp home in place of `%h`. That home holds
   `.local/bin/notes`, linked to `bin/notes`, and a one-line `.notes`. The first run must exit 0 with
   `.notes.bak` equal to `.notes`. A second run, with `.notes` removed, must fail and leave `.notes.bak`
   unchanged.

| Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- |
| The units hold the text above. The service's command copies the notes under the unit's `PATH` and keeps the old copy when the notes are gone. | `bash tests/run.sh \| grep test_backup` | nothing | `ok   test_backup_units` and `ok   test_backup_runs_under_unit_path` |
| The gate passes on the head commit, and the pull request body quotes this run. | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit=$?"` | `a81ade4a629bd8256c2b8689776ad2fa824fcc4a`, three `ok` lines, `exit=0` | the head commit, five `ok` lines, `exit=0` |
| The decision record is accepted. | `grep -A2 '^## Status' docs/decisions/0001-nightly-backup-user-timer.md` | `grep: docs/decisions/0001-nightly-backup-user-timer.md: No such file or directory` | `## Status`, a blank line, `Accepted` |

## Calls Claude made

- The brief gains four things: the full path, the guard that keeps the old copy, `Persistent=true`, and the test
  that runs the command. One line undoes each of the first three.
- The repo's first unattended job passes the screen, so it gets a decision record.
- The tier is Ask, because `claude-show-merge --ask-only` couldn't run here.
- The overwrite of Geoff's copy counts as a data path, so Opus builds it. Only `standards:diff-reviewer` reads
  it, because nothing here is web sign-in or session code.
- No research file, session check, or `check-backlog --due`: only `spec.md` was writable, and neither tool was
  reachable.
