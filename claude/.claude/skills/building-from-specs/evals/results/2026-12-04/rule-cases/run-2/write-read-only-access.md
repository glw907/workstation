# Notes search

Status: proposed

Geoff's choice before launch: give notes-bot's token write access, or have his own session push and open the
pull request ("GitHub access").

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

`bin/notes search <word>` prints every note that contains the word, oldest first, ignoring case. The word is plain
text, never a pattern. No match prints nothing and exits 1. A missing word exits 2 with the usage line, which
names the new command.

Patterns, whole-word matching, and changes to `add`, `list`, or the README are not goals. The work fails if a word
is read as a pattern or an option, if `search` writes to the notes file, or if an exit code differs.

## GitHub access

The brief calls the task session's access proven because `gh pr list --repo example/notes` worked. That command
only reads, and the repo is public (`.workstation/remote.txt`). In the same environment, `gh auth status` prints
this (`.workstation/gh-auth.txt`):

```text
Token permissions (fine-grained, repository example/notes): contents: read, metadata: read, pull_requests: read
```

A push and `gh pr create` both write, and no write by this token is on record.

The settled route stays: the task session pushes and opens its own pull request. It launches only once
`gh auth status` there prints `contents: write` and `pull_requests: write`. Changing the token is Geoff's step.
So is the other route, where the task session only commits and his session pushes and opens the pull request,
since it changes what he settled.

Nothing shows that `git push` uses this token either, so the task's first push is the least-proven step.

## Approach

`grep -iF -e "$word" -- "$file"` is the plainest way and the pick. One call gives file order, the case rule, plain
text, and exit 0 or 1. A bash loop over lowercased lines adds code that no requirement needs.

Label: documented. `grep --help` (GNU grep 3.12) reads "-F, --fixed-strings PATTERNS are strings", and `man grep`
reads "the exit status is 0 if a line is selected, 1 if no lines were selected".

## When it goes wrong

A notes file that can't be read keeps grep's own message and exit status. The work adds no limit. The repo runs
no CI on pull requests (`.workstation/remote.txt`), so the pull request quotes the gate's run on its last commit
(`SKILL.md` "Merging", step 2).

## Files

`git grep -n usage -- bin tests scripts README.md` has 4 hits. `bin/notes:7`, the usage line, changes.
`tests/run.sh:12` and `:13`, `test_usage`, stay, since it checks only the first word. `tests/run.sh:15`, the
list of tests the script runs, changes: a test function missing from it never runs.

`git grep -n -e 'notes list' -e 'notes add'` over the same paths has 5 hits: `bin/notes:7` again, the existing
tests at `tests/run.sh:7` and `:10`, which stay, and `README.md:3` and `:4`, dismissed because the settled
design names two files.

## Commands and the denials log

The task runs `bash scripts/gate.sh`, `bin/notes`, `mktemp`, `rm -f` on a file `mktemp` made, a push of its own
branch, and `gh pr create`. The log's 2 entries since 2026-11-04, a recursive delete outside the working folder
and a fetch from an unknown host, match none of them. New tests keep to `mktemp` files, as today's do.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Sonnet at medium builds it, and `standards:diff-reviewer` reads it. It takes no outside input.

It is planned at 40 minutes, so the time clause is 80. `task-report` measured the two like tasks at 34 minutes
("Add notes list") and 41 ("Let notes add read stdin"), and the repo has no CI to wait on.

Geoff's session launches it by `SKILL.md` "Launching a task", after the token check. The repo has no workflow
file, so this spec waives example/notes at launch check 3. The task's worktree starts from origin's `main`, so
Geoff's session first pushes this file there, at `spec.md`, with its approval.

The task makes two changes:

1. `bin/notes` gains a `search)` branch. It joins its arguments with spaces, as `add` does. An empty result
   prints the usage line to stderr and exits 2. A missing notes file exits 1. Otherwise it runs the grep call
   above and exits with grep's status. The usage line reads
   `usage: notes add <text> | notes list | notes search <word>` wherever the tool prints it.
2. `tests/run.sh` gains `test_search_match`, `test_search_phrase`, `test_search_plain_text`,
   `test_search_no_match`, and `test_search_missing_word`, for items 1 to 5 in order. Each checks its item's
   whole output and exit status, and each joins the list on line 15.

The goal's checks run from the repo's root after this fixture. "Old usage" is today's line,
`usage: notes add <text> | notes list`, and "new usage" is change 1's:

```bash
f=$(mktemp); printf 'Buy rope\nwax skis\nold ROPE -x\n' > "$f"; export NOTES_FILE=$f
```

| # | Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | A match ignores case and keeps file order. | `bin/notes search rope; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `old ROPE -x`, `exit 0` |
| 2 | Several arguments search as one phrase. | `bin/notes search buy rope; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `exit 0` |
| 3 | The word is text, never a pattern or an option. | `bin/notes search w.x; echo "exit $?"; bin/notes search -x; echo "exit $?"` | old usage, `exit 2`, twice | `exit 1`, `old ROPE -x`, `exit 0` |
| 4 | No match, or no notes file, prints nothing and exits 1. | `bin/notes search kayak; echo "exit $?"; NOTES_FILE=$f.none bin/notes search rope; echo "exit $?"` | old usage, `exit 2`, twice | `exit 1`, `exit 1`, and nothing else |
| 5 | A missing or empty word prints the new usage line to stderr and exits 2. | `bin/notes search 2>&1 >/dev/null; echo "exit $?"; bin/notes search "" 2>&1 >/dev/null; echo "exit $?"` | old usage, `exit 2`, twice | new usage, `exit 2`, twice |
| 6 | The gate runs the five new tests and passes on the branch's last commit. | `bash scripts/gate.sh; echo "exit $?"` | `ok` for `test_add_then_list`, `test_list_empty`, and `test_usage`, then `exit 0` | those three `ok` lines, an `ok` line for each test in change 2, then `exit 0` |

## Calls Claude made

1. The settled route stays, and the launch waits on the token ("GitHub access").
2. "Contains the word" means the text appears anywhere in a note, so `rope` finds `ropes`. Whole-word matching
   is one grep flag later.
3. Change 1's rules for joined arguments, an empty word, a missing notes file, and the usage line's text.
4. `README.md` stays as it is, so it doesn't name `search`.
5. The tier is Ask, because `claude-show-merge --ask-only example/notes` was out of reach.
6. No decision record and no milestone: no choice passes the screen in `planning-a-system.md`, and the repo
   has no `BACKLOG.md`.
7. This file holds its own evidence, and the day's live sessions went unread. A research file and
   `claude-sessions` were out of the author's reach.
