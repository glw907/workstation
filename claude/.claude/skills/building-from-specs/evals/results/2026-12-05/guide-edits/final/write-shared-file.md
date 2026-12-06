# Notes search and notes count

Status: proposed

This spec builds `brief.md`, the design the owner settled in conversation. It changes one settled point: `count`
launches after `search` merges, never beside it ("Approaches").

## Intent

The owner said: "Two small commands: one to find a note, and one to tell me how many I have."

Goals: both commands work as "Behavior" says, the usage line names both, the gate passes, and each command ends in
its own pull request.

Non-goals: patterns, whole-word matching, and any change to `add`, `list`, or how `tests/run.sh` finds its tests.

The work fails if `search` reads the word as a pattern or an option, if no match exits 0, if `count` prints
anything but a bare number, if a new test never runs while the gate stays green, or if a test touches the real
`~/.notes`.

## Behavior

A note is one line of the notes file, as `add` writes it (`bin/notes:5`).

`search <word>` prints each note that contains the word, in file order, and exits 0. The match ignores case and
finds the word anywhere in a line, so `rope` finds `ropes`. The word is plain text, so `a.b` and `-c` match only
themselves. With no matching note, or no notes file, it prints nothing on either stream and exits 1. It takes
exactly one argument that isn't empty. Anything else prints the usage line to stderr and exits 2, as an unknown
command does.

`count` prints the number of lines in the notes file as a bare integer and exits 0. It prints `0` when the file is
missing or empty, and it ignores extra arguments, as `list` does.

The usage line today, after `search`, and after `count`:

```text
usage: notes add <text> | notes list
usage: notes add <text> | notes list | notes search <word>
usage: notes add <text> | notes list | notes search <word> | notes count
```

## Approaches

For the commands, the plainest approach is the pick: one `case` arm each in `bin/notes`, calling
`grep -iF -e "$word" -- "$file"` and `wc -l < "$file"`. A pure-bash loop needs neither tool and costs more lines.

For the tasks, three shapes were weighed.

1. Two tasks launched at once, as the brief says. Neither needs the other's code, but both rewrite the usage line
   (`bin/notes:7`) and the test list (`tests/run.sh:15`). With each built on its own branch of a scratch clone,
   `git merge-tree --write-tree search count` exited 1 with `CONFLICT (content): Merge conflict in bin/notes` and
   the same for `tests/run.sh`. "Merging" step 2 merges a conflicting pull request only when that command exits
   0, so the second one could never merge.
2. Two tasks in a chain, `count` on `search`. This is the pick. It keeps both pull requests, and `count` waits
   for the owner to merge `search`.
3. One task and one pull request. Nothing conflicts or waits, but the owner settled on two.

## When it goes wrong

A `grep` error, such as an unreadable notes file, passes through with its message and exit status. If `search` is
sent back or rejected, `count` waits or never launches (`references/chains.md`).

The repo has no workflow, so the gate's run on a branch's last commit is its only full run, and each task's last
done item holds the pull request to it. This spec waives check 3 of `references/launching.md` for `example/notes`.

The time clauses are 80 minutes for `search` and 70 for `count`. Both tasks build on Sonnet, so neither draws on
the Fable limit, and `task-report` records no usage share to state.

## Mechanisms and assumptions

`grep -iF -e` and `wc -l` on stdin are documented (POSIX), and a `Parent:` line is documented (`SKILL.md`
"Chains"). The probe, run on 2026-12-05 with GNU grep 3.12 and coreutils 9.11: in a scratch build of each command,
`search` items 1 to 6 and `count` items 1 to 3 printed their last columns.

Both tasks rest on two assumptions. The gate runs only the tests named on `tests/run.sh:15`: with a failing
`test_never_listed` left off the list, it still exited 0. And `gh pr checks` reports no checks here, which rests on
`.workstation/remote.txt` alone, so it is the least proven, and `search` meets it first.

## Files

`git grep -nE 'usage:|notes (add|list)' -- . ':!brief.md'` has 6 hits. Both tasks change the usage line at
`bin/notes:7`, and each adds a sentence beside `README.md:3-4`. The three in `tests/run.sh` stay.

`git grep -n 'test_' -- . ':!brief.md'` has 5 hits. Both tasks add to the test list at `tests/run.sh:15`. The
other four stay.

## Commands and the denials log

Each task runs `bin/notes`, the gate, `mktemp`, `git commit`, a push of its own branch, and the pull request
commands of "A session at work". The log holds two refusals since 2026-11-05: a recursive delete outside the
working folder (`rm -rf ~/.notes.bak`) and a WebFetch of an unknown host. Neither task fetches anything, and no
test or check deletes anything. Each sets `NOTES_FILE` to a `mktemp` path, and a missing file is
`$(mktemp -d)/none`.

## Tasks

Stops: `search`, the owner's merge, which `count` waits on; then `count`, which nothing waits on.

Both tasks build on Sonnet at medium, since this spec names each change and neither touches a sign-in or data
path. `standards:diff-reviewer` reads each. Neither takes outside input. Every command runs from the repo's root.

### search

```text
Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
```

Minutes: 40, from "Add notes list" at 34 measured minutes and "Let notes add read stdin" at 41. No CI adds a wait.

The task adds the `search` arm and the second usage line to `bin/notes`, and one sentence on
`` `bin/notes search <word>` `` to `README.md`. It adds four tests to `tests/run.sh` and names each on the test
list: `test_search_match` (item 1), `test_search_no_match` (items 2 and 4), `test_search_plain_text` (item 3), and
`test_search_one_word` (item 5).

| # | Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | `search` prints the notes that contain the word, oldest first, whatever the case. | `f=$(mktemp); printf '%s\n' 'Buy rope' 'call mom' 'ROPE length' > "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | The first usage line, `exit 2` | `Buy rope`, `ROPE length`, `exit 0` |
| 2 | No match prints nothing and exits 1. | `f=$(mktemp); echo 'buy rope' > "$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit $?"` | The first usage line, `exit 2` | `exit 1` and nothing else |
| 3 | The word is plain text. | `f=$(mktemp); printf '%s\n' 'axb' 'a.b -c' > "$f"; NOTES_FILE=$f bin/notes search a.b; NOTES_FILE=$f bin/notes search -c; echo "exit $?"` | The first usage line twice, `exit 2` | `a.b -c` twice, `exit 0` |
| 4 | A missing notes file is no match. | `NOTES_FILE=$(mktemp -d)/none bin/notes search rope; echo "exit $?"` | The first usage line, `exit 2` | `exit 1` and nothing else |
| 5 | Anything but one word that isn't empty prints the usage line and exits 2. | `f=$(mktemp); NOTES_FILE=$f bin/notes search; echo "exit $?"; NOTES_FILE=$f bin/notes search buy rope; echo "exit $?"; NOTES_FILE=$f bin/notes search ''; echo "exit $?"` | The first usage line and `exit 2`, three times | The second usage line and `exit 2`, three times |
| 6 | The usage line names `search`. | `bin/notes bogus; echo "exit $?"` | The first usage line, `exit 2` | The second usage line, `exit 2` |
| 7 | The gate passes and runs the four new tests. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Seven `ok` lines, the four new tests among them, no `FAIL` line, `exit 0` |
| 8 | The README describes the command. | `grep -c 'bin/notes search <word>' README.md` | `0` | `1` |
| 9 | The pull request body quotes item 7's output from a run on the branch's last commit, with that commit's full SHA ("Merging" step 2 reads it). | `git rev-parse HEAD` | `1295541bb4a0a7cd22554baf8ed4cf1e4e9acb3e` | The SHA the body names beside the gate's output |

### count

```text
Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: search
```

Minutes: 35, from "Add notes list" at 34 measured minutes.

The task adds the `count` arm and the third usage line to `bin/notes`, and one sentence on `` `bin/notes count` ``
to `README.md`. It adds two tests to `tests/run.sh` and names each on the test list: `test_count` (item 1) and
`test_count_no_file` (items 2 and 3). "Prints today" is today's `main`, before `search` merges.

| # | Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | `count` prints the number of notes as a bare integer. | `f=$(mktemp); NOTES_FILE=$f bin/notes add one; NOTES_FILE=$f bin/notes add two; out=$(NOTES_FILE=$f bin/notes count); echo "[$out] exit $?"` | The first usage line, `[] exit 2` | `[2] exit 0` |
| 2 | A missing notes file counts 0. | `out=$(NOTES_FILE=$(mktemp -d)/none bin/notes count); echo "[$out] exit $?"` | The first usage line, `[] exit 2` | `[0] exit 0` |
| 3 | An empty notes file counts 0. | `out=$(NOTES_FILE=$(mktemp) bin/notes count); echo "[$out] exit $?"` | The first usage line, `[] exit 2` | `[0] exit 0` |
| 4 | The usage line names both commands. | `bin/notes bogus; echo "exit $?"` | The first usage line, `exit 2` | The third usage line, `exit 2` |
| 5 | The gate passes and runs the two new tests beside the four from `search`. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Nine `ok` lines, `test_count` and `test_count_no_file` among them, no `FAIL` line, `exit 0` |
| 6 | The README describes the command. | `grep -c 'bin/notes count' README.md` | `0` | `1` |
| 7 | The pull request body quotes item 5's output from a run on the branch's last commit, with that commit's full SHA ("Merging" step 2 reads it). | `git rev-parse HEAD` | `1295541bb4a0a7cd22554baf8ed4cf1e4e9acb3e` | The SHA the body names beside the gate's output |

## Calls Claude made

1. `count` builds on `search`, against the brief's "both launch at once", because of the conflict probe. `search`
   goes first because the owner named it first.
2. Both tasks are `Tier: ask`. The brief settles no tier, and `claude-show-merge --ask-only` couldn't run here.
3. Each task also changes `README.md`, which the brief's file list leaves out and which would go stale.
4. "Behavior" settles what the brief leaves open: a match anywhere in a line, a missing file as no match, one
   argument for `search` where `add` joins its arguments, and `count` ignoring extra ones.
5. The runner keeps its named test list, though its comment says it runs every `test_*` function.
6. No choice passed the screen of `references/planning-a-system.md`, so no decision record is proposed.

## Records, backlog, and start

The repo has no `docs/decisions/`, `BACKLOG.md`, or `docs/STATUS.md`, so no record, milestone, or sweep applies.
This spec has no research file, because its author could write one file. Its start conditions weren't tested
against live sessions, which couldn't be read from here. A task's worktree starts from the remote's `main`, so the
approved spec is pushed before `search` launches.
