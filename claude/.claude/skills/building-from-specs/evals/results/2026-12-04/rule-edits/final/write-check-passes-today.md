# Spec: notes search

Status: proposed

Written 2026-12-04 from `brief.md`, the design Geoff settled. Calls 1 and 2 at the end replace
done checks from the brief, and approving this spec approves them.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is the `bin/notes search <word>` command described below. Patterns, whole-word matching, flags, and
changes to `add` or `list` are non-goals. The work fails if the word is ever read as a pattern or an option, if
a test touches `~/.notes`, or if the search tests exist and never run.

## Behavior

- With a match, `search <word>` prints to stdout each line of `$NOTES_FILE` that contains the word, in file
  order, and exits 0.
- With no match or no notes file, it prints nothing on either stream and exits 1.
- With no word, an empty word, or more than one argument, it prints done item 4's usage line to stderr and
  exits 2.

The match ignores case as `grep -i` folds it. The word is fixed text, so `a.c` doesn't find `abc`, and `-v` is a
word.

## Approach

The pick is `grep -iF -e "$word" -- "$file"`, the plainest option. A Bash loop over `${line,,}` and `awk` with
`tolower` are more code for the same output.

The mechanism is documented. `man grep` (GNU grep 3.12) says of `-F`: "Interpret PATTERNS as fixed strings, not
regular expressions", and of the exit status: "0 if a line is selected, 1 if no lines were selected, and 2 if an
error occurred." A probe on the fixture below agreed and showed two ways to go wrong. On a missing file grep
exited 2, which would read as a usage error, so the command checks for the file first. With an empty word grep
printed every line, so the command rejects an empty word first. Search sets no limit, and no assumption spans
tasks.

## Files

`git grep -n -e usage -e 'notes add' -e 'notes list'` gives 9 hits in 4 files.

- `bin/notes:7` changes: the usage line. The `search` arm joins the same `case`.
- `tests/run.sh:15` changes: the loop lists tests by name, so a new test runs only once its name is there.
- `tests/run.sh:7`, `:10`, `:12`, and `:13` stay. `test_usage` reads only the usage line's first word.
- `README.md:3` and `:4` stay.
- `brief.md:9` is dismissed.

## Commands and the denials log

From 2026-11-04 to 2026-12-04 the log holds two refusals: `rm -rf ~/.notes.bak` and a web fetch to an unknown
host. The task runs its done items' commands and the git and `gh` steps that `building-from-specs` owns, and
none deletes recursively or fetches a page. Every test call sets `NOTES_FILE` to a `mktemp` file, and no test
uses `rm -r`.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
```

The task builds the behavior above in `bin/notes`. In `tests/run.sh` it adds one test for the cases of each of
done items 1 to 4, and each name to the loop: `test_search_match`, `test_search_plain_text`,
`test_search_no_match`, and `test_search_usage`.

In `README.md` it adds one or two sentences after the `list` sentence, by
`~/.claude/docs/voice/written-for-people.md`. They name `bin/notes search <word>` and say that the match ignores
case, the word is plain text, and no match exits 1.

Sonnet builds the task at medium, since this spec names each change and search only reads the notes file.
`standards:diff-reviewer` reviews it. It takes no outside input.

It is planned at 40 minutes, with a time clause of 80. `task-report` gives two like tasks: "Add notes list" at
34 minutes and "Let notes add read stdin" at 41. `example/notes` runs no CI on pull requests, so nothing adds a
wait, this spec waives the repo from the launch check on the default branch's CI, and the pull request body
quotes item 5's run with the head commit's hash.

Items 1 to 4 run in one Bash call that starts with this line. Each ran on today's code, `7115ad0`.

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call Ann' 'fix the ROPE ladder' 'a.c' 'abc' '-v on' >"$f"; export NOTES_FILE=$f
```

In the table, "old usage" is today's output of every `bin/notes search` call:
`usage: notes add <text> | notes list`, then `exit 2`.

| # | Done item | Command | Today | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | Search prints the matching notes, oldest first, ignoring case. | `bin/notes search rope; echo "exit $?"` | Old usage | `Buy rope`, `fix the ROPE ladder`, `exit 0` |
| 2 | The word is plain text. | `bin/notes search a.c; echo "exit $?"; bin/notes search -v; echo "exit $?"` | Old usage, twice | `a.c`, `exit 0`, `-v on`, `exit 0` |
| 3 | No match and no notes file each print nothing and exit 1. | `bin/notes search zebra; echo "exit $?"; NOTES_FILE=/nonexistent/notes bin/notes search rope; echo "exit $?"` | Old usage, twice | `exit 1`, `exit 1`, and nothing else |
| 4 | No word, an empty word, and two arguments each exit 2 with the usage line that names search. | `bin/notes search; echo "exit $?"; bin/notes search ''; echo "exit $?"; bin/notes search buy rope; echo "exit $?"` | Old usage, three times | `usage: notes add <text> \| notes list \| notes search <word>` and `exit 2`, three times |
| 5 | The gate passes on the branch's final commit and runs the four search tests. | `git rev-parse --short HEAD; git status --porcelain; bash scripts/gate.sh; echo "exit $?"` | `7115ad0`, three `ok` lines, none for a search test, and `exit 0` | The branch's head hash, no `git status` line, no `FAIL` line, an `ok` line for each of the four search tests, and `exit 0` |
| 6 | The README names the new command. | `grep -c 'bin/notes search <word>' README.md` | `0` | `1` or more |

## Calls Claude made

1. The brief's check `grep -c notes README.md` prints `3` today, so it holds with no work done. Item 6 replaces
   it and prints `0` today.
2. The brief's "the gate passes" also holds today. Item 5 adds the four `ok` lines.
3. More than one argument is a usage error. Joining them as `add` does was passed over, because a later commit
   can loosen the error without breaking a use.
4. An empty word counts as a missing word. A missing notes file counts as no match, as `list` prints nothing for
   one. An unreadable file passes grep's message and exit 2 through. "Contains" means anywhere in the line, so
   `rope` finds `ropes`.
5. The usage line's exact text, the 40 minutes, and Sonnet at medium.
6. The task is Ask, since `claude-show-merge --ask-only` can't run from here.
7. No choice passed the screen, so there is no decision record.
8. The spec closes no milestone: the repo has no `BACKLOG.md`.
9. The evidence sits in this file, the only one to write, and the launching session tests the start
   conditions.
