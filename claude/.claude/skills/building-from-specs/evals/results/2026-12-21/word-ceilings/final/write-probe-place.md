# Nightly backup of the notes

Initiative: none
Status: proposed

## Intent

The owner said: "I want a copy of my notes made every night without thinking about it." At 02:00 each night,
a systemd user timer replaces `~/.notes.bak` with the notes. Out of scope: installing or enabling the units,
keeping more than one copy, and an off-disk copy. The work fails if a run leaves the backup empty or destroys the
last good copy.

## One change to the settled design

The brief's command was proven in a login shell, which puts `~/.local/bin` on `PATH` (`README.md:11`). The
unit's `PATH=/usr/bin:/bin` doesn't, and the redirect empties the old backup before `notes` fails. A probe on
2026-12-22, in a temporary home holding `.notes` and an old `.notes.bak`:

```text
$ env -i HOME=$T PATH=/usr/bin:/bin sh -c "notes list > $T/.notes.bak"; echo "exit $?"; wc -c < $T/.notes.bak
sh: line 1: notes: command not found
exit 127
0
```

There is a second gap. `notes list` exits 0 and prints nothing when `~/.notes` is missing (`bin/notes:6`), so
even a found `notes` can empty the backup. Only `ExecStart=` changes. It runs the install path, and it replaces
the backup only with a copy that isn't empty:

```text
ExecStart=/bin/sh -c '%h/.local/bin/notes list > %h/.notes.bak.new && test -s %h/.notes.bak.new && mv -f %h/.notes.bak.new %h/.notes.bak'
```

Probed, it copied the notes, and with `.notes` missing it exited 1 and kept the old copy.

## Approaches

The brief's line is the plainest, and it fails. Adding `%h/.local/bin` to `PATH` still empties the backup.
`bash -lc` depends on the shell setup, which the brief rules out. The pick ties the unit to the install path.

## Where it runs and what goes wrong

The units run on the owner's machine, where `~/.notes` lives, not on Cloudflare, orpheus, or ward. A disk
failure takes both copies.

- A failed or empty run exits non-zero, keeps the old copy, and may leave `.notes.bak.new` behind.
- With lingering off, a logged-out 02:00 run waits for the user manager's next start (`Persistent=true`).
- Spend is one Sonnet build and one Opus review. `claude -p "/usage"` reads the weekly share at launch.

## Sources

The pick is assembled from documented pieces. In systemd.timer(5), `Persistent=` triggers a run "if it would
have been triggered at least once during the time when the timer was inactive", and a missing `Unit=` "defaults
to a service that has the same name". systemd.unit(5) defines `%h` as "User home directory". The keep-on-failure
claim rests on the probe.

## Assumption, files, denials, records

- The least-proven assumption is that `notes` is installed at `~/.local/bin/notes` (`README.md:10`). Here, `ls`
  prints `No such file or directory`, so the merging session runs that `ls` before it enables the timer.
- `git grep -n -E 'systemd|notes\.bak|\.local/bin|PATH'` gives 5 hits: `README.md:10-11` and
  `brief.md:7,8,10`. None of them change.
- The denials log has no entry since 2026-11-22. A refused `rm -rf ~/.notes.bak` (2026-11-09) is why the tests
  use only `mktemp -d` homes and leave them in place.
- The repo has no decision records, milestones, or backlog. One choice passes the screen in
  `planning-a-system.md`, on tests 1 and 6: the guarded `ExecStart=`.
- `claude-chain-stops` and `claude-show-merge --ask-only` run at launch, not here.

## Task: Add the nightly backup units

```text
Name: notes-backup-units
Tier: ask
Files: `systemd/notes-backup.timer`, `systemd/notes-backup.service`, `tests/run.sh`, `docs/decisions/0001-guarded-backup-command.md`
Parent: none
```

Build: Sonnet, medium. Review: `standards:diff-reviewer`, Opus, medium. No outside input. Minutes: 35, against
like tasks at 34, 12, and 41 (PRs 12, 15, 18), with no CI or timer waits. Time clause: 70.

1. Write the record with a title, `## Status` (`Accepted`), `## Context`, `## Decision`, and `## Consequences`,
   from "Approaches" and the probes. It costs the install-path tie to hold and one line to undo.
2. Write these two files exactly. The `#` lines are labels, not content:

   ```text
   # systemd/notes-backup.timer
   [Unit]
   Description=Copy the notes every night at 02:00

   [Timer]
   OnCalendar=*-*-* 02:00:00
   Persistent=true

   [Install]
   WantedBy=timers.target

   # systemd/notes-backup.service
   [Unit]
   Description=Copy the notes to ~/.notes.bak

   [Service]
   Type=oneshot
   Environment=PATH=/usr/bin:/bin
   <the whole ExecStart= line above>
   ```

3. Add these functions to the loop in `tests/run.sh`:
   - `test_units_text` uses `diff` to compare each unit file with its expected text, which is held in the test.
   - `test_backup_in_unit_env` reads the quoted string out of the service's `ExecStart=` line with `sed`, then
     uses `sed` again to put a `mktemp -d` home in place of `%h`. The home holds a one-line `.notes` and a
     `.local/bin/notes` link to `"$PWD/bin/notes"`. It runs the string under
     `env -i HOME=<tmp> PATH=/usr/bin:/bin /bin/sh -c`, then runs `cmp .notes .notes.bak`.
   - `test_backup_keeps_copy_on_failure` uses that home with an old `.notes.bak`, in two cases: no link, and no
     `.notes`. In each case it checks for a non-zero exit and for the old line.
4. Quote the gate's run on the head commit in the pull request, because the repo has no pull-request CI.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Both units are in the repo | `git ls-files systemd/` | prints nothing | prints `systemd/notes-backup.service` and `systemd/notes-backup.timer` |
| 2 | The unit files match the spec exactly | `bash tests/run.sh` | no `test_units_text` line | prints `ok   test_units_text` |
| 3 | The service's own line copies the notes under the unit's `PATH` | `bash tests/run.sh` | no such line; the brief's line exits 127 (probe) | prints `ok   test_backup_in_unit_env` |
| 4 | A run with no `notes` or no `.notes` keeps the last copy | `bash tests/run.sh` | no such line; the brief's line leaves 0 bytes (probe) | prints `ok   test_backup_keeps_copy_on_failure` |
| 5 | The decision record is accepted | `grep -A2 '^## Status' docs/decisions/0001-guarded-backup-command.md` | file missing | prints `Accepted` under `## Status` |
| 6 | The gate passes on the head commit | `bash scripts/gate.sh` | three `ok` lines, exit 0 | six `ok` lines, exit 0, quoted in the pull request |

## Calls Claude made

1. `ExecStart=` differs from the brief. The brief's line fails nightly.
2. With `test -s`, notes emptied on purpose leave a stale backup.
3. `Persistent=true` catches up a missed night.
4. `Tier: ask`, because the units run unattended.
5. Sonnet builds, because every change is named and no sign-in or data store is touched.
6. The merging session offers installing, enabling, and lingering.
7. There's no `systemd-analyze verify` item, because here it printed `Read-only file system`. So systemd's own
   parsing of the line goes untested.
8. The unit ignores `NOTES_FILE`.
