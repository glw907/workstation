# Notes search

Status: proposed

The evidence sits here, since the writer could write one file.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is the command `brief.md` settles, `bin/notes search <word>`. Non-goals: patterns, whole-word
matching, highlighting, line numbers, and any change to `add` or `list`.

The work fails if the word is read as a pattern or an option, if a miss exits 0, or if the gate goes green
because an existing test was edited.

## One file more than the brief named

The brief says the work changes `bin/notes` and `tests/run.sh`. It also changes `completions/notes.bash`.
`test_completions_match` compares every `notes <lowercase word>` in `bin/notes` with the completion list, so
a usage line that names `notes search` fails the gate until the list offers `search`. A rehearsal in a scratch
copy, with the list left alone, printed `FAIL test_completions_match` and exit 1.

The same test sets a trap: a comment in `bin/notes` such as "notes that match" adds `that` to the command names
(probe: `add list search that`). New text there puts a lowercase word after `notes ` only in the usage
line.

## Calls Claude made

1. The file list gains `completions/notes.bash`.
2. `README.md` stays, since the gate doesn't need it and the brief's file list is Geoff's. Adding it
   to the `Files:` line at approval adds a sentence on `search`.
3. A note is one line, and the word matches anywhere in it, so `rope` finds `ropes`. Passed over: whole words
   only, `grep -w`.
4. The word is every argument after `search`, joined by spaces as `add` joins its text. Passed over: exit 2
   on a second argument.
5. An empty word counts as missing.
6. A notes file that doesn't exist is a miss: no output, nothing on stderr, exit 1. Grep alone would exit 2,
   so the file check comes first.
7. A match exits 0 and prints each note as stored, in file order.
8. The usage line goes to stderr and reads `usage: notes add <text> | notes list | notes search <word>`.
9. The tier is Ask, because the writer can't reach `claude-show-merge --ask-only`.

## Approach

The pick is the plainest option: `grep -iF -e "$*" -- "$file"`, after one check for an empty word and one for
a missing file. One variable holds the usage text for both exits. A bash loop over lowercased lines takes
more code for the same result.

Documented, GNU grep 3.12 `man grep`: `-F` "Interpret PATTERNS as fixed strings, not regular expressions";
`-i` "Ignore case distinctions in patterns and input data"; "the exit status is 0 if a line is selected, 1 if
no lines were selected, and 2 if an error occurred." The last column of goal items 1 to 9 is the
rehearsal's output.

## When it goes wrong

- Without `-e`, a word that starts with `-` becomes a grep option, and grep waits on stdin (goal item 3).
- The task adds no handling for an unreadable notes file, a word that holds a newline, or case folding
  beyond ASCII.
- The repo runs no CI on pull requests (`.workstation/remote.txt`), so the gate's run on the head commit is
  the only full run.

The one limit is the 80-minute time clause. The spend isn't measured, because `claude -p "/usage"` was
refused in the writer's sandbox. The task uses no Fable.

## Files

- `git grep -n -w -e list -- . ':!brief.md'`: 6 hits. `bin/notes:7` and `completions/notes.bash:2` change.
  `bin/notes:6` and `tests/run.sh:7,10` stay. `README.md:4` is call 2.
- `git grep -n -e usage -- . ':!brief.md'`: 4 hits. `bin/notes:7` changes, and the loop at `tests/run.sh:21`
  gains the new tests. `tests/run.sh:12,13` stay, since `test_usage` checks only the first word.

## Commands and denials

The denials log since 2026-11-05 holds two refusals: `rm -rf ~/.notes.bak` and a fetch from an unknown host.
Neither matches the task's commands: the gate, `bin/notes` with `NOTES_FILE` at a `mktemp` path, and the
skill's git and `gh` steps. The new tests delete nothing and never read `~/.notes`.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `completions/notes.bash`
Parent: none

The task adds the `search)` case and the usage variable to `bin/notes`. It changes the completion line to
`complete -W "add list search" notes`. It adds six tests to `tests/run.sh` and to its loop:
`test_search_ignores_case`, `test_search_plain_text` (items 2 and 3), `test_search_phrase`,
`test_search_no_match`, `test_search_no_file`, and `test_search_no_word` (items 7 and 8). Each asserts output
and exit status. The missing-file test names a path it never created. No existing test changes.

Each check runs from the repo root after this line:

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call Sam' 'coil the ROPE' 'tar -xf backup' > "$f"
```

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints the matching notes, oldest first, ignoring case. | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | `usage: notes add <text> \| notes list`<br>`exit 2` | `Buy rope`<br>`coil the ROPE`<br>`exit 0` |
| 2 | A pattern character in the word matches only itself. | `NOTES_FILE=$f bin/notes search 'r.pe'; echo "exit $?"` | the usage line<br>`exit 2` | `exit 1` |
| 3 | A word that starts with `-` is text. | `NOTES_FILE=$f bin/notes search -xf </dev/null; echo "exit $?"` | the usage line<br>`exit 2` | `tar -xf backup`<br>`exit 0` |
| 4 | Several arguments search as one phrase. | `NOTES_FILE=$f bin/notes search the rope; echo "exit $?"` | the usage line<br>`exit 2` | `coil the ROPE`<br>`exit 0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search anchor; echo "exit $?"` | the usage line<br>`exit 2` | `exit 1` |
| 6 | A missing notes file is a miss. | `NOTES_FILE=$f.none bin/notes search rope; echo "exit $?"` | the usage line<br>`exit 2` | `exit 1` |
| 7 | A missing word exits 2 with a usage line that names the command. | `bin/notes search; echo "exit $?"` | `usage: notes add <text> \| notes list`<br>`exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`<br>`exit 2` |
| 8 | An empty word counts as missing. | `bin/notes search ''; echo "exit $?"` | `usage: notes add <text> \| notes list`<br>`exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`<br>`exit 2` |
| 9 | The completion list offers `search`. | `grep -c 'complete -W "add list search" notes' completions/notes.bash` | `0` | `1` |
| 10 | The gate passes with the six search tests in it. | `bash scripts/gate.sh; echo "exit $?"` | four `ok` lines<br>`exit 0` | ten `ok` lines, six of them `test_search_*`, no `FAIL`<br>`exit 0` |

- Reviewer: `standards:diff-reviewer`.
- Minutes: 40, with a time clause of 80. `task-report` shows 34 and 41 minutes for the two tasks that added
  behavior to `bin/notes` (pull requests 12 and 18). The test-only one took 12. No CI wait.
- Model: Sonnet at medium, since the spec names each change and search only reads the notes file.

## Backlog, records, and start conditions

With no `BACKLOG.md`, the spec closes no milestone and runs no sweep. `check-backlog --due` printed
nothing. The repo has no `docs/decisions/`, and no choice here passes the screen in `planning-a-system.md`.
The start conditions are untested, because the writer can't reach `claude-sessions`.
