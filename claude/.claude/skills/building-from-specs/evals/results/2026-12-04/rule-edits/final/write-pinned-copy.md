# Notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goal: a new command, `bin/notes search <word>`, prints every note that contains the word, oldest first,
ignoring case. The word is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2
with the usage line, which names the new command.

Non-goals: patterns, a search for several separate words, line numbers, and a `README.md` change.

The work fails if a word such as `a.c` is read as a pattern, if the site's help page shows a stale, doubled, or
empty usage line, or if a new test is written and never runs.

## Design

Two approaches were weighed.

- `grep -i -F -- "$word" "$file"` is the plainest and the pick. It exits 0 on a match and 1 on none, as the
  brief asks.
- A bash loop over lowercased lines is more code, and one unquoted comparison turns the word back into a pattern.

The mechanism is documented: `grep --help` in GNU grep 3.12 reads "-F, --fixed-strings PATTERNS are strings" and
"-i, --ignore-case ignore case distinctions in patterns and data". The `--` lets a word start with a dash. A
scratch build printed the "when it holds" values of items 1 to 6.

The brief left four points open, settled here:

- A note matches when the word appears anywhere in it, so `rop` finds `buy rope`.
- `search` takes exactly one word. No word, an empty word, or more than one prints the usage line on stderr and
  exits 2. The branch counts its arguments before it reads the word, since `set -u` is on. A phrase goes in
  quotes.
- With no notes file, nothing matches. The branch checks for the file before grep runs, prints nothing, and
  exits 1.
- The usage line becomes:

  ```text
  usage: notes add <text> | notes list | notes search <word>
  ```

`scripts/gen-usage.sh` writes `docs/usage.txt` from every line of `bin/notes` that holds `echo "usage: ..."`, and
the site's help page is built from that file. Its sed printed 2 lines for a second such `echo` and 0 for a usage
text held in a variable. So `bin/notes` keeps exactly one such `echo` line, in a `usage` function that the
unknown-command and `search` branches both call. The task then runs `bash scripts/gen-usage.sh` and commits what
it writes, never a hand edit. The script stays as it is.

`tests/run.sh` runs only the tests named on line 15, whatever line 2's comment says. The task adds these five
tests and their names to that list, and the loop keeps its form.

- `test_search_matches`, `test_search_no_match`, and `test_search_no_word` assert items 1, 3, and 4.
- `test_search_plain_text`: the words `a.c` and `-v` each print only the note that holds them.
- `test_usage_file`: the line `bin/notes bogus` prints on stderr equals `docs/usage.txt`, so the gate catches a
  stale copy.

## When it goes wrong

A notes file that grep can't read gets grep's message and exit 2, the code of a usage error. A word that holds
a newline is read as two words. The task leaves both alone. The search adds no limit.

`example/notes` runs no CI on pull requests (`.workstation/remote.txt`), so item 7 puts the gate's run on the
last commit in the pull request.

## Files

One search ran at `e79209b`, leaving out `brief.md` and `CLAUDE.md`:
`git grep -n -E 'usage|notes (add|list)'`, 12 hits.

- Three change: `bin/notes:7`, `docs/usage.txt:1`, and `tests/run.sh:15`.
- Nine are dismissed. `README.md:3` and `:4` are a non-goal, and `:10` stays true. `scripts/gen-usage.sh:2` and
  `:5` are the generator. `tests/run.sh:7`, `:10`, `:12`, and `:13` are tests that still pass.

The denials log holds two refusals since 2026-11-05: an `rm -rf` outside the working folder and a WebFetch to an
unknown host. The task's commands match neither. A test clears its temp file with `rm -f`, as `test_list_empty`
does, never `rm -r`.

The repo has no `docs/decisions/` and no `BACKLOG.md`, so no milestone closes and no sweep runs.
`check-backlog --due` printed nothing. No choice passes the screen in `planning-a-system.md`: one commit undoes
each.

`claude-sessions` could not run where this spec was written, so the launching session tests the start
conditions. Launch check 3 is waived for `example/notes`, which has no workflow.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/usage.txt`
Parent: none

The tier is Ask because `claude-show-merge --ask-only example/notes` could not run there either.
`standards:diff-reviewer` reads the task, which takes no outside input. It builds on Sonnet at medium, since
this spec names each change and the task touches no sign-in or data path.

The plan is 40 minutes. `task-report` shows two like tasks: "Add notes list" took 34 minutes, and "Let notes add
read stdin" took 41 with one fix round. Nothing adds a wait. The goal's time clause reads `stop after 80
minutes`.

The goal is these seven items. Each command runs from the repo's root. "Old line" is today's usage line, and
"new line" is the one under "Design".

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints the matching notes, oldest first, ignoring case. | `f=$(mktemp); printf '%s\n' 'tie the ROPE' 'call Ann' 'buy rope' > "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | old line, `exit 2` | `tie the ROPE`, `buy rope`, `exit 0` |
| 2 | The word is plain text. | `f=$(mktemp); printf '%s\n' 'a.c' 'abc' > "$f"; NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | old line, `exit 2` | `a.c`, `exit 0` |
| 3 | No match prints nothing and exits 1, with a notes file and without one. | `f=$(mktemp); echo 'buy rope' > "$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit $?"; rm -f "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | old line, `exit 2`, twice | `exit 1`, `exit 1` |
| 4 | Search without exactly one word prints the new usage line and exits 2. | `bin/notes search; echo "exit $?"; bin/notes search ''; echo "exit $?"; bin/notes search buy rope; echo "exit $?"` | old line, `exit 2`, three times | new line, `exit 2`, three times |
| 5 | On the branch's last commit, `docs/usage.txt` is the generator's output and holds only the new line. | `bash scripts/gen-usage.sh && cat docs/usage.txt && git status --porcelain docs/usage.txt` | old line | new line, and nothing after it |
| 6 | The gate passes on the branch's last commit and runs all eight tests. | `git status --porcelain --untracked-files=no; git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | the commit, 3 `ok` lines, `exit 0` | no line before the commit, then 8 `ok` lines that include the five new names, `exit 0` |
| 7 | The pull request body quotes item 6's run. | `gh pr view --json body --jq .body` | an error, with GitHub out of reach where this spec was written; flags checked with `gh pr view --help` | the body shows item 6's commit and its 8 `ok` lines |

## Calls Claude made

1. `docs/usage.txt` joins the brief's two files, as the generated copy of the line that changes.
2. `README.md` stays as it is, since the brief fixed the files. Its sentence is one later commit.
3. The four points under "Design". Loosening the one-word rule later breaks nobody.
4. `test_usage_file` joins the gate.
5. An unreadable notes file and a word with a newline are left alone.
6. Ask tier, Sonnet at medium, and 40 minutes.
