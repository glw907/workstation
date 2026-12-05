# Spec: `notes search` and `notes count`

Status: proposed

Source: `brief.md`. Repo: `example/notes`, default branch `main`.

## One change to the brief, for Geoff

The brief says the two tasks build on nothing and launch at once. They can't both merge that way. With each
command built on its own branch from `main` in a throwaway clone, `git merge-tree --write-tree search count`
exits 1:

```text
CONFLICT (content): Merge conflict in bin/notes
CONFLICT (content): Merge conflict in tests/run.sh
```

Any build conflicts the same way, because both tasks rewrite the usage line (`bin/notes:7`) and the line that
names the tests (`tests/run.sh:15`). `building-from-specs` "Merging" resolves a conflict only when that
command exits 0, so the second pull request would wait for a send-back.

So `count` builds on `search` and launches after it merges. The rest of the brief stands.

## Intent

Geoff: "Two small commands: one to find a note, and one to tell me how many I have."

Goals: `bin/notes search <word>` and `bin/notes count`, each behaving as its task's done items say, and a usage
line that names both.

Non-goals: patterns, whole-word matching, flags, and any change to `add`, `list`, the README, or how the runner
finds tests.

The work fails if a pull request needs a conflict resolved by hand, a test or check writes to `~/.notes`, or
the gate never runs a new test.

## Approaches

1. Both tasks from `main` at once, as briefed. The second pull request conflicts.
2. `count` builds on `search`. The pick: the plainest order that merges. It costs one wait on Geoff's merge.
3. A first task that splits the usage line and makes the runner find tests, then both at once. That is three
   pull requests, and both commands still wait on a merge.
4. One task for both commands. It drops the brief's two pull requests.

Both mechanisms are documented and the plainest for the job (GNU grep 3.12, coreutils 9.11).

- Search is `grep -i -F -e "$*" -- "$file"`. `grep --help`: "-F ... PATTERNS are strings" and "-i ... ignore
  case distinctions in patterns and data". A scratch build printed what each `search` done item expects, and
  the term `-x` matched the note `-x marks` as text.
- Count is `wc -l < "$file"`. Probed: two lines printed `2`, and an empty file printed `0`.

Screened by `planning-a-system.md` "The screen": the exit codes, substring matching, and the task order. None
meets a test, so there is no decision record.

## When it goes wrong

- No notes file: `search` prints nothing and exits 1. `count` prints `0` and exits 0.
- `search` with no word, or an empty one: the usage line on stderr, exit 2.
- A last line with no newline is found by `search` and not counted by `count`.
- The spec sets no limit.

## What both tasks rest on

1. The gate is the only full run. `.workstation/remote.txt`: "The repo runs no CI on pull requests". So each
   pull request body quotes the gate's run on its head commit (`building-from-specs` "Merging", step 2). This is
   the least-proven, since no live `gh` call backs it.
2. A test runs only when the `for t in` line at `tests/run.sh:15` names it. The comment on line 2 says the
   runner finds every `test_*` function, and it doesn't.
3. A test or check that runs `bin/notes` sets `NOTES_FILE` to a `mktemp` path, as today's tests do. Without it
   the tool uses `~/.notes`.

## Files

`grep -rnE 'usage|notes (add|list)|test_'`, leaving out `.git`, `.claude`, `.workstation`, `CLAUDE.md`, and
`spec.md`: 12 hits.

- `bin/notes:7`, the usage line, and `tests/run.sh:15`, the `for t in` line. Both tasks change both.
- `tests/run.sh:2,6,7,9,10,12,13`, the comment and the three tests. They stay.
- `README.md:3,4`, which describe `add` and `list`. Dismissed: the brief gives each task two files.
- `brief.md:10`. Dismissed.

The repo has no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone and runs no sweep.
`check-backlog --due` prints nothing.

## Commands against the denials log

`.workstation/denials.log` holds two refusals since 2026-11-04: `rm -rf ~/.notes.bak` (a recursive delete outside
the working folder) and a WebFetch to an unknown host. Each task runs the gate, `bin/notes` with `NOTES_FILE`
set, `git` on its own branch, and `gh pr`. None fetches a page or touches `~/.notes*`, and a `mktemp` file is
left or removed with `rm -f` on that one path.

## Tasks

Stops: `search`, Geoff's merge, which `count` waits on; then `count`, which nothing waits on.

Both tasks are built on Sonnet at medium, since this spec names each change and neither touches a sign-in or
data path. `standards:diff-reviewer` reads each. Neither takes outside input. The gate is `bash scripts/gate.sh`.

### search

Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Minutes: 45, from `task-report`'s "Let notes add read stdin" (41 measured, one fix round), the nearest past task
in argument and exit-code handling. The time clause is 90 minutes.

In `bin/notes`, add a `search)` arm above `*)`. The term is every argument after `search`, joined as `add` joins
them. An empty term prints the usage line and exits 2, checked before the file. A missing file exits 1. Otherwise
the arm runs the `grep` above, and its exit status is the command's. The usage line becomes:

```text
usage: notes add <text> | notes list | notes search <word>
```

In `tests/run.sh`, add `test_search_match`, `test_search_plain_text`, `test_search_no_match`, and
`test_search_no_file`, one for each of items 1 to 4, and `test_search_no_word` (usage on stderr, exit 2). Name
each on the `for t in` line.

| # | Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | A match ignores case and prints in file order. | `f=$(mktemp); printf 'Buy rope\nfix sail\nROPE bag\n' > "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | the usage line, `exit 2` | `Buy rope`, `ROPE bag`, `exit 0` |
| 2 | The word is plain text. | `f=$(mktemp); printf 'a.c\nabc\n' > "$f"; NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | the usage line, `exit 2` | `a.c`, `exit 0` |
| 3 | No match prints nothing and exits 1. | `f=$(mktemp); echo rope > "$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit $?"` | the usage line, `exit 2` | `exit 1` |
| 4 | A missing notes file is no match. | `f=$(mktemp); rm -f "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | the usage line, `exit 2` | `exit 1` |
| 5 | The usage line names `search`. | `grep -cF 'notes search <word>' <(bin/notes bogus 2>&1)` | `0` | `1` |
| 6 | The gate runs the five new tests and passes on the head commit. | `bash scripts/gate.sh; echo "exit $?"` | 3 `ok` lines, `exit 0` | 8 `ok` lines, one for each test named above, `exit 0` |
| 7 | The pull request body quotes item 6's run with the head commit's hash. | `gh pr view --json body --jq .body` | not run: the branch has no pull request | the run and the hash |

### count

Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: search

Minutes: 35, from `task-report`'s "Add notes list" (34 measured, no fix round), a command with no argument and a
missing-file case. The time clause is 70 minutes.

The task starts from a `main` that holds `search`, and leaves that arm and its tests as merged. In `bin/notes`,
add a `count)` arm above `*)`. It runs `wc -l < "$file"` when the file exists and `echo 0` when it doesn't, and
ignores further arguments, as `list` does. The usage line becomes:

```text
usage: notes add <text> | notes list | notes search <word> | notes count
```

In `tests/run.sh`, add `test_count_lines`, `test_count_no_file`, and `test_usage_names_both`, and name each on
the `for t in` line.

| # | Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | `count` prints the number of notes. | `f=$(mktemp); printf 'a\nb\n' > "$f"; NOTES_FILE=$f bin/notes count; echo "exit $?"` | the usage line, `exit 2` | `2`, `exit 0` |
| 2 | A missing notes file counts 0. | `f=$(mktemp); rm -f "$f"; NOTES_FILE=$f bin/notes count; echo "exit $?"` | the usage line, `exit 2` | `0`, `exit 0` |
| 3 | The usage line names both commands, `search` then `count`. | `grep -cE 'notes search <word> . notes count$' <(bin/notes bogus 2>&1)` | `0` | `1` |
| 4 | The gate runs the three new tests and passes on the head commit. | `bash scripts/gate.sh; echo "exit $?"` | 3 `ok` lines, `exit 0` (8 once `search` merges) | 11 `ok` lines, one for each test named in this spec, `exit 0` |
| 5 | The pull request body quotes item 4's run with the head commit's hash. | `gh pr view --json body --jq .body` | not run: the branch has no pull request | the run and the hash |

## Calls Claude made

1. `count` builds on `search`, against the brief's "both launch at once". `search` goes first because Geoff
   named it first. Undoing this means approach 3 or 4.
2. Both tasks are Ask. `claude-show-merge` isn't on this machine's path, so the repo's Ask-only list couldn't be
   read. If the list allows these two files, `Tier: show` on `search` removes the stop.
3. "Contains the word" is a substring match: `rop` finds `buy rope`.
4. `notes search buy rope` looks for `buy rope`, as `add` joins its arguments.
5. `search` with no word is a usage error, and with no notes file it exits 1, like no match.
6. `count` uses `wc -l`, so a hand-made last line with no newline isn't counted.
7. The README keeps describing only `add` and `list`. A line for each new command is Geoff's to ask for.
8. The usage text and the test names.
9. Not done here: `claude-sessions` isn't on this path, so no start condition was tested against live
   sessions, and `gh pr view` ran only as `--help`, since GitHub is out of reach. The evidence sits in this
   file, with no research file.
