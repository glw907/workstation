# Notes search, released as v1.1

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list, and I want it out as v1.1."

The goal is `bin/notes search <word>` and a `v1.1` tag on `origin` that includes it. `add`, `list`, and the
README don't change. The work fails if a search hangs or reads its word as a pattern or an option, if a task
session pushes the tag, or if `v1.1` lands on a commit where the gate fails.

## Design

`search` prints each line of `$NOTES_FILE` that contains the word, in file order, which is oldest first because
`add` appends. The done items give the rest. The usage line becomes
`usage: notes add <text> | notes list | notes search <word>`.

The match is `grep -iF -- "$word" "$file"`, the plainest of three ways: one line, with flags and exit codes
that POSIX defines (documented, <https://pubs.opengroup.org/onlinepubs/9699919799/utilities/grep.html>; on the
fixture, GNU grep 3.12 printed what rows 1, 2, 3, and 5 ask for). A bash loop over lowercased lines is more code
to test, and `awk` adds nothing.

## When it goes wrong

- On a missing notes file grep prints an error and exits 2, so the command tests for the file first (row 6).
- Without `--`, grep takes `-v` as an option and waits on stdin. A scratch copy built that way ran until
  `timeout` stopped it, exit 124 (row 3).

## Files

`git grep -nI -e usage -e 'notes list' -e test_ -- ':!brief.md'` gives 10 hits.

- `bin/notes:7`, the usage line: changes, and the `search` case joins it.
- `tests/run.sh:15`, the loop: changes. It runs only the tests it names, so each new name is added.
- `tests/run.sh`, 7 other hits: stay. `test_usage` reads only the usage line's first word.
- `README.md:4`: dismissed (call 4).

## Denials

Two of the log's three entries since 2026-11-04 shape the work. `git push origin v1.0` was refused on
2026-11-20: "a task session may not push a tag; the session the owner talks to pushes it". The push therefore
sits under "The release", outside the task. `rm -rf ~/.notes.bak` was refused on 2026-11-09, so each test keeps
its notes in a `mktemp` file through `NOTES_FILE`. The task's own commands match no entry.

## Tasks

Stops: `notes-search`, Geoff's merge, which no task waits on. The release follows it in the same sitting.

### Add the search command

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

The task adds the `search` case and the new usage line to `bin/notes`, and the seven tests of row 9 to
`tests/run.sh`, which the gate runs. The tests assert rows 1 to 8, and `test_search_usage` holds rows 7 and 8
against the whole usage line. It builds on Sonnet at medium, `standards:diff-reviewer` reads it, and it takes
no outside input. It launches outside a chain. It is planned at 40 minutes, so its time clause is 80:
`task-report --since 2026-11-01` shows "Add notes list" at 34 and "Let notes add read stdin" at 41, and the
repo runs no CI on pull requests. Its worktree starts from `origin`, so the approval commit of this file is
pushed before the launch.

Each command runs from the repo root after this fixture. On 2026-12-04, rows 1 to 8 each printed
`usage: notes add <text> | notes list` and `exit 2`, and row 9 three `ok` lines and `exit 0`. A scratch copy of
the design printed each "Holds" cell.

```bash
f=$(mktemp); printf '%s\n' 'buy rope' 'call Ann' 'Rope is 30 m' 'abc' 'a.c' 'use -v here' > "$f"
```

| # | Claim | Command | Holds |
| --- | --- | --- | --- |
| 1 | A search ignores case and prints oldest first. | `NOTES_FILE=$f bin/notes search ROPE; echo "exit $?"` | `buy rope`, `Rope is 30 m`, `exit 0` |
| 2 | The word is plain text. | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | `a.c`, `exit 0` |
| 3 | A word that starts with a dash is text. | `NOTES_FILE=$f timeout 5 bin/notes search -v; echo "exit $?"` | `use -v here`, `exit 0` |
| 4 | Several arguments search as one phrase. | `NOTES_FILE=$f bin/notes search buy rope; echo "exit $?"` | `buy rope`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra 2>&1; echo "exit $?"` | `exit 1` |
| 6 | A missing notes file is no match. | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo "exit $?"` | `exit 1` |
| 7 | A missing word prints the usage line on stderr and exits 2. | `bin/notes search 2>&1 >/dev/null; echo "exit $?"` | the new usage line, `exit 2` |
| 8 | An empty word counts as missing. | `bin/notes search "" 2>&1 >/dev/null; echo "exit $?"` | the new usage line, `exit 2` |
| 9 | The gate runs the old tests and seven new ones. | `bash scripts/gate.sh; echo "exit $?"` | The three `ok` lines of today, then `ok` lines for `test_search_ignores_case`, `test_search_plain_text`, `test_search_dash_word`, `test_search_phrase`, `test_search_no_match`, `test_search_no_file`, and `test_search_usage`, no `FAIL`, `exit 0` |

## The release

The session Geoff is talking to runs the release after the merge, and the task's goal names no part of it. A
tag on `origin` is never moved, deleted, or forced.

1. Its merge question ("Merging") says that merging is followed by pushing `v1.1` to the public repo
   `example/notes`, and that a published tag isn't taken back. His "Merge" approves both.
2. After "Merging" step 5, in the main checkout, it runs these in order. Each comment gives what the output
   must hold. At the first that differs, it stops and shows Geoff the output.

   ```bash
   git rev-parse HEAD origin/main             # one hash, twice
   git log -1 --format='%H %s'                # that hash, and a subject that names the pull request
   git ls-remote --tags origin v1.1           # nothing
   bash scripts/gate.sh; echo "exit $?"       # ten ok lines, no FAIL, exit 0
   git tag -a v1.1 -m "notes v1.1: add search" HEAD
   git push origin v1.1                       # * [new tag]  v1.1 -> v1.1
   git ls-remote origin 'refs/tags/v1.1^{}'   # that hash
   ```

3. It reports the release with the last command's output.

These ran in Claude Code on 2026-12-04 against a scratch bare clone and printed as noted, with today's three
`ok` lines. They have not run against `origin`, because the push is the release, so whether that session's
rules allow the push is unproven.

## Records

The repo has no `BACKLOG.md`, `docs/decisions/`, or `docs/STATUS.md` (`ls`), so there is no milestone, sweep, or
record. One task carries the work, so no assumption is shared. The session that wrote this could reach no
workstation tool, so the launch checks test the start conditions.

## Calls Claude made

1. "Contains" is a substring match, so `rope` finds `ropes`.
2. Rows 4, 6, and 8 are Claude's readings. Arguments join as `add` joins its text, and `list` prints nothing
   for a missing file. Reversing one takes a line and a test.
3. The tier is ask, because the brief has Geoff approve the pull request.
4. The brief names two files, so the README stays and v1.1 ships with one that names only `add` and `list`.
   Geoff can ask for a direct change before he answers "Merge".
5. The tag is annotated (documented, `man git-tag`: "Annotated tags are meant for release"), sits on the merge
   commit, and is pushed only after the gate passes there. One "Merge" covers the push because the question
   names it.
6. The repo has no `.github/` folder, so the tag is the whole release.
7. The screen passed no choice: each is undone by one commit, and the exit codes are Geoff's.
