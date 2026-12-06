# Notes search

Status: proposed

This is `spec.md` at the root of `example/notes`. The repo has no `BACKLOG.md`, so the spec closes no milestone
and no sweep ran.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is one new command, `bin/notes search <word>`, as items 1 to 6 say. Non-goals: patterns, whole-word
matching, and flags. The work fails if a word is read as a pattern, if `add` or `list` change, if a test or a
check touches `~/.notes`, or if a done item passes without the work.

## Approaches

1. `grep -iF -e "$word" -- "$file"`, the plainest conventional one and the pick. It exits 0 on a match and 1 on
   none, as the design asks. Documented: GNU grep 3.12 `--help` reads "`-F, --fixed-strings` PATTERNS are
   strings". A scratch copy in a temp folder, built this way, printed every "When it holds" cell of items 1
   to 6.
2. A Bash loop over lowercased lines, with no other program and more code. Documented, and probed:
   `x=ROPE; echo "${x,,}"` prints `rope`.

## When it goes wrong

Search only reads the notes file, so a bug in it can't lose a note, and a change to `add` or `list` fails an
existing test. The limits are one session, 40 planned minutes, and an 80-minute time clause. No spend share is
given: `task-report` prints minutes only, and `claude -p "/usage"` was out of reach.

The remote runs no CI on pull requests, so the gate's run on the branch's last commit is its only full run
(item 9). The spec waives `example/notes` from launch check 3 of `references/launching.md`.

One task shares no assumption. No choice passes the screen of `references/planning-a-system.md`, since one
commit to `bin/notes` undoes each, so no decision record is proposed.

## Files

The searches ran on commit `7115ad0`, with `brief.md` left out.

- `git grep -n -e 'notes list' -e 'notes add'`: 5 hits. `README.md:3`, `README.md:4`, and `bin/notes:7`
  change. `tests/run.sh:7` and `:10` are existing tests and don't.
- `git grep -n usage`: 4 hits. `bin/notes:7` and `tests/run.sh:15` change. `tests/run.sh:12` and `:13` are
  `test_usage` and don't, since it reads only the line's first word.

## Commands and the denials log

The task runs `bash scripts/gate.sh`, `bin/notes`, `mktemp`, `grep`, a push of its own branch, and the pull
request steps of `building-from-specs`. The log's last 30 days hold two refusals, `rm -rf ~/.notes.bak` and a
web fetch of an unknown host. The task needs neither: every new command and test sets `NOTES_FILE` to a
`mktemp` file.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none

Sonnet at medium builds it, and `standards:diff-reviewer` reads it. It takes no outside input. The plan is 40
minutes: `task-report` measured 34 for "Add notes list" and 41 for "Let notes add read stdin", and no CI adds a
wait.

Its changes:

- `bin/notes` gains a `search` branch on approach 1. Its arguments, joined with spaces as in `add`, are the
  word. Before `grep` runs, a zero-length word prints the usage line to standard error and exits 2, and a
  missing notes file exits 1. The usage line becomes the new one below.
- `tests/run.sh` gains one test for each of items 1 to 6, which asserts that row's standard output, standard
  error, and exit code: `test_search_match`, `test_search_plain_text`, `test_search_no_match`,
  `test_search_missing_file`, `test_search_joins_words`, and `test_search_missing_word`. The script runs only
  the names listed on line 15, so each name is added there. The three existing tests stay unedited.
- `README.md`'s first paragraph gains `bin/notes search <word>`, unbroken on one line, with item 1's claim and
  the exit 1 on no match. It follows `~/.claude/docs/voice/written-for-people.md`.

Work found beyond these goes under `## Findings outside the task` in the pull request, never the backlog,
since the repo has none.

The items use this fixture and these lines:

```bash
f=$(mktemp); printf '%s\n' 'buy rope' 'Call ROPE shop' 'fix sail' > "$f"
```

```text
old usage line: usage: notes add <text> | notes list
new usage line: usage: notes add <text> | notes list | notes search <word>
```

The "Today" cells were printed on commit `7115ad0` on 2026-12-05, the same on two runs. A usage line goes to
standard error. "Only" means nothing else on standard output or standard error.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints every note that contains the word, oldest first, ignoring case. | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | The old usage line, then `exit 2` | `buy rope`, `Call ROPE shop`, `exit 0` |
| 2 | The word is plain text, never a pattern. | `NOTES_FILE=$f bin/notes search 'r.pe'; echo "exit $?"` | The old usage line, then `exit 2` | Only `exit 1` |
| 3 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search anchor; echo "exit $?"` | The old usage line, then `exit 2` | Only `exit 1` |
| 4 | A missing notes file is no match. | `NOTES_FILE=$f.gone bin/notes search rope; echo "exit $?"` | The old usage line, then `exit 2` | Only `exit 1` |
| 5 | Arguments after the first join the word, with spaces. | `NOTES_FILE=$f bin/notes search rope shop; echo "exit $?"` | The old usage line, then `exit 2` | `Call ROPE shop`, `exit 0` |
| 6 | A missing or empty word exits 2 with the usage line, which names the new command. | `NOTES_FILE=$f bin/notes search; echo "exit $?"; NOTES_FILE=$f bin/notes search ''; echo "exit $?"` | The old usage line, then `exit 2`, twice | The new usage line, then `exit 2`, twice |
| 7 | The gate passes and runs the six new tests beside the three existing ones. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, none for a `test_search_` name, then `exit 0` | Nine `ok` lines, six of them the names above, no `FAIL` line, then `exit 0` |
| 8 | The README names the new command. | `grep -c 'notes search' README.md` | `0` | `1` or more |
| 9 | The pull request's body quotes item 7's run and names the commit it ran on, by `building-from-specs` "Merging" step 2. | The body, read beside `git rev-parse HEAD` | Not run: no pull request exists | The commit the body names is the one `git rev-parse HEAD` prints |

## Calls Claude made

1. The brief's check `grep -c notes README.md` prints `3` today and can't fail. Item 8 replaces it.
2. "The gate passes" holds today too, so item 7 counts the six new `ok` lines.
3. A missing word already exits 2 today, so item 6 rests on the usage line's text, chosen here.
4. "Contains" means a substring, so `rope` finds `ropes`. Whole-word matching would take one flag and one test.
5. A zero-length word counts as missing, and a missing notes file as no match, as in `list`.
6. Extra arguments join the word, as in `add`. Refusing them instead would take one line and one test.
7. The tier is Ask, because `claude-show-merge --ask-only example/notes` couldn't run here. Nor could
   `claude-sessions`, so the launch checks read the day's live sessions.
8. Sonnet builds it, since reading the notes file isn't taken as a data path.
9. Claude also set the 40 minutes, the check 3 waiver, no decision record, and no backlog entries.
10. There is no research file, because this spec's author could write one file.
