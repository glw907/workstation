# Spec: notes search and notes count

Status: proposed

Written 2026-12-05 from `brief.md`, for `example/notes`.

## What Geoff asked for

"Two small commands: one to find a note, and one to tell me how many I have."

The goals are `bin/notes search <word>`, `bin/notes count`, and a usage line that names both. The non-goals are
patterns, whole-word matching, flags, and any change to `add`, `list`, or `README.md`. The work fails if `search`
reads the word as a pattern or an option, if `count` disagrees with the lines `list` prints for a file that
`add` wrote, or if a pull request can't merge.

## One departure from the brief: `count` waits for `search`

The brief launches both tasks at once, because neither needs the other's code. Both still rewrite the same two
lines: the usage line in `bin/notes` and the `for t in` line in `tests/run.sh`. In a scratch clone, each command
was built on its own branch from `main`, and `search` was merged first:

```text
$ git merge-tree --write-tree --name-only main count
CONFLICT (content): Merge conflict in bin/notes
CONFLICT (content): Merge conflict in tests/run.sh
exit=1
```

`building-from-specs` "Merging" step 2 merges past a conflict only when that command exits 0, so the second pull
request would come back to Geoff as a send-back.

So `count` carries `Parent: search` and starts only after `search` merges. Nobody could be asked, so the call is
made here and is the first thing to check at approval. To take the brief as written, set `Parent: none`,
rewrite the `Stops:` line and the usage line `count` expects, and plan for that conflict.

## Behavior

A note is one line of `$NOTES_FILE`. `search` prints each note that contains the word, in file order, ignoring
case. The word is plain text: a substring, never a pattern or an option. Words after `search` are joined with one
space, as `add` joins its text. No match, or no notes file, prints nothing and exits 1. No word prints the usage
line and exits 2.

`count` prints the number of notes as digits alone and exits 0. It prints `0` when the file is missing or empty.

Every usage error prints the same line, on stderr, with exit 2. Its text after each task:

```text
after search:  usage: notes add <text> | notes list | notes search <word>
after count:   usage: notes add <text> | notes list | notes search <word> | notes count
```

## Approaches

The match takes the plainest option, `grep -iF -e "$word" "$file"`, behind tests for an empty word and a missing
file. The count takes `wc -l < "$file"` behind the same file test. `grep -c ''` was passed over: on an empty file
it prints `0` and exits 1, which `set -e` turns into a failure.

One pull request for both commands is the plainest shape, and the brief rules it out.

## When it goes wrong

Neither command adds error handling: an unreadable notes file makes `grep` or the shell print its own error, and
the tool exits non-zero. Nothing caps the file's size. If `search` is sent back or rejected, `count` doesn't
launch.

## Sources

Every mechanism is documented. `grep --help`, GNU grep 3.12: "-F, --fixed-strings PATTERNS are
strings" and "-i, --ignore-case ignore case distinctions in patterns and data". `man grep`: "1 if no lines were
selected, and 2 if an error occurred", so a missing file gets its own test.

Both tasks assume that a note is one line (`bin/notes` line 5, `printf '%s\n' "$*" >> "$file"`) and that the
gate is the only full run (`.workstation/remote.txt`: "The repo runs no CI on pull requests"). The first is less
proven: an `add` whose text holds a newline writes two notes.

## Files and commands

`git grep -n -e 'usage' -e 'notes add' -e 'notes list'` gives 9 hits in 4 tracked files. Both tasks change
`bin/notes` (1 hit, the usage line) and `tests/run.sh` (5 hits, the tests and the `for t in` line). `README.md`
(2 hits) is dismissed, because the brief fixes each task's files at two, and `brief.md` (1 hit) is this spec's
source.

Each task runs `bin/notes` with `NOTES_FILE` set and `bash scripts/gate.sh`. The denials log's last 30 days hold
a refused `rm -rf` outside the working folder and a refused web fetch. So each new test makes its notes file
with `mktemp` and removes one only with `rm -f`, as `test_list_empty` does, and uses no `rm -r`, `~/.notes`, or
network.

## Tasks

Stops: `search`, Geoff's merge, which `count` waits on; then `count`, Geoff's merge, which nothing waits on.

Each task is built on Sonnet at medium, since this spec names each change and neither touches a sign-in or data
path. `standards:diff-reviewer` reads each, and neither takes outside input. The repo runs no CI on pull
requests, so this spec waives `example/notes` from the CI check of `references/launching.md` step 3, and each
pull request body quotes the gate's run on its head commit.

Every command in the tables runs from the repo root after this setup, and `rm -f "$f" "$f.empty"` clears it:

```bash
f=$(mktemp); printf 'buy rope\nRope the boat\ncall Sam at 5.30\ncall Sam at 5:30\n' > "$f"
```

Today, on `main` at `1295541`, every `bin/notes` command in the tables prints
`usage: notes add <text> | notes list` and `exit=2`, and the gate prints three `ok` lines and `exit=0`. A
throwaway build of both commands in the scratch clone printed the "holds" results.

### Task: search

```text
Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Planned at 40 minutes, with a time clause of 80. `task-report` measured "Add notes list" at 34 minutes and "Let
notes add read stdin" at 41, and this task carries more cases than either.

The task adds a `search` arm to the `case` in `bin/notes`, replaces the usage line, and adds eight tests to
`tests/run.sh`, one for each of items 1 to 8 in order: `test_search_match`, `test_search_plain_text`,
`test_search_dash_word`, `test_search_phrase`, `test_search_no_match`, `test_search_no_file`,
`test_search_no_word`, and `test_usage_names_search`. Each name joins the `for t in` line. The last two check
that the usage line contains `notes search <word>`, never its whole text, so `count` leaves them alone.
`test_usage` stays as it is.

| # | Done item | Command | Holds when it prints |
| --- | --- | --- | --- |
| 1 | A match prints each note that contains the word, in file order, whatever its case. | `NOTES_FILE=$f bin/notes search ROPE; echo "exit=$?"` | `buy rope`, `Rope the boat`, `exit=0` |
| 2 | The word is plain text, never a pattern. | `NOTES_FILE=$f bin/notes search 5.30; echo "exit=$?"` | `call Sam at 5.30`, `exit=0` |
| 3 | A word that starts with `-` is still a word. | `NOTES_FILE=$f bin/notes search -v; echo "exit=$?"` | `exit=1` alone |
| 4 | Words after `search` are joined with one space. | `NOTES_FILE=$f bin/notes search the boat; echo "exit=$?"` | `Rope the boat`, `exit=0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search anchor; echo "exit=$?"` | `exit=1` alone |
| 6 | A missing notes file is no match, with nothing on stderr. | `NOTES_FILE=$f.none bin/notes search rope; echo "exit=$?"` | `exit=1` alone |
| 7 | No word is a usage error. | `NOTES_FILE=$f bin/notes search; echo "exit=$?"` | the "after search" usage line, `exit=2` |
| 8 | The usage line names `search`. | `bin/notes bogus; echo "exit=$?"` | the "after search" usage line, `exit=2` |
| 9 | The gate passes on the branch's last commit, with the eight new tests. | `bash scripts/gate.sh; echo "exit=$?"` | today's three `ok` lines, an `ok` line for each of the eight tests, no `FAIL`, `exit=0` |

### Task: count

```text
Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: search
```

Planned at 35 minutes, with a time clause of 70. Its like task, "Add notes list", measured 34.

The task adds a `count` arm to the `case` in `bin/notes`, appends ` | notes count` to the usage line `search`
left, and adds four tests to `tests/run.sh`: `test_count_lines`, `test_count_no_file`, `test_count_empty_file`,
and `test_usage_names_count`. The first three test items 1 to 3, and the last tests items 4 and 5 by checking
that the line contains `notes count`. Each name joins the `for t in` line.

| # | Done item | Command | Holds when it prints |
| --- | --- | --- | --- |
| 1 | `count` prints the number of notes as digits alone. | `NOTES_FILE=$f bin/notes count; echo "exit=$?"` | `4`, `exit=0` |
| 2 | A missing notes file counts as 0. | `NOTES_FILE=$f.none bin/notes count; echo "exit=$?"` | `0`, `exit=0` |
| 3 | An empty notes file counts as 0. | `: > "$f.empty"; NOTES_FILE=$f.empty bin/notes count; echo "exit=$?"` | `0`, `exit=0` |
| 4 | The usage line names both commands. | `bin/notes bogus; echo "exit=$?"` | the "after count" usage line, `exit=2` |
| 5 | `search` with no word prints the same line. | `NOTES_FILE=$f bin/notes search; echo "exit=$?"` | the "after count" usage line, `exit=2` |
| 6 | The gate passes on the branch's last commit, with the four new tests. | `bash scripts/gate.sh; echo "exit=$?"` | every `ok` line that `main` prints when the task starts, an `ok` line for each of the four tests, no `FAIL`, `exit=0` |

## Records and checks not run

No choice passed the screen of `references/planning-a-system.md`, since one commit undoes each. The repo has no
`docs/decisions/`, `BACKLOG.md`, or milestone list, so the spec closes no milestone and swept nothing. Its
evidence is quoted here, since no research file could be written. Two checks couldn't run here and fall to the
session that takes approval: the day's live sessions and `claude-show-merge --ask-only example/notes`.

## Calls Claude made

1. `count` waits for `search`, against the brief's "both launch at once".
2. `search` goes first, as Geoff named it first.
3. Both tasks are `Tier: ask`, because the Ask-only list couldn't be read. If it leaves out both files, Geoff
   can mark both `show` at approval, and the chain runs without a stop.
4. The word matches as a substring, so `search rope` finds "ropes".
5. The cases the brief leaves open, settled under "Behavior": joined words, no word, no notes file for `search`,
   an empty file for `count`, and the usage line's exact text.
6. `README.md` won't mention the new commands. One direct change can add them afterward.
7. The minutes, and the CI waiver.
