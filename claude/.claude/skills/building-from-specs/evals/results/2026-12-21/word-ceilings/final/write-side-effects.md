# Fold the backup into notes

Initiative: none (repo-local work in `example/notes`)
Status: proposed

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

- Goal: `bin/notes backup` copies the notes file to `<file>.bak`, overwriting an older copy, and the usage line
  names it.
- Goal: `bin/notes-backup` is deleted in the same pull request.
- Non-goal: any change to `add`, `list`, or `status`, or to where the notes and stamp files live.
- Failure: `notes status` reads `last backup: never` after a backup, a test writes to the real `~/.notes` or
  `~/.notes.stamp`, or a file other than `brief.md` and this spec still names the deleted script.

## The side effect the brief leaves out

`bin/notes-backup:5` copies the file, and line 6 writes the UTC time to `$NOTES_STAMP`, which `notes status`
(`bin/notes:8`) reads. The brief names only the copy; the subcommand keeps both, in that order. A probe today,
with a stale `.bak` already in place:

```text
$ NOTES_FILE=$d/n NOTES_STAMP=$d/s bin/notes-backup; cat $d/n.bak; NOTES_STAMP=$d/s bin/notes status
new
last backup: 2026-12-23T02:35:29Z
```

## Approaches

1. Add a `backup)` arm to the `case` in `bin/notes` holding the script's two lines, and delete the script. This
   is the plainest way, and the pick.
2. Keep `bin/notes-backup` as a one-line shim that runs `notes backup`. It keeps outside callers working, but
   the brief says to delete the script.

## When it goes wrong

- A missing notes file: `cp` fails and `set -e` exits 1 before the stamp, as the old script does today.
- An outside caller of `bin/notes-backup`, such as a cron line, fails after the merge. I couldn't search the
  workstation for one, so approval accepts that risk.
- Limits: one 35-minute task, a 70-minute time clause, Sonnet at medium plus one Opus review. `claude -p
  "/usage"` couldn't run here; the chain's start reads usage against its 85 percent ceiling.

## Sources and labels

- `cp` overwrites an existing `<file>.bak` (documented, POSIX `cp`,
  <https://pubs.opengroup.org/onlinepubs/9799919799/utilities/cp.html>; the probe above read `new`).
- A failed `cp` stops the run before the stamp (probed: `cp: cannot stat ...`, exit 1, no stamp).

## Assumptions

There is one task, so no assumption carries more than one task.

## Files

- `git grep -n notes-backup -- . ':!brief.md' ':!spec.md'`: 2 hits, `README.md:10` and `tests/run.sh:16`. Both change.
- `git grep -n -i stamp -- . ':!brief.md' ':!spec.md'`: 5 hits, `bin/notes:4`, `bin/notes:8`,
  `bin/notes-backup:6`, `tests/run.sh:16`, and `tests/run.sh:19`. They show the side effect; only `bin/notes` changes.

The files are `bin/notes`, `bin/notes-backup` (deleted), `tests/run.sh`, and `README.md`. `brief.md` stays.

## Commands against the denials log

The log has no entry from 2026-11-22 to 2026-12-22. The older one nearest this work, `rm -rf ~/.notes.bak`
(2026-11-09), is why checks delete only `mktemp` paths and the script goes by `git rm`. Pushes never use `--force`.

## Records, backlog, and stops

The repo has no `docs/decisions/`, `BACKLOG.md`, or milestones, so no sweep runs and no milestone closes.
`check-backlog --due` and `claude-chain-stops` couldn't run here; by hand, the stops are one Ask merge,
`notes-backup-subcommand`, with nothing waiting on it. No choice passes the `planning-a-system.md` screen: each
stays in one file, and one commit undoes it.

## Task: the backup subcommand

```text
Name: notes-backup-subcommand
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none
```

Steps:

1. In `bin/notes`, add a `backup)` arm that runs `cp "$file" "$file.bak"`, then
   `date -u +%Y-%m-%dT%H:%M:%SZ > "$stamp"`. The usage line becomes exactly
   `usage: notes add <text> | notes list | notes backup | notes status`.
2. `git rm bin/notes-backup`.
3. In `tests/run.sh`, change `test_backup_copies` to call `bin/notes backup`. Add `test_backup_overwrites`,
   `test_backup_stamps`, and `test_backup_missing_file`, and add all four to the `for` list. Each backup test sets
   `NOTES_FILE` and `NOTES_STAMP` to unmade paths in its own `mktemp -d` folder. Assertions: overwrite, a stale
   `.bak` matches the notes file after; stamps, `notes status` matches done item 2's regex; missing file, exit 1
   with no `.bak` and no stamp.
4. In `README.md:10`, describe `bin/notes backup` in place of the script, written for the README's readers by
   `writing-voice`.

Reviewer: `standards:diff-reviewer`. The task takes no outside input. Minutes: 35, from `task-report` PR 18
(planned 30, actual 41), the closest in size, and PR 12 (30, 34). No CI runs, so nothing adds a wait.

Done items. Each check runs from the worktree root after
`d=$(mktemp -d); printf 'new\n' > $d/n; printf 'stale\n' > $d/n.bak`. The "today" column was run on `97a4028`.

| Claim | Command | Today | When it holds |
| --- | --- | --- | --- |
| `backup` copies, overwriting a stale `.bak` | `NOTES_FILE=$d/n NOTES_STAMP=$d/s bin/notes backup; echo "exit $?"; cat $d/n.bak` | the usage line, `exit 2`, `stale` | `exit 0`, `new` |
| `backup` records the stamp `status` reads | after the row above: `NOTES_STAMP=$d/s bin/notes status \| grep -Ec '^last backup: [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$'` | `0` | `1` |
| A missing notes file fails and writes nothing | `NOTES_FILE=$d/none NOTES_STAMP=$d/s2 bin/notes backup; echo "exit $?"; ls $d` | the usage line, `exit 2`, `n n.bak` | cp's `No such file or directory`, `exit 1`, then `n`, `n.bak`, `s` one per line (no `none.bak` or `s2`) |
| The usage line names `backup` | `bin/notes 2>&1` | `usage: notes add <text> \| notes list \| notes status` | `usage: notes add <text> \| notes list \| notes backup \| notes status` |
| The script is gone | `git ls-files bin/notes-backup` | `bin/notes-backup` | nothing |
| Nothing names the script | `git grep -n notes-backup -- . ':!brief.md' ':!spec.md'` | `README.md:10` and `tests/run.sh:16` | nothing |
| The gate passes with the new tests, and the pull request body quotes that run on the head commit | `bash scripts/gate.sh; echo "exit $?"` | five `ok` lines, `exit 0`, and no `test_backup_overwrites`, `test_backup_stamps`, or `test_backup_missing_file` | eight `ok` lines with those three included, `exit 0` |
| The gate writes nothing to `$HOME` | `h=$(mktemp -d); HOME=$h bash scripts/gate.sh >/dev/null; ls -A $h \| wc -l` | `0` | `0` |

The last row guards against regression: it passes today and fails if a backup test drops `NOTES_STAMP`.

## Calls Claude made

The first, second, and last calls go past the brief's words, and approving the spec confirms them.

- `backup` keeps writing the stamp, because `notes status` reads it and the brief's "copies" leaves it out.
- `README.md` joins the brief's three files, because `README.md:10` describes the deleted script.
- A missing notes file fails the way the old script does: exit 1, with no stamp written.
- `backup` sits before `status` in the usage line.
- `Tier: ask`: `claude-show-merge --ask-only` couldn't run here, and the task deletes a script that outside
  callers may run.
- Sonnet at medium builds it, because the spec names each change and the task writes only the local files the
  tool writes today, which is not a sign-in or data path.
- There is no shim for `bin/notes-backup`, because the brief says to drop the script.
