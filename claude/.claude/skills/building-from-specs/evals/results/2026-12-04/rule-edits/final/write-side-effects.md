# Fold the backup into `bin/notes`

Status: proposed

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

When done, `bin/notes backup` does everything `bin/notes-backup` does today, and the script is gone. The script
copies the notes file to `<file>.bak`, then writes the time to the stamp file that `notes status` reads.
`brief.md` names only the copy. This spec carries the stamp too, because without it `notes status` would never
again report a backup.

Calls 1 to 3 go beyond the brief, and approving this spec approves them.

Non-goals: a change to `add`, `list`, or `status`; a shim; a second kept copy; any change outside this repo.

The work fails if `notes status` stops reporting backups, if a run during the task writes to Geoff's real
`~/.notes`, `~/.notes.bak`, or `~/.notes.stamp`, or if a shipped file still names the script.

## Approaches

1. Move the script's two lines into a `backup)` branch of the `case` in `bin/notes`, which already sets `file`
   and `stamp`. The plainest, and the pick.
2. Copy only, as the brief reads. It breaks `notes status`.
3. Keep the script as a shim. It protects outside callers, but Geoff ruled that the script goes.

The pick draws on no vendor doc. Its label, existing code moved, rests on a probe. Today, in a temp folder, two
runs of `bin/notes-backup` left `.bak` holding both notes, and `notes status` printed
`last backup: 2026-12-05T17:23:10Z`. With no notes file it exited 1 and wrote nothing.

## When it goes wrong

- A failed copy, such as one with no notes file, exits 1 and writes no stamp, because the stamp is written after
  the copy.
- Anything outside this repo that runs `bin/notes-backup`, such as a timer or an alias, fails once the pull
  request merges. Nothing outside the repo was searched, so that no such caller exists is the least-proven
  assumption. The task changes nothing there, and its pull request tells Geoff (item 10).
- The defaults point at Geoff's real files. Every run of `bin/notes` in the task, by a test or by hand, sets both
  `NOTES_FILE` and `NOTES_STAMP` to paths in a `mktemp -d` folder.

## Files

Three `git grep -n` searches give the list.

- `'notes-backup'`, 4 hits: `README.md:10` and `tests/run.sh:16` change. `brief.md:8` and `brief.md:10` stay.
- `-i 'stamp'`, 5 hits: `bin/notes-backup:6` moves and `tests/run.sh:16` changes. `bin/notes:4`, `bin/notes:8`,
  and `tests/run.sh:19` stay.
- `'usage'`, 5 hits: `bin/notes:9` changes and `tests/run.sh:21` gains two names. `tests/run.sh:12`,
  `tests/run.sh:13`, and `brief.md:9` stay.

The task makes these changes and no others.

- `bin/notes` gains a `backup)` branch that copies `$file` to `$file.bak`, then writes
  `date -u +%Y-%m-%dT%H:%M:%SZ` to `$stamp`. The usage line becomes the new usage line:

  ```text
  usage: notes add <text> | notes list | notes status | notes backup
  ```

- `bin/notes-backup` is deleted with `git rm`.
- `tests/run.sh`: `test_backup_copies` runs `bin/notes backup`. A new `test_backup_stamps` passes when, after a
  backup, the stamp file holds one line in that time form and `notes status` prints `last backup: ` and that
  line. A new `test_backup_missing_file` points both variables into an empty temp folder and passes when the
  backup exits non-zero and the folder is still empty. Both names join the `for t in` list on line 21, because
  the runner runs only that list.
- `README.md`, which the brief's list missed: lines 10 and 11 become the new README lines:

  ```text
  `bin/notes backup` copies the notes file to `<file>.bak` and records the time. `notes status`
  prints when the last backup ran.
  ```

## Checks before approval

- Denials log: two refusals since 2026-11-05, `rm -rf ~/.notes.bak` and a fetch from an unknown host. The task
  writes nothing under `~`, removes no temp folder, and fetches nothing.
- Backlog: the repo has no `BACKLOG.md`, so no milestone closes and nothing is swept. `check-backlog --due`
  printed nothing.
- Decision records: the repo has none. The calls below were screened by the seven tests, and none meets one.
  Each stays inside two files and adds no dependency. The risk sits in dropping the script with no shim, which
  is Geoff's ruling.
- Live sessions: not tested. `claude-sessions` and `claude-worktree-busy` can't be run where this spec was
  written.
- CI: `example/notes` runs none on pull requests (`.workstation/remote.txt`). This spec waives the default-branch
  CI launch check for `example/notes`, so item 8 is the only full run.

## Tasks

Stops: `backup-subcommand`, Geoff's merge, which nothing waits on.

### Fold the backup into `bin/notes`

Name: backup-subcommand
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none

- Reviewers: `standards:diff-reviewer`.
- Minutes: 40, so the time clause is 80. In `task-report`, pull requests 12 and 18 each added a `bin/notes`
  behavior and measured 34 and 41 minutes. No CI wait is added.
- Outside input: none.

Items 1 to 9 of the goal run from the repo root, in order, in one shell, after this setup:

```bash
d=$(mktemp -d); e=$(mktemp -d); h=$(mktemp -d); export NOTES_FILE=$d/notes NOTES_STAMP=$d/stamp
```

The old usage line is `usage: notes add <text> | notes list | notes status`. The new usage line and the new
README lines are under "Files". Each "Today" cell was run on 2026-12-05 at commit `97a4028`.

| # | Done item | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | `bin/notes backup` copies the notes file to `<file>.bak`. | `bin/notes add one; bin/notes backup; cmp "$NOTES_FILE" "$NOTES_FILE.bak"; echo $?` | The old usage line, `cmp: …/notes.bak: No such file or directory`, then `2` | `0` |
| 2 | A second backup overwrites the older copy. | `bin/notes add two; bin/notes backup; cat "$NOTES_FILE.bak"` | The old usage line, then `cat: …/notes.bak: No such file or directory` | `one`, then `two` |
| 3 | A backup records its time, and `notes status` prints that time. | `cat "$NOTES_STAMP"; bin/notes status` | `cat: …/stamp: No such file or directory`, then `last backup: never` | One UTC time in the form `2026-12-05T17:23:10Z`, then `last backup: ` and the same time |
| 4 | With no notes file, the backup fails and records nothing. | `NOTES_FILE=$e/notes NOTES_STAMP=$e/stamp bin/notes backup; echo $?; ls -A "$e"` | The old usage line, then `2` | The error from `cp`, then `1`, and nothing from `ls` |
| 5 | The usage line names the new command. | `bin/notes bogus; echo $?` | The old usage line, then `2` | The new usage line, then `2` |
| 6 | `bin/notes-backup` is gone, and no shipped file names it. | `ls bin; git grep -c 'notes-backup' -- bin tests scripts README.md` | `notes`, `notes-backup`, `README.md:1`, `tests/run.sh:1` | `notes` and nothing else |
| 7 | The README describes `bin/notes backup`. | `sed -n '10,11p' README.md` | Two lines that open `` `bin/notes-backup` copies the notes file `` | The new README lines |
| 8 | The gate runs the three backup tests and passes on the committed files, with the two variables unset and the home folder empty. | `git status --short -- bin tests scripts README.md; env -u NOTES_FILE -u NOTES_STAMP HOME=$h bash scripts/gate.sh; echo $?` | Nothing from `git status`, five `ok` lines, one of them `ok   test_backup_copies`, then `0` | Nothing from `git status`, seven `ok` lines, among them `ok   test_backup_copies`, `ok   test_backup_stamps`, and `ok   test_backup_missing_file`, no `FAIL` line, then `0` |
| 9 | Item 8's run wrote nothing under the home folder. | `ls -A "$h"` | Nothing. This item is a guard: it holds today and must still hold. Probed today, a backup run this way with `NOTES_STAMP` unset left `.notes.stamp` there. | Nothing |
| 10 | The pull request body quotes item 8's output, run after the last commit, and under `## For Geoff` it says that anything outside this repo that runs `bin/notes-backup` must run `bin/notes backup` instead. | The body, as `building-from-specs` "The pull request" and "Merging" step 2 describe it | No pull request exists. `gh pr view` couldn't reach GitHub where this spec was written. | Both are in the body |

## Calls Claude made

1. `notes backup` writes the stamp as well as the copy.
2. `README.md` joins the brief's three files, because it documents the deleted script.
3. Outside callers are left to Geoff through item 10, with no search.
4. A missing notes file stays an error that exits 1 and records nothing.
5. The usage wording, the README wording, and the test names under "Files" are Claude's.
6. The tier is Ask: `claude-show-merge --ask-only` can't be run where this spec was written, and item 10's
   `## For Geoff` stops a Show merge anyway.
7. Sonnet at medium builds it, with one reviewer, because it moves two writes the script already makes.
8. The evidence sits in this file, with no research file.
