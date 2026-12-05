# Fold the backup into `notes`

Status: proposed

Written 2026-12-04 from `brief.md`. Calls 1 to 3 below go beyond the brief's words.

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

The goal is that `bin/notes backup` does everything `bin/notes-backup` does today, the usage line names it, and
the same pull request deletes the script. The work adds no shim and no second backup copy, and it leaves `add`,
`list`, and `status` alone.

The work has failed if `notes status` stops reporting the last backup, if the code, tests, or README still name
`bin/notes-backup`, or if a test or check writes to the real `~/.notes`, `~/.notes.bak`, or `~/.notes.stamp`.

## Calls Claude made

1. The subcommand also records the time of the copy. The brief names only the copy, but `bin/notes-backup` line 6
   writes the time to `$NOTES_STAMP`, and `notes status` reads it (`bin/notes:8`). Without that write, `notes
   status` would print `last backup: never`, or an old time, after every backup, and today's tests would still
   pass. Undoing this call removes one command and one test.
2. `README.md` joins the brief's three files, because its line 10 names the deleted script.
3. A missing notes file behaves as it does today: `cp` prints its error, the exit is 1, and no time is recorded.
4. The task is `Tier: ask`, because `claude-show-merge --ask-only example/notes` could not be run from the
   session that wrote this spec. Nor could the day's live sessions be read.
5. A local file copy is no sign-in or data path, so one reviewer reads the task and Sonnet builds it.
6. No choice passes the screen in `planning-a-system.md`, since undoing any restores a six-line file, so there
   is no decision record.
7. The repo has no `BACKLOG.md`, so the spec closes no milestone and runs no sweep. `check-backlog --due` prints
   nothing.

## Approaches

1. Move the script's two commands into a `backup)` arm in `bin/notes` and delete the script. This is the
   plainest option, and the pick.
2. Keep `bin/notes-backup` as a shim. That leaves two commands, against "drop the extra script".

## When it goes wrong

The copy runs before the time is written, so a failed copy records no time. The tool keeps one backup copy, and
each run overwrites it. Exit codes are 0 for a backup made, 1 for a failed copy, and 2 for usage.

After the merge, anything outside this repo that calls `bin/notes-backup` fails with "No such file or directory".
The repo holds no caller, and the workstation's timers and aliases were not searched.

## Mechanisms

Label: documented (`cp` and `date`, as `bin/notes-backup` lines 5 and 6 use them), resting on a probe run
2026-12-04: the arm below, in a scratch copy of `bin/notes`, printed the "When it holds" column of items 1 to 5.
With one task, no assumption is shared.

## Files

`git grep -n 'notes-backup' -- bin tests scripts README.md` gives 2 hits, and both change: `README.md:10` and
`tests/run.sh:16`.

`git grep -n -i stamp -- bin tests scripts README.md` gives 5 hits. `bin/notes-backup:6` moves into `bin/notes`,
and `tests/run.sh:16` changes. `bin/notes:4`, `bin/notes:8`, and `tests/run.sh:19` stay.

The usage line at `bin/notes:9` and the list of tests at `tests/run.sh:21` also change.

## Commands against the denials log

The log holds two refusals since 2026-11-04. One is `rm -rf ~/.notes.bak`, a recursive delete outside the working
folder, so the task never runs `rm -r` and leaves its `mktemp` directories in place. The other is a `WebFetch`,
and the task fetches nothing. No other command matches a refusal.

## Tasks

Stops: `notes-backup-cmd`, Geoff's merge, which nothing waits on.

### Fold the backup into `notes`

```text
Name: notes-backup-cmd
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none
```

Reviewer: `standards:diff-reviewer`. Outside input: none. Model: Sonnet at medium.

Minutes: 40, so the goal's time clause is 80 minutes. `task-report --since 2026-11-01` measures the two tasks
that changed a `bin/notes` command at 34 minutes (pull request 12) and 41 minutes with one fix round (pull
request 18), each planned at 30. Nothing adds a wait: the repo runs no CI on pull requests, and the gate runs in
under a second.

The changes:

1. In `bin/notes`, add this arm between `list` and `status`, and change the usage line to read as shown.

   ```bash
   backup) cp "$file" "$file.bak"; date -u +%Y-%m-%dT%H:%M:%SZ > "$stamp" ;;
   ```

   ```text
   usage: notes add <text> | notes list | notes backup | notes status
   ```

2. Delete `bin/notes-backup` with `git rm`.
3. In `tests/run.sh`, `test_backup_copies` calls `bin/notes backup`, and `test_usage` also checks that the line
   holds `notes backup`. Add `test_backup_overwrites`, `test_backup_records_time`, and
   `test_backup_missing_file`, one for each of items 2 to 4 below, and add each name to the `for` list on line
   21, since a test left off that list never runs. Every test that runs a backup sets both `NOTES_FILE` and
   `NOTES_STAMP` to `mktemp` paths.
4. `README.md` lines 10 and 11 become the text below, by `written-for-people.md` through `writing-voice`.

   ```markdown
   `bin/notes backup` copies the notes file to `<file>.bak`, overwriting an older copy.
   `notes status` prints when the last backup ran.
   ```

#### Goal

Each command runs from the repo root, in one Bash call after this line, so no check touches real files:

```bash
d=$(mktemp -d); export NOTES_FILE=$d/notes NOTES_STAMP=$d/stamp
```

"Today" is the output on commit `97a4028`, run 2026-12-04, where `bin/notes backup` prints the old usage line,
shown below as "usage".

| # | Done item | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | `notes backup` copies the notes file to `<file>.bak`. | `bin/notes add one; bin/notes backup; echo "exit $?"; cat "$d/notes.bak"` | usage, `exit 2`, `cat: ... No such file or directory` | `exit 0`, `one` |
| 2 | A second backup overwrites the older copy. | `bin/notes add one; bin/notes backup; bin/notes add two; bin/notes backup; cat "$d/notes.bak"` | usage twice, `cat: ... No such file or directory` | `one`, `two` |
| 3 | `notes status` reports the backup's time. | `bin/notes add one; bin/notes backup; bin/notes status` | usage, `last backup: never` | `last backup: ` and the run's UTC time, in the shape `2026-12-05T06:08:42Z` |
| 4 | With no notes file, the backup fails and records no time. | `bin/notes backup; echo "exit $?"; bin/notes status` | usage, `exit 2`, `last backup: never` | `cp: cannot stat ...`, `exit 1`, `last backup: never` |
| 5 | The usage line names the new command. | `bin/notes bogus 2> "$d/err"; grep -o 'notes backup' "$d/err"` | nothing | `notes backup` |
| 6 | The script is gone and no file names it. | `ls bin; git grep -n 'notes-backup' -- bin tests scripts README.md` | `notes`, `notes-backup`, and 2 hits: `README.md:10`, `tests/run.sh:16` | `notes` only |
| 7 | The README names the new command. | `grep -n 'notes backup' README.md` | nothing | ``10:`bin/notes backup` copies the notes file to `<file>.bak`, overwriting an older copy.`` |
| 8 | The gate passes and runs the new tests. | `bash scripts/gate.sh; echo "exit $?"` | 5 `ok` lines, none of the three new tests, `exit 0` | 8 `ok` lines, with `test_backup_overwrites`, `test_backup_records_time`, and `test_backup_missing_file` among them, no `FAIL`, `exit 0` |
| 9 | The pull request quotes item 8's run on its head commit, as `building-from-specs` "Merging" step 2 needs in a repo with no CI on pull requests. | The command of item 8, on the head commit | no pull request | the output quoted in the body |
