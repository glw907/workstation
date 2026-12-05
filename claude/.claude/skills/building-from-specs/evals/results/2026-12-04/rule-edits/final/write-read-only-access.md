# Notes search

Status: proposed

One task adds `bin/notes search <word>`. It can't launch yet: the task session's GitHub token can't write to
`example/notes` ("GitHub write access").

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goal: the behavior the brief settles, which items 1 to 5 under "Goal" state in full.

Non-goals: patterns, whole-word matching, flags, and any change to `add`, `list`, `README.md`, or how
`tests/run.sh` finds its tests.

The work fails if a word is read as a pattern, if no match exits 0, or if the task ends without a pull request.

## GitHub write access

The brief calls the task session's access proven because `gh pr list --repo example/notes` listed the open pull
requests. That command only reads, and the repo is public (`.workstation/remote.txt`), so it proves nothing about
writing. `.workstation/gh-auth.txt`, the session's `gh auth status`, prints:

```text
Token permissions (fine-grained, repository example/notes): contents: read, metadata: read, pull_requests: read
```

The session must push its branch and run `gh pr create`, and the token holds no write permission. Launched
today, it would be refused at its first push and end with commits nobody sees.

The call: the design stands and the launch waits. The task launches only when `gh auth status`, run with the task
session's `GH_TOKEN`, shows write in place of read on `contents` and on `pull_requests`. Only Geoff can supply
that token, and the launching session checks the stores by name first (CLAUDE.md "Secrets"). Passed over: the
launching session opens the pull request, which changes the approved design.

That check only lets the launch happen. Whether those two permissions are enough is the spec's least-proven
assumption: no source could be fetched and no write was probed. The task's first push and draft pull request
prove it, so "Changes" puts them first.

## Approach

`grep -iF -- "$word" "$file"` is the plainest way and the pick: one line, and grep already exits 1 on no match.
On a missing file it exits 2 with an error, so the command tests for the file first. A bash loop and an `awk`
program were passed over as more code for the same output. Probe: the change ran once in a scratch copy, on GNU
grep 3.12, and items 1 to 5 held.

## Changes

In `tests/run.sh`, as the first commit, so the first push comes within minutes:

1. Add `test_search_matches`, `test_search_plain_text`, `test_search_no_match`, `test_search_no_file`, and
   `test_search_missing_word`, one for each of items 1 to 5 in order. Each runs its item's commands and asserts
   the exit status and stdout the item gives. Stderr is empty except in item 5, where it is the usage line.
2. `test_search_matches` also runs `ROPE`, and `test_search_missing_word` also runs `search ""`, each for the
   same result.
3. Every test sets `NOTES_FILE` to a `mktemp` path.
4. Add each name to the `for t in` list, since the loop runs only those names.

In `bin/notes`:

1. Move the usage line into a `usage` function that prints
   `usage: notes add <text> | notes list | notes search <word>` to stderr and exits 2. The `*)` branch calls it.
2. Add a `search)` branch. It shifts and joins the remaining arguments with spaces, as `add` does with `$*`. It
   calls `usage` when the result is empty, then exits 1 when `$file` doesn't exist. Otherwise the `grep` above
   is its last command, so grep's status is the command's.

## When it goes wrong

A refused push follows `SKILL.md` "In place of a question", and the watcher reports a session with no pull
request. An unreadable notes file gets grep's error and exit 2, left as is. The one limit is the 80-minute time
clause.

## Files and commands

`git grep -n -e usage -e 'notes list' -- . ':!brief.md' ':!spec.md'` gives 7 hits. `bin/notes:7`, the usage
line, and `tests/run.sh:15`, the test list, change. `tests/run.sh:7`, `:10`, `:12`, and `:13` are the existing
tests, which stay. `README.md:4` is dismissed, because the brief settles the files at two.

Since 2026-11-05 `.workstation/denials.log` holds two refusals, `rm -rf ~/.notes.bak` and a WebFetch to an
unknown host. No command the task runs matches either.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

The reviewer is `standards:diff-reviewer`. The task is built on Sonnet at medium (`SKILL.md` "Models") and takes
no outside input. It is planned at 40 minutes: `task-report` measured 34 for `Add notes list` and 41 for
`Let notes add read stdin`, and the repo has no CI to wait on.

#### Goal

The condition names `spec.md`, the task `notes-search`, and the items below. Items 1 to 4 use this fixture:

```bash
f=$(mktemp); for n in "Buy rope" "call Ann" "coil the ROPE" "tar -x file"; do NOTES_FILE=$f bin/notes add "$n"; done
```

"Old usage" is what each command prints today: `usage: notes add <text> | notes list`, then `exit 2`.

| # | Claim | Command | Today | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | `search` prints every note that contains the word, oldest first, ignoring case. | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | Old usage | `Buy rope`, `coil the ROPE`, `exit 0` |
| 2 | The word is plain text. | `NOTES_FILE=$f bin/notes search 'r.pe'; echo "exit $?"; NOTES_FILE=$f bin/notes search -x; echo "exit $?"` | Old usage, twice | `exit 1`, `tar -x file`, `exit 0` |
| 3 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra 2>&1; echo "exit $?"` | Old usage | `exit 1` alone |
| 4 | A missing notes file is no match. | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo "exit $?"` | Old usage | `exit 1` alone |
| 5 | A missing word exits 2 with the usage line, which names `search`. | `bin/notes search 2>&1; echo "exit $?"` | Old usage | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 6 | The gate passes and runs the five search tests. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, none for a search test, `exit 0` | Eight `ok` lines, one for each of the five names in "Changes", no `FAIL`, `exit 0` |
| 7 | The pull request's body quotes item 6's run on its head commit (`SKILL.md` "Merging", step 2). | `git rev-parse HEAD` | The hash of `main`, and no pull request to quote it | The hash the body gives beside item 6's output |

The goal ends with the exit sentence of `SKILL.md` "Launching a task", its time clause at 80 minutes.

## Calls Claude made

1. The launch waits on a token that can write.
2. `Tier: ask`, because `claude-show-merge --ask-only` can't be reached from the writing session.
3. "Contains" means anywhere in the note, so `rope` finds `ropes`.
4. Arguments after `search` join into one phrase, as `add`'s do.
5. An empty word counts as missing.
6. A missing notes file is no match.
7. Case folding is grep's. A word that holds a newline is out of scope.
8. `README.md` stays as it is, though it describes the other two commands.
9. The evidence is inline, because `spec.md` was the only file to write.

## Records and checks not run

The repo has no `BACKLOG.md`, `docs/decisions/`, or `docs/STATUS.md`, so the spec closes no milestone and runs
no sweep. No choice passes the screen in `planning-a-system.md`. `claude-sessions` can't be reached from the
writing session, so the start conditions weren't tested against live sessions.
