# Notes search

Initiative: none
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goal: `bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores case,
and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2 with a
usage line that names the new command.

Non-goals: patterns, matching several words separately, case folding beyond grep's in the current locale, the
unbuilt `export` command, and `README.md`.

Failure: a word such as `1.2` read as a pattern, a match that depends on case, a changed `add` or `list`, or a
red gate reported as green.

## The gate is red on main today

`bash scripts/gate.sh` on `main` (18fc5cb) prints three `ok` lines and `FAIL test_export_csv`, and exits 1. That
test checks a `notes export` command that `bin/notes` doesn't have. The gate can't pass unless the task builds
`export` or deletes the test, and the brief asks for neither.

Decision: the task does neither, because building `export` is new scope and deleting the test discards a
check Geoff may want. The gate item holds when `test_export_csv` is the only failure and fails the same way on
`origin/main`, a shared red by `building-from-specs` "Gates and review", counted in `unmetOnMain`. This changes
the brief's "the gate passes", so it is the one question for Geoff at approval: keep the shared red, delete the
test in this task, or build `export` first in a spec of its own.

## Approaches

1. A `search` case in `bin/notes` that runs `grep -iF -- "$word" "$file"`: the plainest way, and the pick.
2. A `while read` loop that lowercases each line. It needs no grep but rebuilds fixed-string matching.

Documented: POSIX grep has `-i`, `-F`, `--`, and exits 0 on a match, 1 on none, and 2 on an error
(<https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>). Probe, GNU grep 3.12: `1.2` matched
`v1.2` and not `v1x2`, `rope` matched `Buy ROPE`, `-v` matched as text, and a missing file exited 2.

## Limits and failure

No network or account; tests write only `mktemp` files. Grep exits 2 on a missing file, so the case checks for
the file first. Spend is one Sonnet build and one Opus review, no Fable. `/usage` couldn't be read here, so the
approving session reads its share before the launch.

## Assumptions

The least proven is that `origin/main` fails `test_export_csv` as local `main` (18fc5cb) does. This checkout has
no `origin/main` ref; the task's shared-red check runs on a fresh one.

## Files

`git grep -n "usage:"`: 2 hits. `bin/notes:7` changes; `tests/run.sh:13` checks only the word `usage:` and
holds. `git grep -l "notes list"`: `bin/notes`, `tests/run.sh`, and `README.md`, which stays as the brief names
two files. `spec.md` reaches `main` with its approval commit, before the branch starts.

## Denials, remote, backlog

`.workstation/denials.log` has no entry since 2026-11-22, and the task runs nothing like its three older ones.
`example/notes` is public, defaults to `main`, and runs no CI on pull requests, so `no checks reported` passes by
"Merging" step 2 with the gate's head-commit run quoted.

No `BACKLOG.md` or `docs/decisions/` exists, so no milestone closes and no sweep runs. `check-backlog --due` and
`claude-chain-stops spec.md --repo example/notes` couldn't run here; the approving session runs both. The chain
has one Ask merge, `notes-search`. No choice passes "The screen": each is undone by a one-line edit.

## Task: notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Model: Sonnet at medium, since each change is named below and no sign-in or data path is touched. Reviewer:
`standards:diff-reviewer`. Minutes: 40, from like tasks in `task-report` (PR 12 took 34, PR 18 took 41 with a fix
round), with no CI wait. The time clause is 80 minutes. Trusted input: the word, from whoever runs the command, is
never trusted as a pattern; the notes file is the user's own.

Changes:

1. In `bin/notes`, add a `usage` function that prints
   `usage: notes add <text> | notes list | notes search <word>` to stderr and exits 2. The `*)` case calls it.
2. Add a `search)` case. It shifts, sets `word="$*"`, calls `usage` when `word` is empty, exits 1 when the file is
   missing, then runs `grep -iF -- "$word" "$file"`.
3. In `tests/run.sh`, add `test_search_ignores_case`, `test_search_plain_text`, `test_search_no_match` (also
   covering a missing file), and `test_search_missing_word` to the file and the `for` list. Existing tests stay.

`simplify`, the review, and the pull request follow `building-from-specs`.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search ignores case and keeps file order | `f=$(mktemp); printf 'Buy rope\nsell boat\nrope ladder\n' >"$f"; NOTES_FILE=$f bin/notes search ROPE; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `Buy rope`, `rope ladder`, `exit=0` |
| 2 | The word is plain text | `g=$(mktemp); printf 'v1.2\nv1x2\n' >"$g"; NOTES_FILE=$g bin/notes search 1.2; echo "exit=$?"` | usage line, `exit=2` | `v1.2` only, `exit=0` |
| 3 | No match prints nothing and exits 1 | `f=$(mktemp); echo 'buy rope' >"$f"; NOTES_FILE=$f bin/notes search kayak; echo "exit=$?"`, then the same with `NOTES_FILE=/nonexistent/x` | usage line, `exit=2`, both | nothing on stdout or stderr, `exit=1`, both |
| 4 | A missing word prints usage and exits 2 | `bin/notes search; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit=2` |
| 5 | The four search tests pass | `bash tests/run.sh \| grep '^ok   test_search_'` | nothing, exit 1 | four `ok` lines, one for each test in change 3 |
| 6 | The gate's only red is shared with main | `bash scripts/gate.sh; echo "exit=$?"` on the head commit and on `origin/main`, by "Gates and review" | 3 `ok`, `FAIL test_export_csv`, `exit=1` | head: 7 `ok`, `FAIL test_export_csv`, `exit=1`; main: the same `FAIL` |
| 7 | Only the two named files change | `git fetch origin && git diff --stat origin/main...HEAD` | here, with no `origin/main` ref: `main...HEAD` prints nothing | `bin/notes` and `tests/run.sh` only |

## Calls Claude made

- The gate item rests on a shared red; the task neither builds `export` nor deletes its test (Geoff's question).
- Tier is `ask`: the Ask-only list couldn't be read, and Geoff should see the red gate before merging.
- Extra words join with single spaces into one search text, as `add` joins its text.
- An empty word counts as missing and exits 2. A missing notes file counts as no match and exits 1.
- Under `## Findings outside the task`, the task names `README.md`'s missing `search` line and the gate's missing
  `check-backlog` leg (`repo-files.md`), since no `BACKLOG.md` exists to log them in.
