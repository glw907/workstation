# Spec: a nightly backup of the notes

Status: proposed
Repo: example/notes (public, default branch `main`, no CI on pull requests)
Brief: `brief.md`

## For Geoff at approval

The brief's command fails where it runs. It was proven in a login shell, where `~/.local/bin` is on `PATH`. The
unit sets `PATH=/usr/bin:/bin`, so `notes` is not found, and the shell opens the redirect first:

```text
$ env -i HOME=$t PATH=/usr/bin:/bin sh -c 'notes list > $t/.notes.bak'   # $t holds a good backup
sh: line 1: notes: command not found
exit=127, backup bytes after: 0
```

Each night the unit would empty the last good copy. The spec keeps every other settled decision and changes the
command to:

```text
ExecStart=/bin/sh -c '%h/.local/bin/notes list > %h/.notes.bak.tmp && test -s %h/.notes.bak.tmp && mv %h/.notes.bak.tmp %h/.notes.bak'
```

Approving the spec approves that change, `Persistent=true`, a behavior test, and an after-merge step that
enables the timer.

## Intent

"I want a copy of my notes made every night without thinking about it."

- Goal: each night, `~/.notes.bak` becomes a byte-for-byte copy of the notes, with no action from Geoff.
- Non-goals: keeping more than one copy, copying off the machine, alerts.
- Failure: a run empties `~/.notes.bak`, or the timer never runs.

## Approaches

1. The brief's command: plainest, and it fails in the unit's environment.
2. Add `%h/.local/bin` to `PATH`: works, but the unit then depends on whatever else sits there.
3. Absolute path, written through a temporary file: keeps the settled `PATH` and the last good copy. Picked.

## When it goes wrong

| Case | Result (probed with the picked command, temp `HOME`) |
| --- | --- |
| `notes` not installed | exit 127, `~/.notes.bak` unchanged |
| No `~/.notes` (empty list) | exit 1, `~/.notes.bak` unchanged |
| Notes present | exit 0, backup identical to `~/.notes` |

A failed run leaves `~/.notes.bak.tmp` for the next run to overwrite, and shows `failed` in
`systemctl --user status notes-backup.service`, with no notice. A machine asleep or logged out at 02:00 runs it at the next login (`Persistent=true`, no linger).
Spend: one Sonnet-medium session and one Opus-medium review; `/usage` couldn't be read here, so the launching
session reads it.

## Sources and labels

- `%h` is the user's home folder: documented, `man systemd.unit`, Specifiers ("User home directory").
- `Persistent=true`: documented, `man systemd.timer`: "triggered immediately if it would have been triggered at
  least once during the time when the timer was inactive."
- `OnCalendar=*-*-* 02:00:00`: documented; `systemd-analyze calendar` prints `Next elapse: Mon 2026-12-07 02:00:00 AKST`.

## Assumptions

- `notes` is linked at `~/.local/bin/notes` (README "To install"). This sandbox found neither it nor `~/.notes`.
- Least proven: the unit syntax. `systemd-analyze verify` and `systemctl --user` fail in this sandbox
  ("Read-only file system", "Failed to connect to user scope bus"), so they first run after merge.

## Files

`git grep -n -i 'systemd\|notes.bak\|\.timer'`: 1 file (`brief.md`, 3 lines), dismissed as the brief. The task
adds `systemd/notes-backup.service` and `systemd/notes-backup.timer` and edits `tests/run.sh`. No `docs/decisions/`,
`BACKLOG.md`, or milestone exists, so no records, sweep, or milestone apply. No choice passes the screen: the
units cut across nothing and `systemctl --user disable` undoes them.

## Denials read

Since 2026-11-06: `rm -rf ~/.notes.bak` (2026-11-09), so the tests never touch the real file and delete nothing
recursively; an `example.invalid` fetch, unrelated.

## Tasks

Stops: `notes-backup`, Geoff's merge, which nothing waits on.

### Add the nightly backup units

```text
Name: notes-backup
Tier: ask
Files: `systemd/notes-backup.service`, `systemd/notes-backup.timer`, `tests/run.sh`
Parent: none
```

Sonnet at medium. Reviewer: `standards:diff-reviewer`. Minutes: 35, from `task-report` (12, 34, 41), no waits;
time clause 70. No outside input.

`systemd/notes-backup.service`:

```ini
[Unit]
Description=Nightly copy of the notes to ~/.notes.bak

[Service]
Type=oneshot
Environment=PATH=/usr/bin:/bin
ExecStart=/bin/sh -c '%h/.local/bin/notes list > %h/.notes.bak.tmp && test -s %h/.notes.bak.tmp && mv %h/.notes.bak.tmp %h/.notes.bak'
```

`systemd/notes-backup.timer`:

```ini
[Unit]
Description=Run notes-backup.service at 02:00 each night

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

`tests/run.sh` gains two functions, added to its loop:

- `test_backup_unit_text` checks each non-empty line above with `grep -qFx` against its file.
- `test_backup_in_unit_env` reads the command from the service's `ExecStart=` line (never a copy), replaces `%h`
  with a `mktemp -d` folder, and runs it under `env -i HOME=<temp> PATH=/usr/bin:/bin` for the three cases in the
  table, linking `$PWD/bin/notes` at `<temp>/.local/bin/notes` for the last two. Each case first writes a known
  `.notes.bak`, sends the command's stderr to `/dev/null`, and asserts its row's exit code and backup. Temp
  folders are left in place, as the existing tests leave theirs.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| Both units are in the repo | `ls systemd/` | `No such file or directory` | `notes-backup.service  notes-backup.timer` |
| The units carry the text above | `bash tests/run.sh` | no `test_backup_unit_text` line | `ok   test_backup_unit_text` |
| The command keeps the last good copy and copies the notes in the unit's environment | `bash tests/run.sh` | no `test_backup_in_unit_env` line | `ok   test_backup_in_unit_env` |
| The gate passes on the branch's last commit, quoted in the pull request | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | 5 `ok` lines, exit 0 |
| The pull request's `## For Geoff` names the after-merge step | read the body | no pull request | the step is listed |

## After merge

Geoff's session runs this with his go-ahead, from the main checkout, on each host holding `~/.notes`. None of
it has run in Claude Code yet:

1. `ls -l ~/.local/bin/notes ~/.notes`; a missing link is made by README "To install".
2. `systemd-analyze --user verify systemd/notes-backup.service systemd/notes-backup.timer` prints nothing; any
   output stops the step and goes to Geoff.
3. `systemctl --user link "$PWD/systemd/notes-backup.service" "$PWD/systemd/notes-backup.timer"`, then
   `systemctl --user enable --now notes-backup.timer`.
4. `systemctl --user start notes-backup.service && cmp ~/.notes ~/.notes.bak` exits 0: the probe in place.
5. `systemctl --user list-timers notes-backup.timer` shows the next 02:00.

## Calls Claude made

- The command change, `Persistent=true`, and `test -s`: an empty list is when the backup matters most.
- The behavior test: the text test alone passes on the broken command.
- Deliberately emptied notes keep the old backup and show `failed`: a stale copy is cheaper than a lost one.
- No alert: a failure shows only in `systemctl --user status`, by the calm-desktop rule.
- Enabling after merge, from the main checkout: a link into a task worktree breaks when it is removed.
- Tier Ask: `claude-show-merge --ask-only` can't run here, and the command differs from the brief.
- Sonnet at medium (every change named, no sign-in path).
