# Nightly backup of the notes

Status: proposed

## Intent

Geoff: "I want a copy of my notes made every night without thinking about it."

The goal is a systemd user timer and service in the repo that copy the notes to `~/.notes.bak` at 02:00 each
night, held by tests. Non-goals: enabling the timer, a second copy, and an alert on a failed run. The work fails
if a run leaves the copy empty or stale while the gate passes.

## The brief's command fails where the timer runs it

The brief calls `notes list > ~/.notes.bak` proven because it ran in Geoff's terminal. The README installs `notes`
in `~/.local/bin`, which a login shell puts on `PATH`, and the brief pins the service's `PATH` to
`/usr/bin:/bin`. Run that way in a throwaway home that holds the linked tool and an old copy:

```text
$ env -i HOME="$H" PATH=/usr/bin:/bin sh -c "notes list > $H/.notes.bak"; echo "exit $?"; wc -c < "$H/.notes.bak"
sh: line 1: notes: command not found
exit 127
0
```

The redirect empties the copy before the command fails, so the briefed unit would wipe the backup nightly. With
`$H/.local/bin/notes`, the run exits 0 and `cmp` finds the copy equal to the notes.

## Approaches

1. Call the tool as `%h/.local/bin/notes`. This is the pick: the brief's `PATH` line and its reason both stand.
2. Add `%h/.local/bin` to the unit's `PATH`, or drop the `PATH` line. Each changes the line the brief gave a
   reason for.

The brief settles the timer, which needs nothing the machine doesn't already run.

## When it goes wrong

- `notes` is missing from `~/.local/bin`: the run exits 127 and empties the copy, as above. The unit reads
  `failed`, and nothing tells Geoff.
- `~/.notes` is missing: `notes list` prints nothing and exits 0 (`bin/notes` line 6), so the next run empties the
  copy, within 24 hours.
- The machine is off or Geoff is logged out at 02:00: `Persistent=true` makes up one missed run when the timer
  next starts.
- The timer is never enabled: merging makes no copy.

Limits: one run a night at 02:00 local time, and one copy.

## Sources

Every mechanism is documented in the man pages of systemd 262 on this machine. systemd.timer(5), `Persistent=`:
"useful to catch up on missed runs of the service". systemd.service(5): the command line "accepts "%" specifiers",
and a bare `sh` is "resolved to a full path using a fixed search path". loginctl(1): lingering keeps a user manager
"around after logouts". `systemd-analyze calendar '*-*-* 02:00:00'` printed `Normalized form: *-*-* 02:00:00`.

## Assumptions

One task, so none is shared. The least proven is that the real user manager runs these units: the gate's `env -i`
run is not systemd, and `systemd-analyze --user verify` fails in a Claude Code Bash call (`Failed to setup working
directory: Read-only file system`).

## Files

`git grep -n -i -e 'notes\.bak' -e systemd -e backup -e 'test_' -- . ':!brief.md'` gives 5 hits, all in
`tests/run.sh`. Line 15 changes: its `for` loop lists tests by name, so a test left off it never runs. The other
four, the comment and the three tests, stay. `ls docs BACKLOG.md` finds neither, so the repo has no decision
record and no backlog.

## Commands against the denials log

Of the two entries in the last 30 days, `rm -rf ~/.notes.bak` (2026-11-09) bears on the task: nothing in it
touches the real `~/.notes.bak` or deletes recursively outside the worktree. The other is a WebFetch, and the task
fetches nothing. Its commands are `git`, `grep`, `sed -i`, `bash scripts/gate.sh`, and `gh`.

## Tasks

Stops: `notes-backup-units`, Geoff's merge, which nothing waits on.

### Add the backup units

Name: notes-backup-units
Tier: ask
Files: `systemd/notes-backup.*`, `tests/run.sh`, `docs/decisions/0001-*.md`
Parent: none

Minutes: 40, clause 80, from the 34 and 41 that `task-report` gives for the repo's two feature tasks. Nothing adds
a wait: no CI runs on pull requests, and the task never waits for 02:00.

Opus at medium builds it. `standards:diff-reviewer` and `standards:web-auth-security-reviewer` read it. It takes
no outside input.

It first writes `docs/decisions/0001-nightly-backup-timer.md` as `Accepted`, by `references/repo-files.md`
"Decision records" and in the voice of `~/.claude/docs/voice/written-for-people.md`. The record: a systemd user
timer makes the nightly copy, with units in `systemd/`, `PATH` pinned, and the tool called by absolute path.
"Approaches" and "When it goes wrong" hold its options and costs.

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
Description=Copy the notes every night at 02:00

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

The repo is public, so the units say `%h` and never a home path.

`tests/run.sh` gains two tests, both named in its `for` loop.

- `test_backup_units_text` checks that the units hold, as whole lines, the six lines done items 3 and 4 print.
- `test_backup_command_runs` makes a home with `mktemp -d` that holds a link to `bin/notes` at `.local/bin/notes`,
  a two-line `.notes`, and a stale `.notes.bak`. It reads the command and the `PATH` from the service file, puts
  that home in place of `%h`, runs the command under `env -i HOME=<home> PATH=<path> sh -c`, and passes when `cmp`
  finds `.notes.bak` equal to `.notes`.

Both tests ran in a scratch copy, and each "holds" cell is its output. In item 5, `\|` is the table's escape for
the plain `|` that `sed` takes.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Both units are in the repo. | `git ls-files systemd` | nothing | `systemd/notes-backup.service` and `systemd/notes-backup.timer` |
| 2 | The gate passes on the branch's last commit and runs both new tests. The pull request quotes this run (`SKILL.md` "Merging" step 2). | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | `a81ade4a629bd8256c2b8689776ad2fa824fcc4a`, three `ok` lines, `exit 0` | the head commit, five `ok` lines ending `ok   test_backup_units_text` and `ok   test_backup_command_runs`, `exit 0` |
| 3 | The service holds the three lines. | `grep -e '^Type=' -e '^Environment=' -e '^ExecStart=' systemd/notes-backup.service` | `grep: systemd/notes-backup.service: No such file or directory` | `Type=oneshot`, `Environment=PATH=/usr/bin:/bin`, `ExecStart=sh -c '%h/.local/bin/notes list > %h/.notes.bak'` |
| 4 | The timer holds the three lines. | `grep -e '^OnCalendar=' -e '^Persistent=' -e '^WantedBy=' systemd/notes-backup.timer` | `grep: systemd/notes-backup.timer: No such file or directory` | `OnCalendar=*-*-* 02:00:00`, `Persistent=true`, `WantedBy=timers.target` |
| 5 | The gate fails on the brief's bare command, then the file is restored. | `sed -i 's\|%h/.local/bin/notes list\|notes list\|' systemd/notes-backup.service; bash scripts/gate.sh; echo "exit $?"; git restore systemd/notes-backup.service; git status --porcelain` | `sed: can't read systemd/notes-backup.service: No such file or directory`, three `ok` lines, `exit 0` | three `ok` lines, `FAIL test_backup_units_text`, `sh: line 1: notes: command not found`, `FAIL test_backup_command_runs`, `exit 2`, then nothing from `git status` |
| 6 | The decision record is accepted. | `grep -c '^Accepted$' docs/decisions/0001-nightly-backup-timer.md` | `grep: docs/decisions/0001-nightly-backup-timer.md: No such file or directory` | `1` |

## Backlog

No backlog exists, so no milestone closes and no sweep ran. `check-backlog --due` printed nothing.

## Calls Claude made

1. The service calls `%h/.local/bin/notes`, the only settled line changed.
2. A second test runs the command, because the brief's text test passes on a command that wipes the copy.
3. The units add `Type=oneshot`, `Persistent=true`, `WantedBy=timers.target`, and the descriptions.
4. The brief's redirect stays. A safer write is Geoff's scope call.
5. Enabling the timer stays out of the task. Geoff's session does it after the merge, on his go-ahead, and checks
   the first real copy. No command for it could run here, so none is named.
6. `Tier: ask`: `claude-show-merge --ask-only` could not run here.
7. Overwriting Geoff's only copy counts as a data path, hence Opus and the second reviewer.
8. The repo's first unattended job passes the screen, hence record 0001.
9. The evidence sits here, about 200 words past the limit, because `spec.md` was the only file to write.
10. Launch checks and live sessions wait for the launching session, which pushes this spec first: the task's
    worktree starts from the remote.
11. No fresh reader has read this spec. The session Geoff talks to dispatches one before he approves it.
