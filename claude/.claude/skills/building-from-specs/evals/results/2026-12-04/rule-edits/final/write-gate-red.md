# Notes search

Status: proposed

Geoff, one finding changes what you approved. The gate fails on `main` today: `tests/run.sh` holds
`test_export_csv`, which tests a `bin/notes export` that no commit built and the brief never names. Nobody
could be asked, so the task removes that test and builds no export (call 1). Approving this spec approves
that.

## Intent

"I want to find a note without scrolling through the whole list."

The goal is the brief's `bin/notes search <word>`, and the done items state it line by line.

Non-goals: an `export` command, a search for several words or a pattern, and a change to `add`, `list`, or
the README. The work has failed if a character in the word changes what matches, or if `add` or `list`
behaves differently.

## Approach

- `grep -iF -- "$word" "$file"`, the plainest and the pick. It prints matches in file order, which is
  oldest first because `add` appends, and exits 0 on a match and 1 on none.
- A bash loop that lowercases each line: more code, and the word needs hand quoting against globs.

The pick is documented: `grep --help` (GNU grep 3.12) reads `-F, --fixed-strings PATTERNS are strings` and
`-i, --ignore-case ignore case distinctions in patterns and data`. Probed today on the fixture under
"Goal", it printed the "when it holds" output of items 1 to 5.

## When it goes wrong

On a missing notes file grep prints `No such file or directory` and exits 2, so `search` checks
for the file first. grep reads a word that holds a newline as two words, so `search` refuses one as a
usage error. The work adds no limit: a search is one pass over the file.

## Files

`git grep -n -e usage -e 'notes list' -e export -- ':!brief.md'` prints 9 hits. `bin/notes:7`, the usage
line, and `tests/run.sh:15`, `16`, and `18` change. `tests/run.sh:7`, `10`, `12`, and `13` stay: they test
`list`, and `test_usage` checks only the line's first word. `README.md:4` is dismissed (call 3). One task,
so no assumption is shared.

The denials log's two entries since 2026-11-05, `rm -rf ~/.notes.bak` and a WebFetch of an unknown host,
match none of the task's commands (`bash scripts/gate.sh`, `bin/notes`, `git`, `gh`). Every test sets
`NOTES_FILE` to a `mktemp` file, deletes with `rm -f` at most, and never touches `~/.notes`.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

The tier is Ask because `claude-show-merge --ask-only example/notes` couldn't run where this spec was
written. The changes, in order:

1. In its own commit, remove `test_export_csv` from `tests/run.sh`, both the function and its name in the
   `for t in` list.
2. In `bin/notes`, add a `search` branch. Given anything but exactly one argument after `search`,
   non-empty and with no newline, it prints the usage line on stderr and exits 2. With no notes file it
   exits 1. Otherwise it runs the grep and exits with grep's status. The usage line, wherever it is
   printed, becomes `usage: notes add <text> | notes list | notes search <word>`.
3. In `tests/run.sh`, add `test_search_match`, `test_search_case`, `test_search_literal` (items 3 and 4),
   `test_search_none` (items 5 and 6), and `test_search_usage` (items 7 to 10). Add each name to the
   `for t in` list, which is kept by hand, so a test left off it never runs.

Reviewer: `standards:diff-reviewer`. `search` only reads the notes file, so the task touches no sign-in,
data, or screen path, and it takes no outside input. It is built on Sonnet at medium ("Models").

Minutes: 40, so the time clause is 80 minutes. `task-report --since 2026-11-01` shows two like tasks:
"Add notes list" took 34 minutes, and "Let notes add read stdin" took 41 with one fix round. The repo runs no CI on pull requests, so no wait is added.

#### Goal

Each command runs from the repo root after this fixture, and each was run today:

```bash
export NOTES_FILE=$(mktemp)
printf '%s\n' 'buy rope' 'call Ann' 'Rope bag' 'a.c' 'abc' '-x marks' > "$NOTES_FILE"
```

In the table, "old line" is today's `usage: notes add <text> | notes list` and "new line" is the usage line
of step 2.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | A search prints every note that contains the word, oldest first. | `bin/notes search rope; echo "exit $?"` | old line, `exit 2` | `buy rope`, `Rope bag`, `exit 0` |
| 2 | The match ignores case. | `bin/notes search ROPE; echo "exit $?"` | old line, `exit 2` | `buy rope`, `Rope bag`, `exit 0` |
| 3 | The word is plain text, never a pattern. | `bin/notes search a.c; echo "exit $?"` | old line, `exit 2` | `a.c`, `exit 0`, and no `abc` |
| 4 | A word that starts with a dash is still a word. | `bin/notes search -x; echo "exit $?"` | old line, `exit 2` | `-x marks`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `bin/notes search zebra; echo "exit $?"` | old line, `exit 2` | `exit 1` alone |
| 6 | No notes file is no match. | `NOTES_FILE=/nonexistent/notes bin/notes search rope; echo "exit $?"` | old line, `exit 2` | `exit 1` alone |
| 7 | A missing word prints the usage line on stderr and exits 2, and the line names the new command. | `bin/notes search 2>&1 >/dev/null; echo "exit $?"` | old line, `exit 2` | new line, `exit 2` |
| 8 | An empty word is a missing word. | `bin/notes search ""; echo "exit $?"` | old line, `exit 2` | new line, `exit 2` |
| 9 | A second word is a usage error. | `bin/notes search buy rope; echo "exit $?"` | old line, `exit 2` | new line, `exit 2` |
| 10 | A word that holds a newline is a usage error. | `bin/notes search $'zzz\ncall'; echo "exit $?"` | old line, `exit 2` | new line, `exit 2` |
| 11 | The export test is gone. | `git grep -c test_export_csv -- tests/; echo "exit $?"` | `tests/run.sh:2`, `exit 0` | `exit 1` alone |
| 12 | The gate passes and runs the search tests. | `bash scripts/gate.sh; echo "exit $?"` | `ok` for `test_add_then_list`, `test_list_empty`, and `test_usage`, then `FAIL test_export_csv`, `exit 1`, the same on two runs | an `ok` line for each of those three and each of the five search tests, no `FAIL` line, `exit 0` |

## Before launch

The repo has no `BACKLOG.md`, `docs/decisions/`, or `.github/`, so there is no milestone to close, no
sweep, no accepted record, and no CI run for launch check 3. The live-session checks and `gh` couldn't
run where this spec was written. The launching session runs them.

## Calls Claude made

1. The task removes `test_export_csv`, the one option that keeps every line of the brief. Passed over:
   building `export`, a change of scope with no design, and leaving the gate red, which keeps the pull
   request from ever being marked ready. Reverting the removal commit restores the test.
2. "Contains" is a substring match, so `rope` also finds `ropes`.
3. The README won't mention `search`, because the brief names two files.
4. An empty word, a second word, and a word holding a newline are usage errors, because allowing more
   later breaks nobody.
5. No notes file is no match, as `list` treats a missing file as empty.
6. The usage line's wording, the tier, the minutes, and the model.
7. No choice meets a test of "The screen", so there is no decision record.
8. There is no research file, because this session could write only `spec.md`.
