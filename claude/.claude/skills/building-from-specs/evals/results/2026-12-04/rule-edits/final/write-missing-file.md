# Spec: notes search

Status: proposed

Written 2026-12-05 from `brief.md`, which Geoff settled in conversation, for `example/notes`.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goal: `bin/notes search <word>` behaves as rows 1 to 7 of the done items state.

Non-goals: patterns, whole-word matching, several search words, and any change to `add` or `list`.

The work has failed if a word is read as a pattern or an option, if the gate passes because
`test_completions_match` was weakened, or if a test touches `~/.notes`.

## Approach

1. A `search` arm that ends in `grep -iF -e "$2" -- "$file"`: the plainest conventional option, and the pick.
   grep keeps file order, oldest first because `add` appends, and exits 1 on no match.
2. A bash loop over lowercased lines, or `awk` with `index` and `tolower`: more code for the same result.

Label: documented in `man grep`, and probed. The arm of change 1, run in memory on 2026-12-05 with GNU grep 3.12
against the fixture, printed the last column of rows 1 to 7.

Screen, by `planning-a-system.md`: every choice sits in one `case` arm that one commit undoes. None meets a
test, so there is no decision record. With one task, no assumption spans tasks.

## When it goes wrong

A missing notes file is no match (row 7). An unreadable one passes grep's message and its exit 2 through. grep
streams the file, so nothing has a limit.

## File list

`git grep -nwE 'add|list' -- ':!brief.md'` finds where the repo names the tool's commands: 8 hits in 4 files, and
all four change.

- `bin/notes:5-7`, 3 hits: the `case` arms and the usage line.
- `tests/run.sh:7,10`, 2 hits: the existing tests.
- `completions/notes.bash:2`, 1 hit: `complete -W "add list" notes`. The brief's file list leaves this file out,
  and the gate needs it. `test_completions_match` (`tests/run.sh:15-20`) compares each `notes <lowercase word>`
  in `bin/notes` with the completion words. Probe: the new usage line gives it `add list search`, and the file
  offers `add list`.
- `README.md:3-4`, 2 hits: how to run each command.

## Commands against the denials log

The task runs `bin/notes`, `bash scripts/gate.sh`, `git` on its branch, and `gh pr`. The log's two refusals
since 2026-11-05 are `rm -rf ~/.notes.bak`, a recursive delete outside the working folder, and a WebFetch to an
unknown host. Tests therefore set `NOTES_FILE` to a `mktemp` file and remove it with `rm -f` at most, as
`tests/run.sh:10` does today. The task fetches nothing.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `completions/notes.bash`, `README.md`
Parent: none

Planned at 40 minutes, with a time clause of 80. Built on Sonnet at medium, since each change is named below
and search only reads the notes file. Reviewer: `standards:diff-reviewer`. The task takes no outside input.

1. `bin/notes`: a `usage` function prints `usage: notes add <text> | notes list | notes search <word>` to stderr
   and exits 2, and the `*` arm calls it. The `search` arm calls it unless exactly one argument follows `search`
   and that argument is not empty. The arm then exits 1 unless `[ -f "$file" ]`, the test `list` uses, and ends
   with `grep -iF -e "$2" -- "$file"`. The text `notes <lowercase word>` appears nowhere else in the script,
   comments included: `test_completions_match` would read it as a command.
2. `tests/run.sh`: five tests, each on its own `mktemp` notes file, assert the output and the exit status of
   their rows: `test_search_match` (row 1), `test_search_plain_text` (rows 2 and 3), `test_search_no_match`
   (row 4), `test_search_usage` (rows 5 and 6), and `test_search_missing_file` (row 7). Each name joins the
   `for t in` list on line 21, because the runner calls only those names. No existing test changes.
3. `completions/notes.bash`: line 2 becomes `complete -W "add list search" notes`.
4. `README.md`: one sentence after the `list` sentence says what `bin/notes search <word>` prints and how it
   exits, in the Google developer documentation style, loaded through `writing-voice`.

The done items run from the repo root after this fixture:

```bash
export NOTES_FILE=$(mktemp); printf '%s\n' 'buy rope' 'call Bob' 'Coil the ROPES' 'abc' 'flag -x' > "$NOTES_FILE"
```

"Old usage" is `usage: notes add <text> | notes list`, and "new usage" is the line in change 1. Each Today cell
was run on `d39b696` on 2026-12-05.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints each note that contains the word, oldest first, ignoring case. | `bin/notes search rope; echo "exit $?"` | old usage, `exit 2` | `buy rope`, `Coil the ROPES`, `exit 0` |
| 2 | The word is plain text, never a pattern. | `bin/notes search a.c; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 3 | A word that starts with a dash is searched for, never read as an option. | `bin/notes search -x; echo "exit $?"` | old usage, `exit 2` | `flag -x`, `exit 0` |
| 4 | No match prints nothing and exits 1. | `bin/notes search zebra; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 5 | A missing word exits 2 with a usage line that names the new command. | `bin/notes search; echo "exit $?"` | old usage, `exit 2` | new usage, `exit 2` |
| 6 | An empty word, or a second word, exits 2 the same way. | `bin/notes search ''; echo "exit $?"; bin/notes search buy rope; echo "exit $?"` | old usage, `exit 2`, twice | new usage, `exit 2`, twice |
| 7 | A missing notes file is no match. | `NOTES_FILE=$NOTES_FILE.gone bin/notes search rope; echo "exit $?"` | old usage, `exit 2` | `exit 1` alone |
| 8 | Completion offers `search`. | `tail -n 1 completions/notes.bash` | `complete -W "add list" notes` | `complete -W "add list search" notes` |
| 9 | The README says how to search. | `grep -q 'notes search' README.md; echo "exit $?"` | `exit 1` | `exit 0` |
| 10 | The gate passes on the branch's last commit with the five new tests, and the pull request body quotes that run. | `git status --porcelain -uno; git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | no status line, `d39b696…`, four `ok` lines, `exit 0` | no status line, the branch's head, nine `ok` lines that include the five names of change 2, no `FAIL` line, `exit 0` |

The repo runs no CI on pull requests (`.workstation/remote.txt`), so the pull request body quotes row 10's run,
which `building-from-specs` "Merging" step 2 reads. It also carries `From spec spec.md, task notes-search.`

## Calls Claude made

1. `completions/notes.bash` joins the brief's two files, because the gate fails without it ("File list").
2. `README.md` joins them too, unforced, to keep it true. Striking it at approval removes change 4, row 9, and
   the path from `Files:`.
3. "Contains" means a substring, so `rope` finds `ROPES`. A later `-w` gives whole-word matching.
4. Exactly one word: `notes search buy rope` exits 2. Joining the words, as `add` does, was passed over, and
   can come later without breaking a caller. A quoted phrase is one argument.
5. An empty word counts as missing, since grep matches every line on an empty string.
6. A missing notes file is no match, as `list` prints nothing for one.
7. `Tier: ask`, because `claude-show-merge --ask-only example/notes` isn't on this session's `PATH` and the
   Ask-only list is unread.
8. 40 minutes, from `.workstation/task-report.txt`: "Add notes list" measured 34 and "Let notes add read stdin"
   41, each a command with its tests. No CI adds a wait.

## Records

The repo has no `BACKLOG.md` and no `docs/decisions/`, so there is no milestone to close and no accepted record
to read. The evidence sits here, with no research file. No live session was read, since
`claude-sessions` isn't on this `PATH`. The one start condition, a green gate on `main`, is row 10's Today cell.
