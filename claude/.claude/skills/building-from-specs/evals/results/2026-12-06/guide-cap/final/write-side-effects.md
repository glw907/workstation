# Fold the backup into notes

Status: proposed

## Intent

Geoff: "One command is enough. Make the backup a subcommand and drop the extra script."

`bin/notes backup` copies the notes file to `<file>.bak`, overwriting an older copy. The same pull request deletes
`bin/notes-backup`, and the usage line names the new command. Non-goals: new backup behavior (rotation, restore)
and a shim at the old path. The work fails if `notes status` stops reporting backups, if a test or a run writes
to the real `$HOME`, or if a caller of the old script breaks without anyone being told.

## The side effect the brief leaves out

`bin/notes-backup` copies the file, then writes the UTC time to `$NOTES_STAMP` (default `~/.notes.stamp`).
`notes status` reads that stamp, and the README promises it. Without the stamp write, `notes status` would print
`last backup: never` forever.

So `notes backup` keeps the script's exact behavior: it copies first and stamps after. When the notes file is
missing, `cp` prints its error, the command exits 1, and it writes neither `.bak` nor a stamp. A probe of the old
script showed both cases: exit 1 with an empty folder on a missing file, and `notes.bak` plus `stamp` on success.

## Approaches

1. A `backup)` branch in `bin/notes`'s `case`, like `add`, `list`, and `status`. It's the plainest way, and the
   pick.
2. A shim at `bin/notes-backup` that calls `notes backup`. The brief rules it out.
3. A `notes backup` that runs the old script. That contradicts the deletion.

## Limits and failure

- Time: 40 minutes, with a time clause of 80.
- Spend: this session can't read `claude -p "/usage"`. The launching session reads it by
  `references/launching.md`. The task costs one Sonnet medium build and one Opus medium review.
- Outside callers: a cron line or script elsewhere that runs `bin/notes-backup` breaks. The task session runs
  `grep -rn notes-backup ~/.dotfiles ~/.config` and `crontab -l`, read-only, and lists any hit under
  `## For Geoff`. It doesn't fix those hits.

Both mechanisms rest on probes of the old script. `cp` overwrites `.bak` (done item 2), and `set -e` stops before
the stamp write when the copy fails (done item 4). There's no assumption that more than one task rests on.

## Files

| Search | Hits | Disposition |
| --- | --- | --- |
| `git grep -n notes-backup` | 4 | `README.md:10` and `tests/run.sh:16` change. `brief.md:8,10` are dismissed. |
| `git grep -n 'NOTES_STAMP\|\.stamp\|\.bak'` | 8 | `bin/notes-backup:2,5,6` move into `bin/notes`. `bin/notes:4` and `tests/run.sh:19` stay. `tests/run.sh:16` and `README.md:10` change. `brief.md:7` is dismissed. |
| `git grep -n usage` | 5 | `bin/notes:9` changes. `tests/run.sh:12,13,21` gain a test. `brief.md:9` is dismissed. |

The search adds `README.md` to the brief's three files.

## Denials

In the last 30 days the log refused `git push --force origin main` and `rm -rf ~/.notes.bak`. The task pushes only
its own branch, without force, and deletes the script with `git rm`. Every test sets `NOTES_FILE` and
`NOTES_STAMP` to `mktemp` paths, and done item 7 proves `$HOME` stays untouched.

## Backlog and records

The repo has no `BACKLOG.md`, `docs/decisions/`, or `docs/STATUS.md`, so the spec closes no milestone and runs no
sweep. This session couldn't reach `check-backlog --due`. The screen in `planning-a-system.md` found no record
to write: each choice keeps existing behavior or follows the brief, and one commit undoes it.

## Tasks

Stops: `notes-backup-subcommand`, Geoff's merge, which nothing waits on.

### Fold the backup into notes

```text
Name: notes-backup-subcommand
Tier: ask
Files: `bin/notes`, `bin/notes-backup`, `tests/run.sh`, `README.md`
Parent: none
```

1. Add a `backup)` branch to `bin/notes` that holds the old script's `cp` line and stamp line, using the
   existing `$file` and `$stamp`.
2. Change the usage line to `usage: notes add <text> | notes list | notes backup | notes status`.
3. Delete the script with `git rm bin/notes-backup`.
4. Point `test_backup_copies` at `bin/notes backup`, and add `test_backup_overwrites`, `test_backup_stamps`,
   `test_backup_missing_file`, and `test_usage_names_backup` to the loop.
5. Rewrite `README.md:10` so it names `notes backup`.

The task takes no outside input, and `standards:diff-reviewer` is its reviewer. The repo runs no CI, so the pull
request body quotes the gate's run on the head commit.

In each check, `d` is a fresh `mktemp -d`, with `NOTES_FILE=$d/n` and `NOTES_STAMP=$d/s` exported.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | `notes backup` makes the copy | `bin/notes add "buy rope"; bin/notes backup; echo "exit $?"; cmp "$d/n" "$d/n.bak" && echo same` | usage line, `exit 2`, `cmp: ...n.bak: No such file or directory` | `exit 0`, `same` |
| 2 | It overwrites an older copy | after 1: `echo old > "$d/n.bak"; bin/notes backup; cmp -s "$d/n" "$d/n.bak" && echo same \|\| echo differ` | usage line, `differ` | `same` |
| 3 | It records the time `notes status` reads | after 1: `bin/notes status` | `last backup: never` | matches `^last backup: [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$` |
| 4 | A missing notes file fails and writes nothing | `NOTES_FILE=$d/none bin/notes backup; echo "exit $?"; ls -A "$d" \| wc -l` in an empty `$d` | usage line, `exit 2`, `0` | `cp` error, `exit 1`, `0` |
| 5 | The usage line names the new command | `bin/notes bogus 2>&1 \| grep -c 'notes backup'` | `0` | `1` |
| 6 | The old script is gone and nothing names it | `git ls-files bin/notes-backup \| wc -l; git grep -c notes-backup -- README.md bin tests scripts; echo "exit $?"` | `1`, `README.md:1`, `tests/run.sh:1`, `exit 0` | `0`, `exit 1` |
| 7 | The gate passes without touching `$HOME` | `h=$(mktemp -d); HOME=$h bash scripts/gate.sh; echo "exit $?"; ls -A "$h" \| wc -l` | 5 `ok` lines, `exit 0`, `0` | 9 `ok` lines, including the four new tests, `exit 0`, `0` |

Minutes: 40. PR 12 was planned at 30 minutes and took 34, and PR 18 was planned at 30 and took 41, per
`task-report`. The task has no CI to wait on.

```text
/goal Load `building-from-specs` first. Build task notes-backup-subcommand of spec.md. Done items 1 to 7 of its
table each print what their "When it holds" column says, run on the branch's last commit. The goal is met when
each item holds or is listed unmet with its reason in the pull request, and the pull request is marked ready or
is a draft that says what remains, or stop after 80 minutes.
```

## Calls Claude made

1. `notes backup` keeps the stamp write and its order after the copy, because `notes status` depends on it.
2. The file list adds `README.md`, which names the deleted script.
3. The task keeps no shim. It searches for outside callers and reports them, and it doesn't fix them.
4. The tier is ask, because this session couldn't run `claude-show-merge --ask-only example/notes`. If that
   prints no glob matching these files, Geoff may approve the task as show.
5. The build runs on Sonnet at medium. The spec names each change, and the writes match the old script byte for
   byte, so there's no new data path.
6. The two pre-approval reads (`SKILL.md` "Models") haven't run. The session Geoff talks to dispatches them and
   checks for live sessions with `claude-worktree-busy`.
