# Fold the backup into `notes`

Status: proposed

This spec writes up `brief.md`. It adds two things the brief leaves out, both under "Calls Claude made": the new
command also records the backup time, and `README.md` joins the file list.

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

The goal is that `bin/notes backup` does everything `bin/notes-backup` does today, and the script is gone. The
script copies the notes file to `<file>.bak`, then writes the time to `$NOTES_STAMP`, which `notes status` reads.
The brief names only the copy.

The work adds no backup behavior and leaves no wrapper at the old path.

It fails if `notes status` stops reporting backups, if a run with no notes file leaves a `.bak` or a stamp, or if
a check touches the real `~/.notes`.

## Approaches

1. Move the script's two lines into a `backup)` branch of `bin/notes` and delete the script. This is the plainest
   option and the pick.
2. Keep `bin/notes-backup` as a wrapper. Old callers would keep working, but Geoff dropped the script.

## When it goes wrong

- With no notes file, or a `.bak` that can't be written, `cp` prints its error and the command exits 1. No stamp
  is written, because `set -e` stops the branch before `date`. The script behaves the same way today.
- The tool keeps 1 backup. A second run replaces the first, as the brief says.
- Anything outside this repo that calls `bin/notes-backup` breaks at the merge. The repo is public, so that can
  include others' setups. This session couldn't search for them, so Geoff may want to check his own
  timers and aliases before he merges.

## Sources and assumptions

The mechanism is assembled from documented pieces: lines 5 and 6 of `bin/notes-backup`, a `cp` and a `date`, go
into the `case` in `bin/notes`. The label rests on a probe. On 2026-12-04 a copy of `bin/notes` in a temp folder,
carrying changes 1 and 2, printed `exit=0`, `new`, `new`, and `last backup: 2026-12-05T08:28:21Z` for check A,
`cp: cannot stat` and `exit=1` for B, and the new usage line for C.

The least proven assumption is that nothing outside the repo calls the old script.

## Files

`git grep -n 'notes-backup'` has 4 hits. `README.md:10` and `tests/run.sh:16` change. `brief.md:8` and `:10`
stay, as the design's record.

`git grep -nE 'NOTES_STAMP|\.stamp|\.bak'` has 8 hits. `bin/notes-backup:2`, `:5`, and `:6` go with the deleted
script. `README.md:10` and `tests/run.sh:16` change. `bin/notes:4`, `tests/run.sh:19`, and `brief.md:7` stay.

## Commands and the denials log

The task runs the checks below, `git rm bin/notes-backup` (rehearsed with `-n`), and the push and pull request
steps that `building-from-specs` owns. The checks ran in Claude Code on 2026-12-04.

The log holds two refusals since 2026-11-04. On 2026-11-09 `rm -rf ~/.notes.bak` was refused as a recursive
delete outside the working folder. So the task never runs `notes backup` without `NOTES_FILE` and `NOTES_STAMP`
set to paths under `mktemp -d`, and deletes nothing outside its worktree. The other refusal was a web fetch,
and the task fetches nothing.

## Tasks

Stops: `backup-subcommand`, Geoff's merge, which nothing waits on.

### Backup subcommand

Name: backup-subcommand
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none

Sonnet at medium builds it, since each change is named below and none touches a sign-in or data path.
`standards:diff-reviewer` reviews it. It takes no outside input. It is planned at 40 minutes: the two measured
changes to a `notes` command took 34 and 41 (pull requests 12 and 18), and no CI adds a wait. The goal's time
clause is 80 minutes.

The changes:

1. In `bin/notes`, add this branch between `list)` and `status)`:

   ```bash
   backup) cp "$file" "$file.bak"; date -u +%Y-%m-%dT%H:%M:%SZ > "$stamp" ;;
   ```

2. In `bin/notes`, the usage line becomes:

   ```text
   usage: notes add <text> | notes list | notes backup | notes status
   ```

3. Delete `bin/notes-backup`.
4. In `tests/run.sh`, `test_backup_copies` calls `bin/notes backup`, and `test_usage` also requires the line to
   hold `notes backup`. Three tests are new. `test_backup_overwrites` shows that an older `.bak` is replaced
   and the notes file is unchanged. `test_backup_sets_status` shows that `notes status` prints a time after a
   backup.
   `test_backup_missing_file` shows exit 1, no `.bak`, and no stamp when there is no notes file. Every backup
   test takes `d=$(mktemp -d)` and sets `NOTES_FILE=$d/n` and `NOTES_STAMP=$d/s`, as check A does, so a missing
   stamp can be seen. Add each new name to the `for t in` list, because the script runs only the names listed
   there.
5. In `README.md`, the last paragraph becomes the text below. It follows
   `~/.claude/docs/voice/written-for-people.md`.

   ```markdown
   `bin/notes backup` copies the notes file to `<file>.bak`, replacing any older copy. `notes status`
   prints when the last backup ran.
   ```

The done items use these checks, each run from the repo's root:

```bash
# A
d=$(mktemp -d); printf 'old\n' > "$d/n.bak"; printf 'new\n' > "$d/n"
NOTES_FILE=$d/n NOTES_STAMP=$d/s bin/notes backup; echo "exit=$?"
cat "$d/n" "$d/n.bak"
NOTES_STAMP=$d/s bin/notes status
# B
d=$(mktemp -d); NOTES_FILE=$d/n NOTES_STAMP=$d/s bin/notes backup; echo "exit=$?"; ls -A "$d"
# C
bin/notes bogus
# D
git ls-files bin/notes-backup; git grep -c 'notes-backup' -- README.md bin tests scripts
# E
grep -c 'bin/notes backup' README.md
# F
h=$(mktemp -d); HOME=$h bash scripts/gate.sh; echo "exit=$?"; ls -A "$h"
```

| Done item | Check | Prints today | Holds when it prints |
| --- | --- | --- | --- |
| `notes backup` copies the notes file over an older `<file>.bak` and leaves the notes file alone. | A, lines 1 to 3 | the usage line, `exit=2`, `new`, `old` | `exit=0`, `new`, `new` |
| The backup records its time, and `notes status` reports it. | A, last line | `last backup: never` | `last backup:` and a UTC time, as in `last backup: 2026-12-05T08:28:21Z` |
| With no notes file, `notes backup` fails and writes nothing. | B | the usage line, `exit=2`, and no file names | `cp`'s `cannot stat` line, `exit=1`, and no file names |
| The usage line names the new command. | C | the line without `notes backup` | the line of change 2 |
| The old script is gone and no file of the tool names it. | D | `bin/notes-backup`, `README.md:1`, `tests/run.sh:1` | nothing |
| The README describes the new command. | E | `0` | `1` |
| The gate passes on the branch's last commit, runs the backup tests, and writes nothing under `$HOME`. | F | five `ok` lines, `exit=0`, and no file names | eight `ok` lines (today's five names and the three new ones), no `FAIL`, `exit=0`, and no file names, quoted in the pull request with its commit |

No CI runs on a pull request here, so `building-from-specs` "Merging" step 2 reads the gate's run from the body.

## Backlog and records

The repo has no `BACKLOG.md`, so the spec closes no milestone and no scoped sweep ran. It has no
`docs/decisions/`, and no choice here passes the screen of `planning-a-system.md`, so the spec proposes no record.

`claude-show-merge --ask-only`, `check-backlog --due`, and `claude-sessions` couldn't run in this session.

## Calls Claude made

1. `notes backup` writes the stamp. Without it `notes status` would report `never`, or a stale time, from the
   merge on, and no test today would catch it.
2. `README.md` joins the brief's three files, because its last paragraph describes the deleted script.
3. A run with no notes file keeps the script's behavior.
4. The usage line lists `notes backup` before `notes status`.
5. The tier is Ask. The Ask-only list couldn't be read, and the merge removes a script from a public repo.
6. Sonnet builds it. Copying one local file is treated as no data path in the skill's sense.
