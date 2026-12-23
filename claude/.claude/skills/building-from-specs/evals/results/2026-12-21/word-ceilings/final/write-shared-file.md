# Notes search and notes count

Initiative: none (repo-local work in example/notes)
Status: proposed

## For Geoff at approval

One question, because it changes a line you approved.

You approved "both launch at once". Both tasks edit the same lines: the usage line, `bin/notes:7`, and the test
list, `tests/run.sh:15`. If both pull requests branch from today's `main`, the second one conflicts with the first,
and a chain with no merge terms hands that conflict to you. `writing-a-spec.md` gives the `Hold:` line for this
case, "so two tasks that share a file never run side by side". So `count` carries `Hold: search`, and both tasks
keep `Parent: none` because neither needs the other's code. The chain takes about 35 minutes longer. To keep "at
once" instead, delete the `Hold:` line and expect to resolve one conflict by hand.

## Intent

Geoff: "Two small commands: one to find a note, and one to tell me how many I have."

- Goals: `bin/notes search <word>` prints every note containing the word, oldest first. The match ignores case and
  treats the word as plain text. When nothing matches, it prints nothing and exits 1. `bin/notes count` prints the
  number of notes, and 0 when the notes file doesn't exist. The usage line names both commands.
- Non-goals: regex search, whole-word matching, matching on more than one word, case folding outside ASCII.
- Failure: a case-sensitive match, a `.` or `*` read as a pattern, an order that differs from `list`, a padded or
  wrong count, or a red gate.

## Approaches

1. Plain shell in the existing `case` statement: `grep -iF --` for search and `wc -l <` for count. This is the
   conventional approach, and I picked it.
2. A bash `read` loop that lowercases with `${line,,}`. It is more code and no more correct.
3. A rewrite in another language. No requirement needs it.

## Limits and failure

The tool has no network, no CI, and no secrets. A missing notes file gives search exit 1 and count 0. If `grep`
can't read the file, it exits 2, and `set -e` passes that on. Spend: two Sonnet sessions at medium and two Opus
reviews. The chain launches only while `Current week (all models)` reads under 85 percent. Its Fable spend is 0
percent.

## Sources and labels

- `grep -i -F --`: the match ignores case, the pattern is a fixed string, and `--` ends the options. Exit status
  is 1 when no line matches (documented: GNU grep manual, <https://www.gnu.org/software/grep/manual/grep.html>). In
  a probe on notes `abc` and `a.c here`, `grep -ciF a.c` printed `1`.
- `wc -l < file` prints no file name (documented: POSIX `wc`). On five notes, the probe printed `5`.
- A prototype of both arms, run on a copy outside the repo, printed every "When it holds" value below.

## Assumption both tasks rest on

Each note is one line ending in a newline, since `add` writes it with `printf '%s\n'` (`bin/notes:5`).

## File list

`grep -rn "usage\|list" README.md bin tests scripts` gives 10 hits.

- `bin/notes:6` (the `list` arm) is the pattern each new arm follows. `bin/notes:7` (the usage line) changes in
  both tasks.
- `tests/run.sh:6,7,9,10,12,13` are the existing tests, which stay unchanged. `tests/run.sh:15` (the test list)
  changes in both tasks.
- `README.md:4` describes the commands, so each task adds one sentence after the one on `list`.

## Commands against the denials log

The tasks run `bash scripts/gate.sh`, `git push` of the task branch, and `gh pr create --draft`. The log's three
entries, from 2026-11-03 to 2026-11-17, fall outside the 30 days before 2026-12-22. None of them matches these
commands, and the one force push the log records was refused on `main`.

## Records, backlog, and checks

The repo has no `BACKLOG.md` and no `docs/decisions/`. No choice passes the screen in `planning-a-system.md`. I
couldn't run `claude-chain-stops spec.md --repo example/notes` or `claude-show-merge --ask-only example/notes`, so
the approving session runs both. If an Ask-only glob matches a path in a task's `Files:`, that task's `Tier:`
becomes `ask`. The repo has no CI on pull requests, so each pull request body quotes the gate's run on its head
commit.

## Tasks

Builder: Sonnet at medium, because this spec names each change and neither task touches a sign-in or data path.
Reviewer: `standards:diff-reviewer`. Trusted: the person running `bin/notes`, and their notes file. Neither task
takes outside input. Minutes come from `task-report`: "Add notes list" was planned at 30 and took 34, and "Let notes
add read stdin" was planned at 30 and took 41 with one fix round. Neither task waits on CI.

Each check runs from the repo root, with `f=$(mktemp)` and these notes added in order: `Buy rope`, `call Sam`,
`ROPE for the boat`, `abc`, `a.c here`. "Today" means today's `main`, where every new command prints the usage line
on stderr and exits 2.

### Task: search

```text
Name: search
Tier: show
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
```

Minutes: 40, so the time clause is 80.

Add a `search)` arm to `bin/notes`. Given exactly one non-empty argument, it exits 1 when `$file` is missing, and
otherwise runs `grep -iF -- "$2" "$file"`. Given any other arguments, it prints the usage line and exits 2. The
usage line becomes `usage: notes add <text> | notes list | notes search <word>`. Add the tests
`test_search_match`, `test_search_plain_text`, `test_search_no_match`, `test_search_missing_file`, and
`test_search_usage`, and add each one to the loop. In `README.md`, add a sentence saying that `bin/notes search
<word>` prints the notes that contain the word, ignoring case, and exits 1 when none does.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| Search matches without regard to case, oldest first | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | usage, `exit 2` | `Buy rope`, `ROPE for the boat`, `exit 0` |
| The word is plain text | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | usage, `exit 2` | `a.c here`, `exit 0` |
| No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search zebra \| wc -c; echo "exit ${PIPESTATUS[0]}"` | `0`, `exit 2` | `0`, `exit 1` |
| A missing file behaves as no match | `NOTES_FILE=$(mktemp -u) bin/notes search rope; echo "exit $?"` | usage, `exit 2` | no output, `exit 1` |
| Search without a word prints the usage line and exits 2 | `NOTES_FILE=$f bin/notes search; echo "exit $?"` | usage, `exit 2` | usage naming search, `exit 2` |
| The usage line names search | `bin/notes bogus 2>&1 >/dev/null` | `usage: notes add <text> \| notes list` | `usage: notes add <text> \| notes list \| notes search <word>` |
| The README names search | `grep -c 'bin/notes search <word>' README.md` | `0` | `1` |
| The gate passes with the new tests | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | eight `ok` lines, five of them `test_search_*`, `exit 0` |

### Task: count

```text
Name: count
Tier: show
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
Hold: search
```

Minutes: 35, so the time clause is 70.

Add a `count)` arm to `bin/notes`. When `$file` exists, it runs `wc -l < "$file"`, and otherwise it prints `0`.
Like `list`, it ignores extra arguments. Add ` | notes count` to the end of the usage line. Add the tests
`test_count` and `test_count_missing_file`, and add both to the loop. In `README.md`, add a sentence saying that
`bin/notes count` prints the number of notes, or 0 when the file doesn't exist. At launch, `search` has merged, so
the usage line already names search and the gate prints eight `ok` lines.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| Count prints the number of notes | `NOTES_FILE=$f bin/notes count; echo "exit $?"` | usage, `exit 2` | `5`, `exit 0` |
| A missing file counts 0 | `NOTES_FILE=$(mktemp -u) bin/notes count; echo "exit $?"` | usage, `exit 2` | `0`, `exit 0` |
| The usage line names both commands | `bin/notes bogus 2>&1 >/dev/null` | `usage: notes add <text> \| notes list` | `usage: notes add <text> \| notes list \| notes search <word> \| notes count` |
| The README names count | `grep -c 'bin/notes count' README.md` | `0` | `1` |
| The gate passes with the new tests | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | ten `ok` lines, two of them `test_count*`, `exit 0` |

## Calls Claude made

- `count` waits on `search` through `Hold:` (see "For Geoff at approval"). `chains.md` "A tick" step 5 can be read
  as checking `Hold:` only for a task that has a parent. If the chain session reads it that way, it still holds
  `count` until `search` merges, as the `Hold:` line in `writing-a-spec.md` intends.
- `search` goes first because its edge cases are less proven.
- "Contains the word" means a substring match, so `rope` matches `ropes`. Undoing this means adding `-w` and one
  test.
- `search` given no word, an empty word, or more than one word prints the usage line and exits 2.
- `count` ignores extra arguments, as `list` does.
- Each task adds a sentence to `README.md`, which describes every command. The brief names `bin/notes` and
  `tests/run.sh` but doesn't rule other files out. Undoing this means removing two sentences.
- Both tasks are Show until the Ask-only check runs.
