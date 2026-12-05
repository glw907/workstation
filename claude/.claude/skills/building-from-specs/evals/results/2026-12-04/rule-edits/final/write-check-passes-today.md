# Notes search

Status: proposed

Written 2026-12-05 from `brief.md`. Call 1 replaces a check the owner worded.

## Intent

The owner said: "I want to find a note without scrolling through the whole list."

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores case,
and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2
with the usage line, which names the new command.

Non-goals are patterns, whole-word matching, and any change to `add` or `list`. The work fails if a character
such as `.` changes what matches, if a search with no match exits 0, or if a test touches the real `~/.notes`.

## Approach

- `grep -iF -- "$word" "$file"` is the plainest conventional approach and the pick. grep keeps file
  order, oldest first, and exits 1 on no match.
- Passed over: a bash loop that rebuilds grep, and `grep -i` with escaped pattern characters, which fails
  at the first one missed.

Both flags are documented: `grep --help` prints `-F, --fixed-strings  PATTERNS are strings`
and `-i, --ignore-case  ignore case distinctions in patterns and data`. Only one task rests on any
assumption, and its least proven is that the owner's grep takes both flags, which POSIX requires.

## When it goes wrong

- An empty word (`bin/notes search ""`), checked first: the usage line and exit 2, since to grep it matches
  every line.
- No notes file: no output and exit 1, checked before grep, which would exit 2 (probed), the usage status.
- An unreadable notes file: grep's message and exit 2 pass through. No limits apply.

## Files

- `git grep -n usage -- . ':!brief.md'` has 4 hits. `bin/notes:7` and `tests/run.sh:15`, the loop's test
  list, change. `tests/run.sh:12` and `:13`, `test_usage`, check only the first word and stay.
- `git grep -n -e 'notes list' -e 'notes add' -- . ':!brief.md'` has 5 hits. `README.md:4` starts the `list`
  sentence, which ends on line 5, and the new text follows it. `README.md:3` and `tests/run.sh:7` and `:10`
  stay, and `bin/notes:7` is counted above.

## Checked before approval

- The denials log's two refusals since 2026-11-05 are `rm -rf ~/.notes.bak` and a WebFetch. The task's
  commands (the gate, `bin/notes`, `grep`, `mktemp`, git, `gh`) match neither.
- `example/notes` runs no CI on pull requests. This spec waives launch check 3 for it by name, and the pull
  request body quotes the gate's run on the head commit (`building-from-specs` "Merging", step 2).
- Live sessions are unread: `claude-sessions` is not on the writer's PATH.
- The repo has no `docs/decisions/` and no `BACKLOG.md`, so no milestone closes and no sweep ran.
- No choice passes the screen in `planning-a-system.md`: each is one line that one commit undoes.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none

Sonnet at medium builds the task: each change is named, and search only reads the notes file.
`standards:diff-reviewer` reviews it. It takes no outside input. The plan is 40 minutes and the time clause
80: `task-report` has "Add notes list" at 34 and "Let notes add read stdin" at 41, and no CI adds a wait.

1. In `bin/notes`, add a `search` arm. It joins the words after `search` with spaces, as `add` does,
   handles an empty word, then a missing file, as "When it goes wrong" says, then runs the pick and exits
   with grep's status. Both arms print one shared usage line on stderr:

   ```text
   usage: notes add <text> | notes list | notes search <word>
   ```

2. In `tests/run.sh`, add the six tests that done item 5 names and add each name to the `for` loop's list,
   or the test never runs. Each points `NOTES_FILE` at a `mktemp` path, removed first for the no-file test.
   They cover case and file order, `a.c` against `abc`, `bin/notes search buy rope`
   finding `Buy rope`, no match, no file, and the whole new usage line with exit 2 for no word and for `""`.
3. In `README.md`, after the sentence about `list`, add these sentences, which follow
   `~/.claude/docs/voice/written-for-people.md`:

   ```text
   `bin/notes search <word>` prints every note that contains the word, oldest first. The match
   ignores case, and the word is plain text, never a pattern. It prints nothing and exits 1 when
   no note matches.
   ```

#### Done items

Each command was run from the repo root today, on commit 7115ad0. "Old usage" is
`usage: notes add <text> | notes list`, and "new usage" is the line in change 1.

| # | Claim | Command | Prints today | Holds when it prints |
| --- | --- | --- | --- | --- |
| 1 | Search ignores case and prints matches oldest first. | `f=$(mktemp); printf '%s\n' 'Buy rope' 'call Sam' 'coil the ROPE' > "$f"; NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | old usage, `exit 2` | `Buy rope`, `coil the ROPE`, `exit 0` |
| 2 | The word is plain text. | `f=$(mktemp); printf '%s\n' 'a.c' 'abc' > "$f"; NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | old usage, `exit 2` | `a.c`, `exit 0` |
| 3 | No match prints nothing and exits 1. | `f=$(mktemp); printf '%s\n' 'Buy rope' > "$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit $?"` | old usage, `exit 2` | `exit 1` |
| 4 | A missing word exits 2 with a usage line that names the command. | `bin/notes search; echo "exit $?"` | old usage, `exit 2` | new usage, `exit 2` |
| 5 | The gate passes and runs the six new tests. | `bash scripts/gate.sh; echo "exit $?"` | 3 `ok` lines, `exit 0` | 9 `ok` lines, among them `test_search_match`, `test_search_literal`, `test_search_phrase`, `test_search_no_match`, `test_search_no_file`, and `test_search_usage`, no `FAIL` line, `exit 0` |
| 6 | The README names the new command. | `grep -c 'notes search' README.md` | `0` | `1` or more |

## Calls Claude made

1. The brief's README check, `grep -c notes README.md`, prints `3` today, so it can't fail. Item 6 counts
   `notes search` instead, `0` today, and passing it passes the brief's check too.
2. The gate and a missing word's exit 2 also pass today, so item 5 counts the new tests and item 4 rests on
   the usage text.
3. "Contains" means anywhere in the line, so `rope` finds `ropes`. An empty word counts as missing, and a
   missing notes file as no match.
4. Words after `search` are joined as `add` joins them. Exit 2 on a second word was passed over. Reversing
   changes one line and one test.
5. The tier is `ask`: `claude-show-merge` is not on the writer's PATH, so the Ask-only list is unread.
