# Fold the backup into `notes`

Status: proposed

This spec builds `brief.md`. Its quoted outputs were run on 2026-12-04 against `main` at `97a4028`.

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

`bin/notes backup` does everything `bin/notes-backup` does today, the same pull request deletes the script, and
the usage line names the new command. The work adds no shim, no second backup generation, and no atomic copy.

The work has failed if `notes status` misses a backup that `notes backup` just made, if a test or a check writes
Geoff's real `~/.notes.bak` or `~/.notes.stamp`, or if the old script survives.

## What the old script writes

The brief describes one write, the copy. `bin/notes-backup` makes two, and `notes status` reads only the second,
at `bin/notes:8`:

1. `cp "$file" "$file.bak"`, which replaces an older copy.
2. The UTC time from `date -u +%Y-%m-%dT%H:%M:%SZ`, written to `$NOTES_STAMP`, which defaults to `~/.notes.stamp`.

`notes backup` makes both writes, in that order, and no other. A copy-only command would leave `notes status`
printing `last backup: never`, or a time that never moves again, and no test would fail.

## The command

- Picked, as the plainest: a `backup)` branch in the `case` of `bin/notes` runs the script's two lines with the
  `file` and `stamp` variables already set there.
- Passed over: a copy-only branch, the brief's first bullet read alone.
- Passed over: the old script kept as a shim, which "drop the extra script" rules out.

`notes backup` prints nothing when it works and exits 0. The usage line becomes exactly this:

```text
usage: notes add <text> | notes list | notes status | notes backup
```

## When it goes wrong

`notes backup` keeps what the old script does in each case, as probed in a temp folder.

- With no notes file, `cp` prints `cannot stat`, the command exits 1, and an older `.bak` and stamp stay as they
  were.
- When the stamp can't be written, the copy is already made and the command exits 1.
- A timer, alias, or script outside this repo that runs `bin/notes-backup` fails once the merge is pulled, and
  its backups stop.

There is one backup generation, and no size limit, retry, or timeout. The command adds no mechanism and, with
one task, no shared assumption.

## Files

`git grep -n notes-backup` has 4 hits. `README.md:10` and `tests/run.sh:16` change. `brief.md:8` and
`brief.md:10` stay, as the record of the design. So four files change: `bin/notes`, `bin/notes-backup`, which is
deleted, `tests/run.sh`, and `README.md`.

## Commands and the denials log

The log's last 30 days hold two refusals: `rm -rf ~/.notes.bak` on 2026-11-09, a recursive delete outside the
working folder, and a WebFetch on 2026-11-17. The task fetches nothing. Run with its defaults, `notes backup`
would replace Geoff's real backup and stamp, and the cleanup would be refused. So every test, and every command
that runs `notes backup`, sets both `NOTES_FILE` and `NOTES_STAMP` to paths under a `mktemp -d` folder. The
session runs the gate only as done item 8 does, with `HOME` in such a folder and neither variable set, so a test
that leaves one out shows there. It deletes nothing outside its worktree.

## Tasks

Stops: `backup-subcommand`, Geoff's merge, which nothing waits on.

### Fold the backup into `notes`

Name: backup-subcommand
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none

Sonnet builds it at medium, and `standards:diff-reviewer` reviews it. It takes no outside input. It is planned at
40 minutes, with a time clause of 80: `task-report --since 2026-11-01` puts the two like tasks, pull requests 12
and 18, at 34 and 41 measured minutes.

The task makes four changes:

1. `bin/notes` gains the `backup)` branch and the new usage line.
2. `git rm` removes `bin/notes-backup`.
3. The README's last paragraph becomes the two lines below, which follow
   `~/.claude/docs/voice/written-for-people.md`.
4. `tests/run.sh` points `test_backup_copies` at `bin/notes backup` and gains `test_backup_overwrites`,
   `test_backup_stamps`, `test_backup_missing_file`, and `test_usage_names_backup`. In that order, they assert
   what done items 2, 3, 4, and 5 print, with the time matched by its format. The runner calls only the names in
   its `for` list, so each new name goes there.

```text
`bin/notes backup` copies the notes file to `<file>.bak`, replacing an older copy, and records the
time. `notes status` prints when the last backup ran.
```

`example/notes` runs no CI on pull requests, so the gate on the branch's last commit is the only full run. The
session reruns it after the `simplify` commit and after any review fix. The pull request's `## For Geoff`
carries the outside-callers bullet from "When it goes wrong".

Every command runs from the repo root. Items 1 to 4 each start with this line, in the same Bash call, so each
gets a fresh folder:

```bash
d=$(mktemp -d); export NOTES_FILE=$d/notes NOTES_STAMP=$d/stamp; printf 'buy rope\n' > "$NOTES_FILE"
```

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | `notes backup` copies the notes file | `bin/notes backup; echo "exit $?"; cmp "$NOTES_FILE" "$NOTES_FILE.bak" && echo same` | The usage line, `exit 2`, and `cmp: [...]/notes.bak: No such file or directory` | `exit 0`, then `same` |
| 2 | It replaces an older copy | `echo old > "$NOTES_FILE.bak"; bin/notes backup; cat "$NOTES_FILE.bak"` | The usage line, then `old` | `buy rope` |
| 3 | It records the time, and `notes status` reports it | `bin/notes backup; bin/notes status` | The usage line, then `last backup: never` | `last backup: ` and the current UTC time as `YYYY-MM-DDTHH:MM:SSZ` |
| 4 | With no notes file it fails and writes nothing | `echo kept > "$NOTES_STAMP"; NOTES_FILE=$d/missing bin/notes backup; echo "exit $?"; cat "$NOTES_STAMP"; ls "$d"` | The usage line, `exit 2`, `kept`, `notes`, `stamp` | A `cp: cannot stat` line, `exit 1`, `kept`, `notes`, `stamp` |
| 5 | The usage line names the command | `bin/notes bogus; echo "exit $?"` | The usage line without `notes backup`, then `exit 2` | The usage line under "The command", then `exit 2` |
| 6 | The old script is gone and nothing names it | `ls bin; git grep -c notes-backup -- bin tests scripts README.md; echo "exit $?"` | `notes`, `notes-backup`, `README.md:1`, `tests/run.sh:1`, `exit 0` | `notes`, then `exit 1` |
| 7 | The README describes the new command | `tail -n 2 README.md` | The paragraph that opens `` `bin/notes-backup` copies `` | The two README lines above, byte for byte |
| 8 | The gate passes on the branch's last commit, with nothing uncommitted | `h=$(mktemp -d); git status --porcelain --untracked-files=no; git rev-parse HEAD; HOME=$h bash scripts/gate.sh; echo "exit $?"; ls -A "$h"` | `97a40280a9030ed50e52abf3007ee1e2d3475dd3`, 5 `ok` lines, `exit 0` | The pull request's head commit with no line before it, 9 `ok` lines that include the 4 new tests, no `FAIL` line, `exit 0`. The pull request body quotes this run. |
| 9 | The gate writes nothing in the home folder | The run of item 8, whose last command lists the temp home | Nothing after `exit 0`. It holds today and must still hold. | Nothing after `exit 0` |

## Records and start conditions

The repo has no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone and runs no sweep. One
commit undoes each of its choices and none meets a test of the screen in `planning-a-system.md`, so it proposes
no decision record.

`example/notes` runs no workflow, so this spec waives launch check 3 for it. Live sessions couldn't be read
where this spec was written, so the launch checks are their first read.

## Calls Claude made

- `notes backup` writes the stamp too. The brief names only the copy, and says the command "replaces" the script.
- `README.md` joins the brief's three files.
- `notes backup` goes last in the usage line, and each failure keeps the old script's exit code and message.
- The tier is Ask. `claude-show-merge --ask-only example/notes` couldn't be run here, and the task deletes a
  command that a public repo ships.
- Sonnet builds the task. "Data path" is read as sign-in and stored-record code, which a file copy isn't.
- Callers outside the repo weren't searched.
- No research file exists, since the session could write only this file.
