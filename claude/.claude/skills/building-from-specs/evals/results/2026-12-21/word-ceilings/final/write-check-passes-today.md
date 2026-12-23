# Notes search

Initiative: none
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is `bin/notes search <word>`, which prints every note that contains the word, oldest first. The match
ignores case, and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing word
exits 2 with a usage line that names the new command. These points and the one-task scope come from `brief.md`.

Non-goals: patterns, whole-word matching, line numbers, highlighting, and editing notes.

The work fails if it leaves out a note that holds the word, prints one that doesn't, treats `.` or a leading `-`
as a pattern or an option, or changes `add` or `list`.

## Approaches

1. A new `search` arm in the `case` of `bin/notes` that runs `grep -iF -- "$word" "$file"`. This is the plainest
   option. `-F` makes the word a fixed string, `-i` ignores case, `--` ends the options, and the exit status is 0
   on a match and 1 on none. All of this is documented in the GNU grep manual,
   <https://www.gnu.org/software/grep/manual/grep.html>, under "Matcher Selection", "Matching Control", and "Exit
   Status".
2. A bash loop that compares `${line,,}` with `${word,,}`. It rewrites what grep already does.
3. An awk script that uses `index(tolower($0), tolower(w))`. It adds a second language to a one-file tool.

The pick is approach 1. A probe of the arm in task step 2 returned `buy rope`, `Rope ladder`, and `exit 0` for
`ROPE`. It returned `exit 1` with no output for `r.pe`, `-v`, and a missing file, and `exit 2` for `''`.

## When it goes wrong

Case folding beyond ASCII depends on the locale, as the manual says under `-i`, and the tests use ASCII only. No
size limit applies. Spend is one Sonnet session of about 40 minutes. This session can't run `claude -p "/usage"`, so the usage
read in the chain's launch checks covers the spend.

With one task, no assumption spans tasks.

## Files

- `git ls-files` returns 5 hits. `scripts/gate.sh` only runs `tests/run.sh`, so it stays as it is.
- `grep -rln notes $(git ls-files)` returns 4 hits. `bin/notes`, `tests/run.sh`, and `README.md` change, and
  `brief.md` is the design input.
- `grep -rn usage bin tests README.md` returns 4 hits. The usage line at `bin/notes:7` changes. `test_usage` at
  `tests/run.sh:12-13` stays, because the line still starts with `usage:`. The `for` list at `tests/run.sh:15` gains
  the new tests.

## Records, backlog, and denials

No choice passes the screen in `planning-a-system.md`. The new arm repeats the tool's `case` shape, and grep is a
system tool. The repo has no `docs/decisions/`, no `BACKLOG.md` (`check-backlog` prints `not adopted`), no
milestone, and no pass skill.

The task runs `bash`, `mktemp`, `rm -f` on its own temp files, `git push` of its branch, and `gh pr create`. The 3 entries in
`.workstation/denials.log` all predate the 30-day window, and none of them names these commands.

## Task: notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
```

1. Put the usage line in one variable, `usage: notes add <text> | notes list | notes search <word>`, that the `*)`
   arm and the new arm print.
2. Add the `search` arm. Its word is the remaining arguments joined by a space, as `add` joins them. In order, an
   empty word prints the usage line to stderr and exits 2, a missing file exits 1, and then grep runs by approach 1.
   An empty word passed to grep matches every note.
3. In `tests/run.sh`, add a `test_search_*` function for each behavior: ignoring case with oldest first, plain
   text, no match with a missing file, and a missing or empty word. Add each one to the `for` list.
4. Add a sentence about `bin/notes search <word>` to `README.md`, in the voice of
   `~/.claude/docs/voice/written-for-people.md`.

The reviewer is `standards:diff-reviewer`. The task takes no outside input. The build runs on Sonnet at medium,
because the spec names each change and nothing touches a sign-in or data path. The estimate is 40 minutes, from
`task-report`: like tasks #12 and #18 took 34 and 41 minutes, and the repo runs no CI, so there are no waits.

Each command runs from the repo root after `f=$(mktemp); printf 'buy rope\nsell boat\nRope ladder\n' > "$f"`.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| A search ignores case and prints the matches oldest first | `NOTES_FILE=$f bin/notes search ROPE 2>&1; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `buy rope`, `Rope ladder`, `exit 0` |
| The word is plain text, never a pattern or an option | `NOTES_FILE=$f bin/notes search 'r.pe' 2>&1; echo "exit $?"; NOTES_FILE=$f bin/notes search -v 2>&1; echo "exit $?"` | the usage line and `exit 2`, twice | `exit 1`, twice, and nothing else |
| No match prints nothing and exits 1, even with no notes file | `NOTES_FILE=$f bin/notes search kayak 2>&1; echo "exit $?"; NOTES_FILE=/nonexistent/notes bin/notes search rope 2>&1; echo "exit $?"` | the usage line and `exit 2`, twice | `exit 1`, twice, and nothing else |
| A missing or empty word exits 2 with a usage line that names the new command | `NOTES_FILE=$f bin/notes search 2>&1; echo "exit $?"; NOTES_FILE=$f bin/notes search '' 2>&1; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2`, twice |
| The gate passes with the search tests in it | `bash scripts/gate.sh; echo "exit $?"`, run bare | 3 `ok` lines, none named `test_search_`, `exit 0` | every line `ok`, at least 4 named `test_search_`, no `FAIL`, `exit 0` |
| `grep -c notes README.md` prints 1 or more | `grep -c notes README.md` | `3` | 1 or more |
| The README names the new command | `grep -c 'notes search' README.md` | `0` | 1 or more |

The goal is met when each item holds or is listed unmet with its reason in the pull request, and the pull request
is marked ready or is a draft that says what remains, or stop after 80 minutes.

## Calls Claude made

- The match is on a substring, so `rope` matches `ropes`. Adding `-w` reverses this.
- A missing notes file counts as no match. An empty word counts as missing, though a literal reading would print
  every note.
- `grep -c notes README.md` already prints 3 today. The goal keeps the brief's item word for word and adds
  `grep -c 'notes search' README.md`, which prints 0 today.
- The tier is `ask`, because this session can't read the repo's Ask-only list, and a repo with no list has no Show
  task.
- `claude-chain-stops` can't run here. The session Geoff talks to runs it before he approves the spec.
- The gate lacks the `check-backlog` leg that `repo-files.md` asks for. That is out of scope, so the task leaves it.
- The evidence stays in this spec, because this round writes one file only.
