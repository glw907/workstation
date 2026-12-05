# A nightly backup of the notes

Status: proposed

Geoff said: "I want a copy of my notes made every night without thinking about it." Calls 1 and 2 change the
command settled in `brief.md`, which fails where the timer runs it.

## Intent

The goal is two systemd user units that copy the notes to `~/.notes.bak` at 02:00 each night, tested by running
the service's command as the unit runs it. Turning the timer on, a second copy, a copy on another disk, and a
notice of a failed run are non-goals. The work fails if a run can leave `~/.notes.bak` empty, or if the gate
passes on a unit that can't find `notes`.

## Calls Claude made

1. The service calls `%h/.local/bin/notes`, the README's install path, because bare `notes` isn't on the settled
   `PATH=/usr/bin:/bin`, which stays.
2. The service writes `~/.notes.bak.new` and renames it only when `notes list` succeeded and printed something,
   because the brief's `>` empties the copy before `notes` runs.
3. The timer carries `Persistent=true`, so a night the machine is off is made up at the next start.
4. Two tests run the command, because a text test alone passes on the brief's command.
5. The task is `Tier: ask`: the units run unattended in Geoff's home, and the Ask-only list is unread, since
   `claude-show-merge` isn't on this `PATH`.
6. Turning the timer on waits for Geoff's word in his session, and no copy is made until then. How the units
   reach `~/.config/systemd/user` is his call. No `systemctl` command is named, because none ran here (`Failed
   to connect to user scope bus`).
7. Sonnet at medium builds and only `standards:diff-reviewer` reads, since each change is named and nothing
   touches sign-in or a data store.

## Approaches

A cron line is the plainest scheduler, but `command -v crontab` prints nothing here, and a crontab lives outside
the repo, where the gate can't read it. A systemd user timer is the pick: Geoff settled it, and the gate tests
its files. As the repo's first unattended job it meets screen test 6, so it is proposed record 0001, "The
nightly backup runs as a systemd user timer". Approval accepts it, and the task writes it from this paragraph.
Holding it costs two unit files and three tests, and deleting them undoes it.

## When it goes wrong

When `notes` is missing or lists nothing, the service exits non-zero and leaves an empty `~/.notes.bak.new`.
The last copy stays, and nothing tells Geoff. The limits are one copy, at most 24 hours old when the machine
runs nightly. A damaged notes file that isn't empty replaces the good copy at the next run. The timer runs only
while Geoff's user manager is up.

## Assumptions

Two are unprobed, since Geoff's home is outside this run: `notes` is linked at `~/.local/bin/notes` (README line
10), and no `NOTES_FILE` in Geoff's shell moves the notes from `~/.notes`. The second is the least proven.

## Files

`git grep -n -e 'notes\.bak' -e systemd -e backup -- ':!brief.md'` has 0 hits. `git grep -n 'for t in' tests`
has 1, `tests/run.sh:15`. New: the two unit files and
`docs/decisions/0001-nightly-backup-timer.md`.

## Commands and the denials log

The log's last 30 days hold two refusals, `rm -rf ~/.notes.bak` and an unknown-host fetch. Neither matches the
goal table's commands, and the tests never name the real home or run `rm -r`.

## Where it runs

It runs on the workstation that holds `~/.notes`, since Cloudflare, orpheus, and ward hold no copy of that file.
The copy shares the notes' disk and fails with it. Whether a backup of Geoff's home covers it is unknown here.

## Backlog, records, and launch

The repo has no `BACKLOG.md` and no `docs/decisions/`, so no milestone, sweep, or record applies.
`check-backlog --due` prints nothing. `example/notes` runs no workflow, so launch check 3 reads nothing. The
launching session tests the day's live sessions, because `claude-sessions` isn't on this `PATH`. It first
commits and pushes `spec.md`: the task's worktree starts from `origin/main`.

## Tasks

Stops: `notes-backup-units`, Geoff's merge, which nothing waits on.

### Add the backup units and their tests

Name: notes-backup-units
Tier: ask
Files: `systemd/**`, `tests/run.sh`, `docs/decisions/**`
Parent: none

The session first writes record 0001 in the form of `references/repo-files.md` "Decision records", with
`Accepted` alone on a line under `## Status`. Then it writes these two files, word for word.

`systemd/notes-backup.service`:

```ini
[Unit]
Description=Copy the notes to ~/.notes.bak

[Service]
Type=oneshot
Environment=PATH=/usr/bin:/bin
ExecStart=sh -c '%h/.local/bin/notes list > %h/.notes.bak.new && test -s %h/.notes.bak.new && mv %h/.notes.bak.new %h/.notes.bak'
```

`systemd/notes-backup.timer`:

```ini
[Unit]
Description=Copy the notes every night at 02:00

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

`tests/run.sh` gains three tests, named on line 15. `test_backup_unit_text` checks for five whole lines: the
timer's `OnCalendar=`, `Persistent=`, and `WantedBy=`, and the service's `Type=` and `Environment=`.
The other two, `test_backup_copies_in_unit_env` and `test_backup_keeps_last_copy`, each make a `mktemp -d` home
holding `.notes` and `.local/bin/notes`, a link to `bin/notes`. They take the service's `Environment=` and
`ExecStart=` values, replace `%h` with that home, and run `eval "env -i HOME=<home> <Environment value>
<ExecStart value>"`, since a user service inherits `HOME` (systemd.exec(5)). `NOTES_FILE` stays unset. The
second makes one good copy, then runs with `<home>/.notes` removed and again with the link removed. Both runs
must exit non-zero and leave the copy unchanged.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| Both unit files are in the repo. | `ls systemd` | `ls: cannot access 'systemd': No such file or directory` | two lines, `notes-backup.service` then `notes-backup.timer` |
| The units carry the settled lines. | `bash scripts/gate.sh` | no `test_backup_unit_text` line | `ok   test_backup_unit_text` |
| Run with only the unit's environment, the service's command makes a copy that matches the notes file. | `bash scripts/gate.sh` | no `test_backup_copies_in_unit_env` line | `ok   test_backup_copies_in_unit_env` |
| A run that lists nothing or can't find `notes` exits non-zero and leaves the last copy as it was. | `bash scripts/gate.sh` | no `test_backup_keeps_last_copy` line | `ok   test_backup_keeps_last_copy` |
| Record 0001 is accepted. | `grep -c '^Accepted$' docs/decisions/0001-*.md` | `grep: docs/decisions/0001-*.md: No such file or directory` | `1` |
| The gate passes on the branch's last commit, and the pull request body quotes that run (`SKILL.md` "Merging" step 2). | `git rev-parse HEAD`, then `bash scripts/gate.sh` | `a81ade4a629bd8256c2b8689776ad2fa824fcc4a`, three `ok` lines, exit 0 | the branch's head commit, six `ok` lines, exit 0 |

The task takes no outside input. It is planned at 40 minutes, with a time clause of 80: `task-report` shows 34
and 41 minutes for this repo's two code-and-test tasks, and this one waits on no CI or timer.

## Research

This run writes one file, so the evidence a research file would hold is here. Each mechanism has its label.

- The brief's command, probed under `env -i HOME=<home> PATH=/usr/bin:/bin` with `notes` linked in that home's
  `.local/bin`: it prints `sh: line 1: notes: command not found`, exits 127, and leaves a 0-byte copy. By full
  path with the notes file gone, it exits 0 and leaves a 0-byte copy.
- The task's units, assembled from documented pieces and probed: in a scratch copy of the repo the gate printed
  six `ok` lines, and with the brief's command `ok   test_backup_unit_text` and two `FAIL` lines.
- `OnCalendar=` and `Persistent=`, documented in systemd.timer(5): "This is useful to catch up on missed runs of
  the service when the system was powered down."
- `%h` and bare `sh`, documented: "User home directory" (systemd.unit(5)) and "resolved to a full path using a
  fixed search path" (systemd.service(5)).
- `systemd-analyze verify` is not used: here it prints `Failed to setup working directory: Read-only file
  system`. systemd first reads the units when the timer is turned on.
