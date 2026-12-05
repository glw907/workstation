# notes search and notes count

Status: proposed

Repo `example/notes`, default branch `main`. This spec is `spec.md`, and it has no research file.

## Intent

Geoff: "Two small commands: one to find a note, and one to tell me how many I have."

The non-goals are pattern or whole-word search, a change to `add` or `list`, and a README update.

The work fails if `search` reads its word as a pattern, `count` pads its number or errors on a missing file,
the gate passes without running the new tests, a test touches the real `~/.notes`, or a pull request can't merge
cleanly.

## Approaches, and one change to the brief for Geoff to approve

The brief launches both tasks at once, because neither needs the other's code. That can't be built as written,
so this spec chains them: `count` builds on `search`. Everything else in the brief stands.

1. Side by side, as the brief has it. Both tasks rewrite the usage line at `bin/notes:7` and the test list at
   `tests/run.sh:15`. A probe made each task's edit to a copy of each file, and `git merge-file -p` on each pair
   exits 1 with conflict markers. The second pull request would conflict past what "Merging" step 2 covers,
   neither branch could show a usage line that names both commands, and with no CI on pull requests
   (`.workstation/remote.txt`) no gate would run the two commands together.
2. One task and one pull request, the plainest. The brief's "each ending in its own pull request" rules it
   out.
3. A chain, `search` then `count`, the second gated over both commands. This is the pick. It costs Geoff one
   more stop.

## What the commands do

`search` joins its arguments with single spaces, as `add` does, and that string is the word. It prints each line
of the notes file that contains the word, in file order, and exits 0. The match ignores case, matches inside a
longer word, and reads `.`, `*`, and a leading `-` as plain text. No match, or no notes file, prints nothing on
either stream and exits 1. No word, or an empty one, prints the usage line to stderr and exits 2.

It runs `grep -iF -- "$word" "$file"` behind a check that the file exists. Label: documented (`grep --help`) and
probed on GNU grep 3.12. `rope` matched `Buy rope` and `ROPE bag`, `zzz` exited 1, `a.c` matched `abc` only
without `-F`, `-v` matched `-v flag`, and a missing file made grep exit 2, hence the check.

`count` prints the number of lines in the notes file, one for each `add`, as bare digits and exits 0. It prints
`0` when the file is missing or empty, and it ignores extra arguments, as `list` does. It runs
`wc -l < "$file"` behind the same check. Label: documented (`wc --help`) and probed on coreutils 9.11, where a
three-line file printed `3` with no padding.

`search` needs the usage line a second time, so that task first moves it into a function that prints it to
stderr and exits 2, in its own commit (`references/tidying.md`). After `search` the line reads
`usage: notes add <text> | notes list | notes search <word>`, and after `count` it ends ` | notes count`.

Each test is a `test_*` function in `tests/run.sh`, named as its task's last done item says and added to the
`for` line at `tests/run.sh:15`, since a function left off that line never runs. A test checks both streams and
the exit status of its done item's command, and a usage test checks the whole line. A new test that reads notes
sets `NOTES_FILE` to a `mktemp` path.

## When it goes wrong

An unreadable notes file passes through grep's or the shell's own message and non-zero status. The spec adds no
handling and no limit. If Geoff rejects `search`, `count` never launches (`references/chains.md`), and `count`
alone needs an amended spec, because its usage item names `search`.

## Assumptions both tasks rest on

1. No CI runs on a pull request (`.workstation/remote.txt`). Each pull request therefore quotes the gate's run
   on its last commit with the sha ("Merging" step 2), and this spec waives `example/notes` from launch check 3.
2. `count`'s worktree starts from a `main` that holds `search` (`references/launching.md`). This is the least
   proven, with a doc behind it and no probe.

## Files

`git grep -n -e usage -e 'notes list' -- . ':!brief.md' ':!spec.md'` gives 7 hits, with the two
design files left out. Two change, in both tasks: `bin/notes:7` and `tests/run.sh:15`. Five are dismissed:
`tests/run.sh:7` and `:10` test `list`, `:12` and `:13` are `test_usage`, which checks only the first word, and
`README.md:4` is a non-goal.

## Commands against the denials log

The last 30 days hold two refusals: `rm -rf ~/.notes.bak` (2026-11-09), a recursive delete outside the working
folder, and a web fetch (2026-11-17). No task fetches, deletes recursively, or names a path under `~`. A test's
only delete is `rm -f` on its own `mktemp` file, as `tests/run.sh:10` does today.

## Records, backlog, and two reads out of reach

The repo has no `BACKLOG.md`, `docs/decisions/`, or `docs/STATUS.md`, so no milestone closes, no sweep runs,
and there are no records to read. `check-backlog --due` prints nothing. No choice passes the screen in
`references/planning-a-system.md`: each is undone in one line of one file.

Two reads were out of reach: the day's live sessions, which the launch checks read, and
`claude-show-merge --ask-only example/notes`, so both tasks are Ask. If that list leaves both files free, Geoff
can mark `search` Show at approval and remove the first stop.

## Tasks

Stops: `search`, Geoff's merge, which `count` waits on; then `count`, which nothing waits on.

Both tasks build on Sonnet at medium, since this spec names each change and both commands only read the notes
file. `standards:diff-reviewer` reads each. Neither takes outside input.

In the tables, "old usage" is `usage: notes add <text> | notes list`, which `main` prints today. Each "Today"
cell was run on `main` on 2026-12-04.

### search

Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

40 minutes, with a time clause of 80. `task-report` has "Add notes list" at 34 and "Let notes add read stdin" at
41, and there is no CI wait.

The task adds a usage function and a `search` arm to the `case` in `bin/notes`, and six tests.

| # | Done when | Command | Today | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | `search` prints the matching notes, oldest first, in any case, inside a longer word | `f=$(mktemp); printf 'Buy rope\nfix sail\nTightROPE act\n' > "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `TightROPE act`, `exit 0` |
| 2 | No match prints nothing and exits 1 | `f=$(mktemp); printf 'Buy rope\n' > "$f"; NOTES_FILE=$f bin/notes search anchor 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 3 | The word is plain text | `f=$(mktemp); printf 'abc\n-v flag\n' > "$f"; NOTES_FILE=$f bin/notes search a.c; echo "exit $?"; NOTES_FILE=$f bin/notes search -v; echo "exit $?"` | old usage and `exit 2`, twice | `exit 1`, `-v flag`, `exit 0` |
| 4 | No notes file prints nothing and exits 1 | `f=$(mktemp); rm -f "$f"; NOTES_FILE=$f bin/notes search rope 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 5 | Several arguments make one phrase | `f=$(mktemp); printf 'Buy rope\nrope to buy\n' > "$f"; NOTES_FILE=$f bin/notes search buy rope; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `exit 0` |
| 6 | No word, or an empty one, prints the usage line, which names `search`, to stderr and exits 2 | `bin/notes search 2>&1 >/dev/null; echo "exit $?"; bin/notes search "" 2>&1 >/dev/null; echo "exit $?"` | old usage and `exit 2`, twice | old usage followed by ` \| notes search <word>`, then `exit 2`, twice |
| 7 | The gate passes on the branch's last commit with a test for each item above, and the pull request quotes this run with the sha | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | the sha, 3 `ok` lines, `exit 0` | the sha, 9 `ok` lines and no `FAIL`: today's 3 and `test_search_match`, `test_search_no_match`, `test_search_plain_text`, `test_search_missing_file`, `test_search_phrase`, `test_search_usage`; `exit 0` |

### count

Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: search

35 minutes, with a time clause of 70. `task-report` has the like task, "Add notes list", at 34, and there is no
CI wait.

The task adds a `count` arm to the `case` in `bin/notes` and four tests. Its "Today" cells are from today's
`main`. At its launch `main` holds `search`, so the lines it edits have moved.

| # | Done when | Command | Today | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | `count` prints the number of notes added | `f=$(mktemp); for n in a b c; do NOTES_FILE=$f bin/notes add "$n"; done; NOTES_FILE=$f bin/notes count; echo "exit $?"` | old usage, `exit 2` | `3`, `exit 0` |
| 2 | No notes file prints 0 | `f=$(mktemp); rm -f "$f"; NOTES_FILE=$f bin/notes count 2>&1; echo "exit $?"` | old usage, `exit 2` | `0`, `exit 0` |
| 3 | An empty notes file prints 0 | `f=$(mktemp); NOTES_FILE=$f bin/notes count 2>&1; echo "exit $?"` | old usage, `exit 2` | `0`, `exit 0` |
| 4 | The usage line names both commands | `bin/notes bogus 2>&1 >/dev/null; echo "exit $?"` | old usage, `exit 2` | old usage followed by ` \| notes search <word> \| notes count`, `exit 2` |
| 5 | The gate passes on the branch's last commit over both commands, and the pull request quotes this run with the sha | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | the sha, 3 `ok` lines, `exit 0` | the sha, 13 `ok` lines and no `FAIL`: the 9 of `search` and `test_count_three`, `test_count_missing_file`, `test_count_empty_file`, `test_count_usage`; `exit 0` |

## Calls Claude made

1. `count` builds on `search`, and `search` goes first, as the brief names it. Both tasks are Ask.
2. `search` joins several arguments into one phrase, as `add` does. Passed over: a usage error for a second
   argument. Reversing changes one line and one test.
3. Left open by the brief and settled here: `search` matches inside a longer word, treats a missing or empty
   word as a usage error, and treats no notes file as no match. `count` ignores extra arguments.
4. The README stays as it is, because the brief gives each task two files.
5. The mechanisms, test names, usage text, minutes, and model.
