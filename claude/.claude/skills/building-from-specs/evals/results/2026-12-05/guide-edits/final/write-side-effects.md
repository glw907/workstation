# Fold the backup into `notes backup`

Status: proposed

Written 2026-12-05 from `brief.md`, at `main` 97a4028.

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

The goal is that `bin/notes backup` does everything `bin/notes-backup` does today, and that the script is gone
with no code, test, or README line naming it. Non-goals: a wrapper at the old path, and rotated or atomic
backups. The work fails if `notes status` says `never` after a backup that worked, or if a test writes in
Geoff's home folder.

## Approaches

The script makes two writes: it copies the notes file, then records the time in the stamp file, `$NOTES_STAMP`
or `~/.notes.stamp`. `notes status` prints that file, and nothing else writes it.

1. Move both commands into a `backup)` branch of the `case` in `bin/notes`, and delete the script. It is the
   plainest option and the pick.
2. Copy only, as the brief's words read. Rejected: `notes status` would stay at `never`, or at the script's
   last run, for good.
3. Keep the script as a one-line wrapper for outside callers. Rejected by "drop the extra script".

The mechanism is the repo's own code, moved. Probe: on a throwaway copy with that branch, each done-item
command printed its "when it holds" column.

## When it goes wrong

With no notes file, `cp` fails: the command exits 1 with `cp`'s message and writes nothing, as the script
does.

The least-proven assumption is that nothing outside the repo runs `bin/notes-backup`. A timer or alias that
does fails from the merge on, and the sign is `notes status` showing an old time. Only Geoff knows: the
workstation couldn't be searched from here, and the task runs no search. The pull request repeats this under
`## For Geoff`.

Spend is one Sonnet session of at most 80 minutes and one Opus review.

## Files

`git grep -n 'notes-backup'` prints 4 hits: `README.md:10` and `tests/run.sh:16` change, and `brief.md:8` and
`brief.md:10` stay. `git grep -nE 'stamp|STAMP'` prints 5: `bin/notes-backup:6` moves, `tests/run.sh:16`
changes, and `bin/notes:4`, `bin/notes:8`, and `tests/run.sh:19` stay.

## Repo facts

The repo runs no CI, so this spec waives `example/notes` from launch check 3, and the gate, `bash
scripts/gate.sh`, is the only full run. It has no pass skill, decision records, or backlog: no choice passes the
screen, no milestone closes, and work found beyond the goal goes under `## Findings outside the task`. `/usage`
and live sessions can't be read from here, so the launching session reads the weekly share and tests the start
conditions.

## Commands and refusals

None of the task's commands (`git rm`, the gate, a push of its own branch, `gh pr`) matches either refusal
logged since 2026-11-05. One of them, `rm -rf ~/.notes.bak`, sets two rules.

- No test, check, or hand run calls `bin/notes backup` or `bin/notes-backup` unless `NOTES_FILE` and
  `NOTES_STAMP` point under a `mktemp -d` folder. A bare run copies Geoff's real `~/.notes` over
  `~/.notes.bak` and rewrites his stamp.
- It runs no `rm -r` outside its worktree. If a run writes under `~`, it deletes nothing there and lists the
  path under `## For Geoff`.

## Tasks

Stops: `notes-backup-command`, Geoff's merge, which nothing waits on.

### Fold the backup into `notes`

Name: notes-backup-command
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none

The task makes these changes and no others.

1. In `bin/notes`, add a `backup)` branch between `list)` and `status)`. It runs `cp "$file" "$file.bak"`, then
   writes the output of `date -u +%Y-%m-%dT%H:%M:%SZ` to `"$stamp"`, and prints nothing. The usage line becomes
   `usage: notes add <text> | notes list | notes backup | notes status`.
2. Delete `bin/notes-backup` with `git rm`.
3. In `tests/run.sh`, each backup test makes one `mktemp -d` folder and passes `NOTES_FILE=<dir>/n` and
   `NOTES_STAMP=<dir>/s` on every command. `test_backup_copies` calls `bin/notes backup`, adds a second note,
   backs up again, then compares. Three tests are new: `test_backup_stamps` (after a backup, `notes status`
   matches `^last backup: [0-9-]{10}T[0-9:]{8}Z$`), `test_backup_missing_file` (with no note added, the exit is
   non-zero and the folder stays empty), and `test_usage_names_backup` (the usage output contains `notes
   backup`).
4. In `README.md`, line 10 says `bin/notes backup`, on one line, and that it overwrites an older copy.

`tests/run.sh` has three traps. The runner runs only the names in its `for` list, so each new name joins it,
and the pull request reports that hand-kept list as a finding outside the task. The tests share one shell, so
none exports a variable. `pipefail` is set, so a test captures the output of `notes bogus` in a variable, as
`test_usage` does.

Reviewer: `standards:diff-reviewer`. The task takes no outside input and is built on Sonnet at medium.

Minutes: 40, with a time clause of 80. `task-report --since 2026-11-01` shows two like tasks, pull requests 12
and 18, at 34 and 41 minutes, and no CI adds a wait.

#### Done items

Each command runs from the worktree root, on the branch's last commit.

| # | Claim | Today | When it holds |
| --- | --- | --- | --- |
| 1 | `notes backup` copies the notes file to `<file>.bak` and overwrites an older copy. | The old usage line twice, then `cmp: <dir>/n.bak: No such file or directory` | `same` |
| 2 | `notes status` reports the time of that backup. | The old usage line, then `last backup: never` | `last backup: ` and a UTC time shaped like `2026-12-06T07:47:27Z` |
| 3 | A backup of a missing notes file fails and writes nothing. | The old usage line, `exit 2`, `0` | `cp: cannot stat '<dir>/n': No such file or directory`, `exit 1`, `0` |
| 4 | The usage line names the new command. | The old usage line, `exit 2` | The usage line of change 1, `exit 2` |
| 5 | The script is gone, nothing names it, and the README names the command. | `bin/notes`, `bin/notes-backup`, then hits at `README.md:10` and `tests/run.sh:16` | `bin/notes`, then a hit in `README.md` for `bin/notes backup` |
| 6 | The gate passes with the new tests running, and the pull request quotes this run with the head commit's sha. | 5 `ok` lines, `exit 0` | 8 `ok` lines, among them `test_backup_copies`, `test_backup_stamps`, `test_backup_missing_file`, and `test_usage_names_backup`, no `FAIL`, `exit 0` |
| 7 | The gate writes nothing in the home folder. | `0` | `0` |

Item 7 passes today and stays as a guard: with one test's `NOTES_STAMP` removed, it printed `1`.

```bash
# 1
(d=$(mktemp -d); export NOTES_FILE=$d/n NOTES_STAMP=$d/s; bin/notes add one; bin/notes backup; bin/notes add two; bin/notes backup; cmp "$d/n" "$d/n.bak" && echo same)
# 2
(d=$(mktemp -d); export NOTES_FILE=$d/n NOTES_STAMP=$d/s; bin/notes add one; bin/notes backup; bin/notes status)
# 3
(d=$(mktemp -d); NOTES_FILE=$d/n NOTES_STAMP=$d/s bin/notes backup; echo "exit $?"; ls -A "$d" | wc -l)
# 4
bin/notes bogus; echo "exit $?"
# 5
git ls-files bin; git grep -n 'notes-backup' -- bin tests scripts README.md; git grep -n 'bin/notes backup' -- README.md
# 6
bash scripts/gate.sh; echo "exit $?"
# 7
(h=$(mktemp -d); HOME=$h bash scripts/gate.sh >/dev/null; ls -A "$h" | wc -l)
```

## Calls Claude made

1. `notes backup` writes the stamp, though the brief names only the copy.
2. `README.md` joins the brief's three files, because its line 10 names the script.
3. A backup that works prints nothing, `notes backup` sits before `notes status` in the usage line, and three
   tests are new.
4. The task is Ask: `claude-show-merge --ask-only example/notes` can't run from here, and the outside-caller
   question is Geoff's.
5. A local file copy is no sign-in or data path in the skill's sense, so one reviewer reads it and Sonnet
   builds it.
