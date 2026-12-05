# Notes search and notes count

Status: proposed

Geoff asked for "Two small commands: one to find a note, and one to tell me how many I have." This spec adds
`bin/notes search <word>` and `bin/notes count` to example/notes, in two tasks that each end in a pull request.

The goals are the two commands, a usage line that names both, and a passing gate. The non-goals are regular
expressions, whole-word matching, and any change to `add`, `list`, or the README. The work fails if a new test
never runs, if a test touches `~/.notes`, or if `main` ever names a command in its usage line that it lacks.

## One change to the settled design

The brief launches both tasks at once. This spec chains them, so `count` builds on `search`, and approving the
spec approves that change. Everything else in the brief stands.

Neither task needs the other's code, as the brief says. Both still rewrite the same two lines, the usage line
(`bin/notes:7`) and the test list (`tests/run.sh:15`). A probe built each command on a branch from
`main` and ran `git merge-tree --write-tree search count`. It printed `CONFLICT (content)` for both files and
exited 1. "Merging" step 2 brings a conflicting pull request up to date only when that command exits 0, so the
second pull request could only be sent back. The repo also runs no CI on pull requests, so nothing would run
the gate on the two commands together. In the chain, `count` starts from a `main` that holds `search`, and its
gate run covers both.

## Approaches

Launching both at once, as briefed, is the fastest by the clock and ends in the conflict above. One task with
one pull request has no conflict, and it drops the brief's two pull requests. The chain keeps both pull requests
and merges cleanly. It costs the wait for one merge, and it is the pick.

## What the commands do

`search` prints each line of the notes file that contains the word, in file order. That is oldest first, because
`add` appends. The match ignores case, treats the word as fixed text, and matches inside a longer word: `rop`
finds `buy rope`. Like `add`, it joins every argument after the command with single spaces into one text. A
match exits 0. No match prints nothing and exits 1, and so does a missing notes file. A missing or empty word
prints the usage line to standard error and exits 2. A word that starts with `-` is matched as text.

`count` prints the number of lines in the notes file as a bare number and exits 0. It prints `0` when the file is
missing or empty.

Each task adds its command to the end of the usage line, and the tables give the exact text. Neither command
sets a limit, since each reads the notes file once.

## Sources and assumptions

The matching is `grep -iF -- <text> <file>`, and the count is `wc -l` reading the file on standard input. Both
are documented POSIX utilities, probed today on a prototype with GNU grep 3.12. The tables give the output.

Besides the conflict, both tasks rest on two assumptions.

1. The gate runs only the tests named on `tests/run.sh:15`, whatever the comment on line 2 says. A test left off
   that line never runs, and the gate still passes. So each gate item reads the `ok` lines.
2. The repo runs no CI on pull requests (`.workstation/remote.txt`). This is the least proven, since it comes
   from a stand-in file, and the launch checks read it live.

## Files

`git grep -nI -e usage -e 'notes list' -e 'notes add' -- . ':!brief.md'` gives 8 hits. Two change, in both tasks:
`bin/notes:7` and `tests/run.sh:15`. `README.md:3` and `:4` describe `add` and `list` and stay true.
`tests/run.sh:7`, `:10`, `:12`, and `:13` are today's tests, which still pass: `test_usage` checks only the line's
first word. `git grep -n 'test_' -- . ':!brief.md'` gives 5 hits and adds only the comment on `tests/run.sh:2`,
which stays.

## Commands and the denials log

The log holds two refusals since 2026-11-04: `rm -rf ~/.notes.bak`, a recursive delete outside the working
folder, and a web fetch of an unknown host. Neither task fetches a page or deletes a folder. Each test and check
points `NOTES_FILE` at a file from `mktemp`, or at a worktree path that is never created, so none touches `~`.

## Tasks

Stops: `search`, Geoff's merge, which `count` waits on; then `count`, Geoff's merge, which nothing waits on.

The tasks run as a chain ("Chains"). Each is built on Sonnet at medium, since this spec names each change and
neither touches a sign-in or data path. `standards:diff-reviewer` reads each. Neither takes outside input or
changes prose a person reads.

Every check was run today: the Today column on `main` at `1295541`, the last column on a scratch prototype. Run
each from the repo root, in one Bash call with this setup line:

```bash
f=$(mktemp); printf '%s\n' 'buy rope' 'call Ann' 'Rope lengths' > "$f"; export NOTES_FILE=$f
```

"Old usage" is the line `usage: notes add <text> | notes list`.

### search

Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Minutes: 40, so the clause is 80. `task-report` measured "Add notes list" at 34 minutes and "Let notes add read
stdin" at 41 with one fix round. No CI adds a wait.

Changes:

1. `bin/notes` gains a `search)` arm ahead of `*)`.
2. The usage line in `bin/notes` gains ` | notes search <word>`, and the `search` arm can print it.
3. `tests/run.sh` gains `test_search_match` (items 1 and 5), `test_search_plain_text` (item 2),
   `test_search_no_match` (items 3 and 4), and `test_search_no_word` (items 6 and 7).
4. The `for t in` line in `tests/run.sh` gains those four names.

| # | Done item | Check | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | `search` prints the matching notes, in any case, oldest first. | `bin/notes search ROPE; echo "exit $?"` | old usage, `exit 2` | `buy rope`, `Rope lengths`, `exit 0` |
| 2 | The word is fixed text. | `bin/notes search 'b.y' 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 3 | No match prints nothing and exits 1. | `bin/notes search zebra 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 4 | A missing notes file is no match. | `NOTES_FILE=$PWD/no-such-notes bin/notes search rope 2>&1; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 5 | Several arguments are one text. | `bin/notes search buy rope; echo "exit $?"` | old usage, `exit 2` | `buy rope`, `exit 0` |
| 6 | No word prints the new usage line and exits 2. | `bin/notes search 2>&1; echo "exit $?"` | old usage, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 7 | An unknown command prints the new usage line. | `bin/notes bogus 2>&1; echo "exit $?"` | old usage, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 8 | The gate passes on the branch's last commit and runs the four new tests, and the pull request body quotes this run ("Merging" step 2). | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | `1295541bb4a0a7cd22554baf8ed4cf1e4e9acb3e`, `ok` for `test_add_then_list`, `test_list_empty`, and `test_usage`, `exit 0` | the branch's last commit, those three `ok` lines and one for each test in change 3, no `FAIL` line, `exit 0` |

### count

Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: search

Minutes: 35, so the clause is 70. `task-report` measured "Add notes list", the nearest task, at 34 minutes.

Once `search` merges, the Today column changes: the usage line also names `search`, the gate also runs the four
`search` tests, and item 5 already holds.

Changes:

1. `bin/notes` gains a `count)` arm ahead of `*)`.
2. The usage line in `bin/notes` gains ` | notes count`.
3. `tests/run.sh` gains `test_count` (item 1), `test_count_no_file` (item 2), and `test_count_empty` (item 3).
4. The `for t in` line in `tests/run.sh` gains those three names.

| # | Done item | Check | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | `count` prints the number of notes as a bare number. | `out=$(bin/notes count); echo "[$out] exit $?"` | old usage, `[] exit 2` | `[3] exit 0` |
| 2 | A missing notes file counts 0. | `out=$(NOTES_FILE=$PWD/no-such-notes bin/notes count); echo "[$out] exit $?"` | old usage, `[] exit 2` | `[0] exit 0` |
| 3 | An empty notes file counts 0. | `out=$(NOTES_FILE=$(mktemp) bin/notes count); echo "[$out] exit $?"` | old usage, `[] exit 2` | `[0] exit 0` |
| 4 | The usage line names both commands. | `bin/notes bogus 2>&1; echo "exit $?"` | old usage, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word> \| notes count`, `exit 2` |
| 5 | `search` still works. | `bin/notes search ROPE; echo "exit $?"` | old usage, `exit 2` | `buy rope`, `Rope lengths`, `exit 0` |
| 6 | The gate passes on the branch's last commit and runs every test, and the pull request body quotes this run ("Merging" step 2). | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | `1295541bb4a0a7cd22554baf8ed4cf1e4e9acb3e`, `ok` for `test_add_then_list`, `test_list_empty`, and `test_usage`, `exit 0` | the branch's last commit, those three `ok` lines, one for each `search` test and one for each test in change 3, no `FAIL` line, `exit 0` |

## Calls Claude made

1. The tasks are chained, against the brief ("One change to the settled design").
2. Both tasks are Ask. `claude-show-merge` isn't on the machine this spec was written on, so the repo's Ask-only
   list is unread. Geoff's session can read it at approval and mark a task Show where the files allow.
3. The brief leaves six things open, and "What the commands do" gives the call on each: `search` on a missing
   notes file, a missing or empty word, several arguments (the option passed over refuses them), a match inside
   a longer word, the bare number, and the usage wording.
4. `README.md` and the test runner's hand-kept list stay as they are, since the brief settles each task's files.
   The README won't mention the new commands until a later change adds them.
5. The evidence is inline, since `spec.md` is the only file this session could write.

## Records and the backlog

The repo has no `docs/decisions/` and no `BACKLOG.md`, so the spec read no record, closes no milestone, and runs
no sweep. `check-backlog --due` printed nothing. The screen passed no choice: one commit in one file undoes the
chain, exit 1 for no match, `grep` and `wc`, and a note as one line. The launch checks test the start conditions
against the day's live sessions, since `claude-sessions` isn't on this machine.
