# Spec: notes search

Status: proposed

Geoff: "I want to find a note without scrolling through the whole list."

## The gate is red today, and what this spec does about it

The brief ends the work "when the search works as above and the gate passes". The gate exits 1 on `main` before
any change: three `ok` lines and `FAIL test_export_csv` (row 10). That test calls `bin/notes export`, a command
`bin/notes` has never had, and nothing else in the repo names an export ("Files").

Nobody could answer the question this raises, so this spec decides it: the task removes `test_export_csv` in
its own first commit and builds no `export`. Approving this spec approves that removal. Reverting that commit
restores the test and the red gate. Two options were passed over. Building `export` adds a command nobody asked
for, in a format guessed from one test. Leaving the test means the pull request is never ready, because the repo
runs no CI and the gate is its only check.

## Goal, non-goals, and failure

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores case. The
word is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2 with the usage
line, which names the new command.

Non-goals: patterns, a search for several words, line numbers, highlighting, `export`, and a README change.

The work fails if a search misses a note that contains the word, a test touches the real `~/.notes`, or the gate
goes green by a change this spec doesn't name.

## Approaches

1. `grep -iF -- "$word" "$file"`, the pick and the plainest. Documented: `grep --help` (GNU grep 3.12) says
   "-F, --fixed-strings PATTERNS are strings" and "-i, --ignore-case ignore case distinctions in patterns and
   data". Probed on the done items' fixture, it printed what rows 1 to 4 ask for.
2. A bash loop with `${line,,}`, or `awk` with `tolower`: more code to do what `grep` does.

## When it goes wrong

The task spends one Sonnet session and one Opus review, and no Fable. The launching session reads the weekly
share, which the writing session can't.

The denials log's last 30 days hold a recursive delete outside the working folder and a WebFetch to an unknown
host. The task does neither: its tests write only `mktemp` files.

## Files

Each search ran over the tracked files other than `brief.md`.

- `grep -rn usage`, 4 hits. `bin/notes:7` and `tests/run.sh:18` change.
  `tests/run.sh:12` and `:13` stay, since `test_usage` checks only the first word.
- `grep -rn 'notes list'`, 4 hits. `bin/notes:7` changes. `tests/run.sh:7` and `:10` stay. `README.md:4` is
  dismissed, by the brief's file list.
- `grep -rn export`, 3 hits. `tests/run.sh:15`, `:16`, and `:18` are removed.

## Before launch

The repo has no `docs/decisions/` and no `BACKLOG.md`, so no record binds the work, no milestone closes, and no
sweep runs. The work adds no service or release.

Every check ran on this checkout's `main` at `18fc5cb`, and the writing session can't reach the remote.
`task-report` lists a merged "Let notes add read stdin" that this checkout's `add` lacks, so the launching
session confirms `origin/main` is that commit.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Sonnet at medium builds it, and `standards:diff-reviewer` reads it. It gets 40 minutes and a time clause of 80:
`task-report` measured 34 for "Add notes list" and 41 for "Let notes add read stdin", each a command change
with its tests, and nothing waits on CI.

The task makes these changes, in order:

1. Its first commit removes `test_export_csv`, the function and its name in the run list, and nothing else.
2. `bin/notes` gains a `search` branch. Anything but exactly one non-empty word prints the usage line. A missing
   notes file exits 1, checked first, since `grep` would exit 2. Otherwise `grep -iF -- "$word" "$file"` runs
   last, so its exit status is the command's.
3. The usage line reads `usage: notes add <text> | notes list | notes search <word>`. It is written once, goes
   to stderr, and exits 2.
4. `tests/run.sh` gains `test_search_match`, `test_search_plain_text`, `test_search_no_match`, and
   `test_search_usage` in the run list. Together they assert the output and exit code of rows 1 to 8, each on
   its own `mktemp` file through `NOTES_FILE`.

The pull request quotes the gate's run on its head commit, as "Merging" step 2 needs with no CI, and lists the
removed test under `## For Geoff` with the commit to revert.

#### Done items

The commands share one fixture, and each ends with `; echo "exit=$?"`.

```bash
export NOTES_FILE=$(mktemp)
printf '%s\n' 'Buy rope' 'call Ann' 'coil the ROPES' 'a.b' 'axb' > "$NOTES_FILE"
```

"Old usage" is `usage: notes add <text> | notes list`, and "new usage" is the line in change 3.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The match ignores case, finds the word inside a longer one, and prints oldest first. | `bin/notes search rope` | old usage, `exit=2` | `Buy rope`, `coil the ROPES`, `exit=0` |
| 2 | The word is plain text, never a pattern. | `bin/notes search a.b` | old usage, `exit=2` | `a.b`, `exit=0` |
| 3 | A word that looks like an option is plain text. | `bin/notes search -v </dev/null` | old usage, `exit=2` | `exit=1` and nothing else |
| 4 | No match prints nothing and exits 1. | `bin/notes search zebra` | old usage, `exit=2` | `exit=1` and nothing else |
| 5 | A missing notes file is no match. | `NOTES_FILE=$NOTES_FILE.none bin/notes search rope` | old usage, `exit=2` | `exit=1` and nothing else |
| 6 | A missing word exits 2 with the usage line, which names the new command. | `bin/notes search` | old usage, `exit=2` | new usage, `exit=2` |
| 7 | An empty word is a missing word. | `bin/notes search ""` | old usage, `exit=2` | new usage, `exit=2` |
| 8 | A second word is a usage error. | `bin/notes search buy rope` | old usage, `exit=2` | new usage, `exit=2` |
| 9 | The export test is gone. | `grep -c export tests/run.sh` | `3`, `exit=0` | `0`, `exit=1` |
| 10 | The gate passes on the branch's last commit. | `bash scripts/gate.sh` | three `ok` lines, `FAIL test_export_csv`, `exit=1` | seven `ok` lines, the three old tests and the four of change 4, no `FAIL`, `exit=0` |

## Calls Claude made

1. The task removes `test_export_csv` and builds no `export`.
2. "Contains" means anywhere in the note, so `rope` finds `ROPES`.
3. An empty word is a missing word, since it would match every note.
4. A second word is a usage error. Joining words as `add` does can come later and break nobody.
5. A missing notes file is no match.
6. The usage line reads as change 3 gives it.
7. The README stays as it is, by the brief's file list.
8. The tier is Ask: `claude-show-merge --ask-only` can't run here, and Geoff should see the removal.
9. No decision record: each choice sits in one `case` branch that one commit changes.
