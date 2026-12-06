# Notes search

Status: proposed

One task for `example/notes`, from the settled design in `brief.md`.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is the brief's six settled points, unchanged. Non-goals: patterns, whole-word matching, flags, and
test discovery in `tests/run.sh`.

The work fails if the word is ever read as a pattern or an option, if a search test exists but never runs, if a
test touches the real `~/.notes`, or if `add` or `list` behave differently.

## Calls Claude made

Calls 1 to 5 decide cases the brief is silent on, and Geoff can change any at approval.

1. A missing notes file prints nothing and exits 1, since no file means no notes.
2. An empty word (`search ''`) counts as missing, since an empty text would match every note. A text of only
   spaces is still text.
3. Several words (`search buy rope`) join with single spaces into one text, as `add` joins its words. The
   alternative passed over treats extra words as a usage error, and reversing changes one line and one test.
4. "Contains the word" means contains the text, so `search rop` finds "Buy rope".
5. A word that starts with a dash (`search -v`) is text, never an option.
6. `README.md` stays out because the brief settles the files, so it will not mention `search`. "Add the
   README" at approval adds one sentence and one done item.
7. The usage line reads `usage: notes add <text> | notes list | notes search <word>`.
8. The tier is Ask, because `claude-show-merge` was not on the path here and the Ask-only list went unread.
   Geoff's session can read it at approval.
9. The task builds on Sonnet at medium (`SKILL.md` "Models"), since the spec names each change and search only
   reads the notes file.
10. Three limits stay as `grep` gives them, untested: an unreadable notes file exits 2 with grep's message,
    letters outside ASCII fold case by the locale, and a word holding a line break is read as two texts.

## Approach

| Option | Trade-off |
| --- | --- |
| `grep -i -F -e "$word" -- "$file"` | The plainest. Exit codes 0 and 1 are the brief's. A missing file exits 2, the usage code, so the arm checks for the file first. |
| A bash loop that compares `${line,,}` | No outside command, but more code, and `${var,,}` needs bash 4. |

The pick is `grep`, labeled documented. `man grep` (GNU grep 3.12) says `-F` reads patterns "as fixed strings,
not regular expressions", and "the exit status is 0 if a line is selected, 1 if no lines were selected, and 2 if
an error occurred". A scratch copy of
`bin/notes` with this arm printed every "When it holds" value in rows 1 to 9.

## Limits, files, and refusals

The time clause is 80 minutes. The spend is one Sonnet build and one Opus review, with nothing on Fable. Its
share of the weekly limit is unread, because `claude -p "/usage"` can't run in this sandbox, so the launching
session reads it.

`git grep -n -e 'usage' -e 'notes list' -e 'notes add' -e 'bin/notes' -- . ':!brief.md'` prints 8 hits in 3
files. `bin/notes:7`, the usage line, changes. `tests/run.sh:15`, the `for` list, changes. `tests/run.sh:7`,
`:10`, `:12`, and `:13` stay, since `test_usage` checks only the usage line's first word. `README.md:3` and `:4`
are dismissed by call 6.

`.workstation/denials.log` holds 2 refusals in the 30 days to 2026-12-05: `rm -rf ~/.notes.bak` and a WebFetch
to an unknown host. The task runs neither. Its commands are `bash scripts/gate.sh` and `bin/notes` with
`NOTES_FILE` on a `mktemp` file, and no test removes a folder or touches a path under `~`.

## Records

The repo has no `docs/decisions/`, `BACKLOG.md`, or `docs/STATUS.md`, so no record binds this work, no milestone
closes, and no sweep runs. The screen of `references/planning-a-system.md` took three choices: `grep`, the exit
codes, and joining the words. None meets a test, so no record is proposed. One task, so no assumption spans
tasks. Probes sit here, with no research file.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

In `bin/notes`, the usage text becomes call 7's line wherever the tool prints it. A new `search` arm joins its
arguments with single spaces. It checks the joined text first, and an empty one prints the usage line to stderr
and exits 2. It checks the notes file next, and a missing one exits 1. Otherwise it runs the picked `grep` and
exits with its status.

In `tests/run.sh`, each of rows 1 to 8 gets one function named `test_search_*`. Each seeds the goal's six notes
into its own `mktemp` file, reaches it through `NOTES_FILE`, and asserts what its row prints and its exit code.
The usage line arrives on stderr, and rows 5 and 6 leave stderr empty. Row 6's test points `NOTES_FILE` at a path
that doesn't exist. Each name joins the `for` list on line 15, which is written by hand, so a test left off it
never runs.

- Reviewer: `standards:diff-reviewer`, with no sign-in, data, or rendered UI.
- Minutes: 40. `task-report --since 2026-11-01` gives the like tasks 34 minutes ("Add notes list") and 41 ("Let
  notes add read stdin"). The repo runs no CI on pull requests (`.workstation/remote.txt`), so no wait is added,
  and the body quotes the gate's run on the head commit (`SKILL.md` "Merging", step 2).
- Outside input: none reaches the session.

#### Goal

Each command runs from the repo root after this setup:

```bash
export NOTES_FILE="$(mktemp)"
printf '%s\n' 'Buy rope' 'call Sam' 'a.c' 'abc' 'ROPE: 30 m' 'use -v' > "$NOTES_FILE"
```

Today, 2026-12-05, rows 1 to 9 each print `usage: notes add <text> | notes list` and `exit 2`, row 10 prints
3 `ok` lines and `exit 0`, and row 11 prints `0`.

| # | Claim | Command | When it holds |
| --- | --- | --- | --- |
| 1 | Search prints each note that contains the text, oldest first, in any case. | `bin/notes search rop; echo "exit $?"` | `Buy rope`, `ROPE: 30 m`, `exit 0` |
| 2 | The word is plain text, never a pattern. | `bin/notes search a.c; echo "exit $?"` | `a.c`, `exit 0` |
| 3 | A word that starts with a dash is text. | `bin/notes search -v; echo "exit $?"` | `use -v`, `exit 0` |
| 4 | Several words join into one text. | `bin/notes search buy rope; echo "exit $?"` | `Buy rope`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `bin/notes search zebra; echo "exit $?"` | `exit 1` and nothing else |
| 6 | A missing notes file prints nothing and exits 1. | `NOTES_FILE=/nonexistent/notes bin/notes search rope; echo "exit $?"` | `exit 1` and nothing else |
| 7 | A missing word exits 2 with the usage line, which names `search`. | `bin/notes search; echo "exit $?"` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 8 | An empty word counts as missing. | `bin/notes search ''; echo "exit $?"` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 9 | An unknown command prints the same usage line. | `bin/notes bogus; echo "exit $?"` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 10 | Run after the branch's last commit, with no `NOTES_FILE` and an empty home, the gate passes and runs one search test for each of rows 1 to 8. | `env -u NOTES_FILE HOME="$(mktemp -d)" bash scripts/gate.sh; echo "exit $?"` | 11 `ok` lines, 8 of them `ok   test_search_*`, no `FAIL` line, `exit 0` |
| 11 | Every search test that is defined is one of those 8. | `grep -c '^test_search_' tests/run.sh` | `8` |
