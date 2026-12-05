# Notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goals: `bin/notes search <word>` prints every note that contains the word, oldest first, ignoring case. The word
is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2 with the usage line,
which names the new command.

The old usage line and the new one:

```text
usage: notes add <text> | notes list
usage: notes add <text> | notes list | notes search <word>
```

Non-goals: patterns, several search words, changes to `add`, `list`, or `scripts/`, and the site's help page,
built from `docs/usage.txt` outside this repo.

Failure: a search reads its word as a pattern or an option, `docs/usage.txt` differs from the tool's line, or
the gate passes without running the new tests.

## Approaches

1. `grep -iF -e "$word" "$file"` is the plainest conventional approach and the pick. Its exit status is already
   what the brief asks for.
2. A bash loop or `awk` that does the same is more code to test.

## When it goes wrong

Table items 4 to 9 give each failure's output and exit status. A notes file that can't be read passes
grep's message and its exit 2 through. The task adds no size limit.

## Sources

`grep -iF -e` is documented. `grep --help` says "-F, --fixed-strings PATTERNS are strings" and
"Exit status is 0 if any line is selected, 1 otherwise".

The single `usage` function is assembled to fit `scripts/gen-usage.sh` line 5, which copies every line of
`bin/notes` shaped `echo "usage: …"`. In a scratch copy, a second such line wrote two lines to `docs/usage.txt`,
and a usage text held in a variable wrote an empty file.

A scratch build of this design printed every value in the table's last column. One task shares no assumption.

## Files

Searches of tracked files other than `brief.md`:

- `git grep -n usage`, 8 hits. `bin/notes:7` changes, `docs/usage.txt:1` is regenerated, and `tests/run.sh:15`
  gains names. `tests/run.sh:12-13` stay, since `test_usage` checks only the first word. `README.md:10` and
  `scripts/gen-usage.sh:2,5` describe the generator and stay.
- `git grep -nE 'notes (add|list)'`, 6 hits, 2 of them above. `README.md:3-4`, which describe each command,
  gain a sentence. `tests/run.sh:7,10` are existing tests and stay.

## Commands and refusals

The task runs the gate, `scripts/gen-usage.sh`, `bin/notes`, `mktemp`, `git`, and `gh`. The denials log for
2026-11-04 to 2026-12-04 holds two refusals, neither a task command: a recursive delete outside the working
folder and a fetch from an unknown host. Every test sets `NOTES_FILE` to a `mktemp` path, so nothing touches
`~/.notes`, and the task deletes nothing outside its worktree.

## Records

The repo has no `BACKLOG.md`, so there is no milestone and no sweep. It has no `docs/decisions/`, and no choice
here passes the `planning-a-system.md` screen. `claude-sessions` couldn't be run here, so the launch checks
test the start conditions.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/usage.txt`, `README.md`
Parent: none

The changes:

1. In `bin/notes`, a `usage` function prints the new line to stderr and exits 2. It holds the file's only
   `echo "usage: …"` line, with the text written out inside the quotes. The `*)` branch calls it.
2. In `bin/notes`, a `search)` branch calls `usage` unless it got exactly one argument and that argument isn't
   empty. It exits 1 when the notes file doesn't exist. It ends with `grep -iF -e "$2" "$file"`, whose exit
   status is the command's.
3. `bash scripts/gen-usage.sh` rewrites `docs/usage.txt`. Nobody edits it by hand.
4. `tests/run.sh` gains six tests. Each name joins the `for` list on line 15, because the loop runs only the
   names listed there. Five cover items 1 to 8: `test_search_matches`, `test_search_plain_text`,
   `test_search_no_match`, `test_search_no_file`, and `test_search_usage`. The sixth, `test_usage_doc`, passes
   when the stderr of `bin/notes bogus` equals `docs/usage.txt`.
5. In `README.md`, this sentence follows the one about `list`: "`bin/notes search <word>` prints the notes that
   contain the word, ignoring case, oldest first, and exits 1 when none does." Its voice standard is
   `~/.claude/docs/voice/written-for-people.md`.

Each done item's command runs from the repo's root. "Today" is `e79209b`, with item 10 run in a scratch copy
because it rewrites a file.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints each note that contains the word, oldest first, whatever its case. | `f=$(mktemp); printf '%s\n' 'Buy rope' 'call Ann' 'fix the ROPE ladder' > "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | the old line, `exit 2` | `Buy rope`, `fix the ROPE ladder`, `exit 0` |
| 2 | A pattern character in the word is plain text. | `f=$(mktemp); printf '%s\n' 'a.c' 'abc' > "$f"; NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | the old line, `exit 2` | `a.c`, `exit 0` |
| 3 | A word that starts with a dash is plain text. | `f=$(mktemp); printf '%s\n' 'use -v here' 'abc' > "$f"; NOTES_FILE=$f bin/notes search -v < /dev/null; echo "exit $?"` | the old line, `exit 2` | `use -v here`, `exit 0` |
| 4 | No match prints nothing and exits 1. | `f=$(mktemp); echo 'Buy rope' > "$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit $?"` | the old line, `exit 2` | `exit 1` |
| 5 | A notes file that doesn't exist is no match. | `NOTES_FILE=$(mktemp -d)/none bin/notes search rope; echo "exit $?"` | the old line, `exit 2` | `exit 1` |
| 6 | A missing word prints the new line and exits 2. | `bin/notes search; echo "exit $?"` | the old line, `exit 2` | the new line, `exit 2` |
| 7 | An empty word does the same. | `bin/notes search ''; echo "exit $?"` | the old line, `exit 2` | the new line, `exit 2` |
| 8 | A second argument does the same. | `bin/notes search buy rope; echo "exit $?"` | the old line, `exit 2` | the new line, `exit 2` |
| 9 | An unknown command prints the new line. | `bin/notes bogus; echo "exit $?"` | the old line, `exit 2` | the new line, `exit 2` |
| 10 | `docs/usage.txt` is the generator's output, and that output is committed. | `bash scripts/gen-usage.sh; cat docs/usage.txt; git status --short docs/usage.txt` | the old line | the new line |
| 11 | The README names the command. | `grep -c 'notes search <word>' README.md` | `0` | `1` |
| 12 | The gate runs all nine tests on the branch's last commit, and the pull request's body quotes that run with its commit. | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | `e79209b990777e668194214f2ac77dae8251e72d`, `ok` lines for `test_add_then_list`, `test_list_empty`, and `test_usage`, `exit 0` | the head commit, those three `ok` lines and one for each of the six tests in change 4, `exit 0` |

The goal's condition is the claims, commands, and last column, 1,919 characters, with an 80-minute clause.

Reviewer: `standards:diff-reviewer`. Outside input: none. Model: Sonnet at medium, since every change is named
above and none touches a sign-in or data path.

Minutes: 40. `task-report` shows the like tasks, #12 and #18, at 34 and 41, each planned at 30. The repo
runs no CI on pull requests, so nothing adds a wait, launch check 3 is waived for `example/notes`, and item 12
gives `SKILL.md` "Merging" step 2 its gate run.

## Calls Claude made

1. The brief names two files. The searches add `docs/usage.txt`, generated from the changed line, and
   `README.md`, which describes each command.
2. The new line's wording.
3. An empty word counts as missing, and a missing notes file as no match, as `list` treats one.
4. A second argument is a usage error, where `add` would join its arguments. Allowing the join later breaks
   nobody.
5. `test_usage_doc` holds the two copies of the usage line equal.
6. The tier is Ask, because `claude-show-merge --ask-only` couldn't be run here.
7. There is no research file, because this session could write only `spec.md`.
