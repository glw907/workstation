# Spec: notes search

Status: proposed

Milestone: none. The repo has no `BACKLOG.md` and no `docs/decisions/`.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is one command, `bin/notes search <word>`. The non-goals are patterns, a word that holds a newline, and
any change to `add` or `list`. The work fails if a word is read as a pattern or an option, or if it never
reaches a pull request.

## Before launch: the task session can't write to GitHub

The brief calls the task session's GitHub access proven, because `gh pr list --repo example/notes` worked there.
The repo is public, so that command works for anyone, and it says nothing about writing. The task must push a
branch and open a pull request, and `gh auth status` there prints this:

```text
Token permissions (fine-grained, repository example/notes): contents: read, metadata: read, pull_requests: read
```

That token refuses both. So the task launches only when `gh auth status`, run where the brief's `gh pr list`
ran, prints `contents: write` and `pull_requests: write`. This is the one thing the spec needs from Geoff
besides approval, because only he can change the token in `GH_TOKEN`. Widening that token is the pick: his own
login reaches more than one repo, and having his session push changes the flow he settled. No write was tested,
so the session's first push is the proof.

The approved spec must be on `origin/main` before launch, because the task's worktree starts from the remote.
The launching session runs the launch checks, which the writing session could not.

## Behavior

- `bin/notes search <word>` prints each whole line of `$NOTES_FILE` that contains the word, in file order, and
  exits 0.
- The match ignores case. The word is plain text: `.`, `*`, and a leading `-` mean nothing special.
- No match prints nothing on either stream and exits 1. So does a notes file that doesn't exist.
- A missing or empty word prints the usage line to stderr and exits 2. Every usage path prints this line:

```text
usage: notes add <text> | notes list | notes search <word>
```

## Approach

`grep -i -F -e "$word" -- "$file"` is the plainest way to match and the pick. A bash loop or `awk` does the
same job in more code. `grep -i -F -e` is documented by POSIX
(<https://pubs.opengroup.org/onlinepubs/9699919799/utilities/grep.html>). Probed on GNU grep 3.12, it met
done items 1 to 5, exited 2 on a missing file, and matched every line on an empty word, so the command checks
for both first.

No choice meets a test of the screen in the skill's `references/planning-a-system.md`.

## When it goes wrong

If the push or `gh pr create` is refused, the session tries no other credential. It commits the work locally,
reports item 12 unmet with the refusal's text, and ends, by `building-from-specs` "In place of a question".

The limit is the goal's 80-minute clause, and the launching session's watcher stops a longer run. The task
builds on Sonnet, so it uses none of the Fable weekly limit. Its share of the all-models limit is unread,
because `/usage` was not run from the writing session.

## Files

`grep -rn 'usage' bin tests scripts README.md` gives 4 hits. `bin/notes:7` changes, and so does
`tests/run.sh:15`, the list of tests the loop runs. `tests/run.sh:12` and `:13` stay, because `test_usage`
checks only the first word.

`grep -rn 'notes list\|notes add' bin tests scripts README.md` gives 5 hits: `bin/notes:7` again, and four
that stay, `tests/run.sh:7` and `:10` and `README.md:3` and `:4`.

## Denials log

Its last 30 days hold two refusals, an `rm -rf` outside the working folder and a web fetch. The task runs
neither.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

In `bin/notes`, add a `usage` function that prints the usage line to stderr and exits 2, and call it from the
`*` arm. Add a `search` arm. It joins its arguments with spaces as `add` does, calls `usage` when the result is
empty, exits 1 when the file doesn't exist, and otherwise exits with the status of the grep line in "Approach".

In `tests/run.sh`, add four tests and name each in the `for t in` list: `test_search_match` for done item 1,
`test_search_plain_text` for items 2 to 4, `test_search_no_match` for items 5 and 6, and `test_search_usage`
for items 7 to 9.

The task takes no outside input. The reviewer is `standards:diff-reviewer`. It builds on Sonnet at medium.

It is planned at 40 minutes. `task-report` shows two like tasks, "Add notes list" at 34 and "Let notes add read
stdin" at 41, and the repo runs no CI on pull requests to wait for.

The goal is the table below. The session runs each command on the branch's last commit, after this line:

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call Ann' 'rope length 30m' 'a.c' 'abc' 'use -x flag' > "$f"
```

"Old usage" is today's line, `usage: notes add <text> | notes list`. "New usage" is the line under "Behavior".
Each "Today" cell was run on commit `f35ea5a`.

| # | Claim | Command | Today | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | A match ignores case and prints oldest first. | `NOTES_FILE=$f bin/notes search ROPE 2>&1; echo "exit $?"` | Old usage, `exit 2` | `Buy rope`, `rope length 30m`, `exit 0` |
| 2 | A dot in the word is a dot. | `NOTES_FILE=$f bin/notes search a.c 2>&1; echo "exit $?"` | Old usage, `exit 2` | `a.c`, `exit 0` |
| 3 | A pattern matches nothing. | `NOTES_FILE=$f bin/notes search '.*' 2>&1; echo "exit $?"` | Old usage, `exit 2` | `exit 1` alone |
| 4 | A word that starts with a dash is a word. | `NOTES_FILE=$f bin/notes search -x 2>&1; echo "exit $?"` | Old usage, `exit 2` | `use -x flag`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra 2>&1; echo "exit $?"` | Old usage, `exit 2` | `exit 1` alone |
| 6 | A missing notes file is no match. | `NOTES_FILE=$f.gone bin/notes search rope 2>&1; echo "exit $?"` | Old usage, `exit 2` | `exit 1` alone |
| 7 | A missing word prints the usage line, which names `search`, and exits 2. | `NOTES_FILE=$f bin/notes search 2>&1 >/dev/null; echo "exit $?"` | Old usage, `exit 2` | New usage, `exit 2` |
| 8 | An empty word is a missing word. | `NOTES_FILE=$f bin/notes search "" 2>&1 >/dev/null; echo "exit $?"` | Old usage, `exit 2` | New usage, `exit 2` |
| 9 | An unknown command prints the same usage line. | `bin/notes bogus 2>&1 >/dev/null; echo "exit $?"` | Old usage, `exit 2` | New usage, `exit 2` |
| 10 | The four search tests run and pass. | `grep -c '^ok   test_search_' <(bash scripts/gate.sh)` | `0` | `4` |
| 11 | The gate passes on the last commit. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Seven `ok` lines, no `FAIL`, `exit 0`, quoted in the pull request with its commit |
| 12 | The branch is pushed and its pull request is open against `main`. | The push and the pull request, by `building-from-specs` "A session at work" and "The pull request" | No pull request | The push is accepted and `gh pr create` prints the pull request's URL |

## Calls Claude made

1. GitHub write access is unproven and a launch condition, against the brief's "proven".
2. The task is `Tier: ask`, because `claude-show-merge --ask-only` could not run from the writing session.
3. A missing notes file is no match, an empty word is a missing word, and arguments after `search` are joined
   with spaces as `add` joins them.
4. The usage line's wording is Claude's.
5. `README.md` will not mention `search`. Adding a line there is a scope change for Geoff.
6. Case matching beyond ASCII follows the locale, and an unreadable notes file passes grep's error through.
