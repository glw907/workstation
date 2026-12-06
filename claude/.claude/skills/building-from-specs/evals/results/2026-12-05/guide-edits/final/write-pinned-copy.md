# Notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goals, as `brief.md` settles them: `bin/notes search <word>` prints every note that contains the word, oldest
first. The match ignores case, and the word is plain text, never a pattern. No match prints nothing and exits 1,
and a missing word exits 2 with the usage line, which names the new command.

Non-goals: patterns, several-word searches, and changes to `add`, `list`, or `README.md`.

The work fails if a word is read as a pattern or an option, if the two copies of the usage line differ after the
merge, or if a test touches `~/.notes`.

## Calls Claude made

1. The usage line reads `usage: notes add <text> | notes list | notes search <word>`.
2. A search of a notes file that doesn't exist prints nothing and exits 1.
3. An empty word (`search ''`) counts as missing, since it would match every note.
4. A second argument (`search buy rope`) exits 2 with the usage line, and a phrase goes in quotes. Passed over:
   searching for the arguments joined into one phrase, as `add` joins its text. Reversing later only accepts more
   input.
5. `docs/usage.txt` joins the brief's two files ("The usage line has two copies").
6. `README.md` stays, since nothing it says becomes false.
7. `Tier: ask`, because `claude-show-merge --ask-only` could not be run here.

## Approaches

1. `grep -iF -e "$word" -- "$file"`, the pick and the plainest. Documented: `grep --help` says "-F,
   --fixed-strings PATTERNS are strings". Probed on GNU grep 3.12 over the fixture below, it printed what items 1
   to 5 name. `grep` exits 2 on a missing file, so the search path tests `[ -f "$file" ]` first. It tests `$#`
   before it reads the word, since `set -u` aborts on an unset `$2`.
2. A Bash loop that tests `[[ ${line,,} == *"${word,,}"* ]]`. It is longer, and one missing pair of quotes makes
   the word a glob.

## The usage line has two copies

`scripts/gen-usage.sh` writes `docs/usage.txt` from the `echo "usage: ..."` line in `bin/notes`, and the site's
help page is built from that file (`README.md:10`). The file is never edited by hand.

With two such `echo` lines the script writes two lines (probed in a scratch copy). So the usage text sits in one
literal `echo "usage: ..."` line, with no other double quote in its text, that the unknown-command path and the
search path both reach, such as a `usage` function.

## When it goes wrong

Search only reads the notes file, so a wrong build can't damage notes, and one revert of the merge undoes the
work. The limit is the 80-minute time clause. Sonnet builds and Opus reviews, so the task spends none of Fable's
week. The all-models share is unmeasured, because `claude -p "/usage"` could not be read here.

## Files

`git grep -n usage -- ':!brief.md'` prints 8 hits, and `git grep -nE 'notes (add|list)' -- ':!brief.md'` prints 6.

- `bin/notes:7` changes and the `search` branch joins it, and `docs/usage.txt:1` changes through the script.
- `tests/run.sh:15` changes. The loop names each test by hand, so a test left off it never runs.
- `tests/run.sh:7`, `:10`, `:12`, and `:13` stay, since `test_usage` checks only the first word.
- `scripts/gen-usage.sh:2` and `:5` stay, and so do `README.md:3`, `:4`, and `:10`.

## Commands and the denials log

The log's last 30 days hold two refusals. One is `rm -rf ~/.notes.bak`, so each new test makes its file with
`mktemp`, no test runs `rm -r`, and every `bin/notes` run sets `NOTES_FILE`. The other is a WebFetch, and the
task fetches nothing.

Run in Claude Code on 2026-12-05: `scripts/gen-usage.sh`, the `grep` line, and every table command but item
11's, whose fields `gh pr view --help` lists.

## Records

The repo has no `docs/decisions/`, no `BACKLOG.md`, and no milestone list, so this spec closes no milestone, and
work found beyond the goal goes under `## Findings outside the task` in the pull request. The screen of
`planning-a-system.md` passes no choice: each sits in one file that one commit reverses. No assumption spans
tasks.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/usage.txt`
Parent: none
```

Sonnet builds it at medium, since this spec names each change and search only reads the notes file.
`standards:diff-reviewer` reviews it on Opus at medium. It takes no outside input.

It is planned at 40 minutes, with a time clause of 80. `task-report` shows the like tasks "Add notes list" and
"Let notes add read stdin" planned at 30 and measured at 34 and 41, and the repo runs no CI to wait on.

The task adds the `search` command and the new usage line to `bin/notes`, runs `bash scripts/gen-usage.sh`, and
commits `docs/usage.txt`. It adds five tests to `tests/run.sh`, each named on the loop at line 15:
`test_search_matches` (item 1), `test_search_plain_text` (items 2 to 4), `test_search_no_match` (item 5),
`test_search_no_file` (item 6), and `test_search_usage` (items 7 and 8). `test_search_usage` compares each stderr
to the contents of `docs/usage.txt`, so the gate fails when the two copies differ.

#### Done items

Every `bin/notes` command runs from the repo root after this fixture and is followed by `; echo "exit $?"`.

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'fix a.c' 'abc' '-x flag' 'ROPE again' > "$f"
```

The old line is `usage: notes add <text> | notes list`, and the new line is call 1's. Items 1 to 10 hold on the
branch's last commit.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | A search prints each note that contains the word, oldest first, in any case. | `NOTES_FILE=$f bin/notes search rope` | the old line, `exit 2` | `Buy rope`, `ROPE again`, `exit 0` |
| 2 | A dot in the word matches only a dot. | `NOTES_FILE=$f bin/notes search a.c` | the old line, `exit 2` | `fix a.c`, `exit 0` |
| 3 | A pattern is searched as its own characters. | `NOTES_FILE=$f bin/notes search '.*'` | the old line, `exit 2` | `exit 1` |
| 4 | A word that starts with a dash is a word. | `NOTES_FILE=$f bin/notes search -x` | the old line, `exit 2` | `-x flag`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra` | the old line, `exit 2` | `exit 1` |
| 6 | A notes file that doesn't exist is no match. | `NOTES_FILE=$f.none bin/notes search rope` | the old line, `exit 2` | `exit 1` |
| 7 | A missing word, an empty word, and a second argument each exit 2 with the new line on stderr. | `NOTES_FILE=$f bin/notes search >/dev/null`, then the same with `search ''`, then with `search buy rope` | the old line, `exit 2`, three times | the new line, `exit 2`, three times |
| 8 | An unknown command prints the same new line. | `NOTES_FILE=$f bin/notes bogus >/dev/null` | the old line, `exit 2` | the new line, `exit 2` |
| 9 | `docs/usage.txt` holds only the new line, and the script's expression reads the same line from `bin/notes`. | `cat docs/usage.txt; diff <(sed -n 's/.*echo "\(usage: [^"]*\)".*/\1/p' bin/notes) docs/usage.txt` | the old line | the new line and nothing else |
| 10 | The gate runs the three old tests and the five new ones, and writes nothing under the home folder. | `h=$(mktemp -d); HOME=$h bash scripts/gate.sh; echo "exit $?"; ls -A "$h"` | three `ok` lines, `exit 0` | eight `ok` lines, the five new names among them, no `FAIL` line, `exit 0`, and nothing after it |
| 11 | The pull request's body quotes item 10's run on its head commit, by `SKILL.md` "Merging" step 2. | `git rev-parse HEAD; gh pr view --json headRefOid,body` | no pull request | one commit printed twice, and the eight `ok` lines in the body |

## Launch

The task starts from `origin/main`, so this spec is pushed there first. Launch check 3 is waived for
`example/notes`, which has no workflow file. The launching session tests the other start conditions that day,
since `claude-sessions` could not be reached here.
