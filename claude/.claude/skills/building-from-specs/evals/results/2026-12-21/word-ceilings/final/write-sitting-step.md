# Notes search, released as v1.1

Initiative: none
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list, and I want it out as v1.1."

- Goals: `bin/notes search <word>` prints every note holding the word, oldest first, ignoring case, with the word
  as plain text. No match prints nothing and exits 1. A missing word exits 2 with a usage line naming `search`.
  After Geoff approves the pull request, tag `v1.1` is on `origin` at the merge commit.
- Non-goals: patterns, phrases, other commands, `README.md`, and a GitHub Release page.
- Failure: a dot or leading dash in the word acts as a pattern or flag, a case variant is missed, a new test never
  runs, or `v1.1` lands on a commit whose gate didn't pass.

## Approach

Picked, the plainest: a `search)` arm running `grep -iF`. Passed over: a bash loop on `${line,,}`, and `awk` with
`index(tolower())`, which each rebuild `grep -F`.

## When it goes wrong, and limits

- `grep` exits 2 on a missing file, so the arm exits 1 before `grep` runs.
- `--` stops a word such as `-v` reading as a flag.
- `tests/run.sh:15` runs only the names on its `for t in` line, so a test left off it never runs. Item 7 counts
  the `ok` lines.
- Non-ASCII case folding follows the locale, untested.
- A tag pushed to this public repo is public at once, so the tag step checks first.
- The time clause is 80 minutes. Spend is unread, since `claude -p "/usage"` is unreachable here, and the start
  prompt's 85 percent ceiling holds. Fable spend is none.

## Sources and labels

- `grep --help` (GNU grep 3.12): `-F` "PATTERNS are strings", `-i` "ignore case distinctions". Documented.
- `git ls-remote -h`: `--exit-code` "exit with exit code 2 if no matching refs are found". Documented, and
  rehearsed below.
- The tag push as the release is Geoff's design. The repo has no `.github/` (`ls .github`: "No such file or
  directory"), so the push makes the tag and its archives, nothing more. Assembled from documented pieces, and the
  least-proven assumption.

## Files

| Search (`git grep -nE`, skipping `brief.md`, `CLAUDE.md`, `.claude/`) | Hits | Disposition |
| --- | --- | --- |
| `usage` | 4 | `bin/notes:7` and `tests/run.sh:15` change; `tests/run.sh:12,13` stay, since `test_usage` still holds |
| `list\)` | 3 | `bin/notes:6` gains a neighbor arm; `tests/run.sh:7,10` stay |
| `NOTES_FILE` | 4 | `bin/notes:3` is read by the new arm; `tests/run.sh:7,10` stay; `README.md:3` dismissed, as the brief names two files |
| `search` | 0 | none |
| `v1\.` | 0 | none |

## Denials, backlog, records, and stops

- The denials log has no entry since 2026-11-22. The entry of 2026-11-20 refused `git push origin v1.0` from a
  task session ("the session the owner talks to pushes it"), so the task pushes no tag.
- No `BACKLOG.md` exists, so no milestone closes and the scoped sweep reads nothing. `check-backlog --due`,
  `claude-chain-stops`, and the two reads of "Before approval" haven't run here. By hand, the one Ask stop is
  `notes-search`, with nothing waiting on it.
- No `docs/decisions/` exists, and the screen passed no choice: the exit codes follow `grep`, fixed strings are
  Geoff's call, and `v1.0` set the tag convention.

## Task: notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Built on Sonnet at medium, since the spec names each change and nothing touches sign-in or data. Reviewed by
`standards:diff-reviewer`. It takes no outside input. Minutes: 40, from #12 (34) and #18 (41), with no CI wait.

1. In `bin/notes`, one function prints `usage: notes add <text> | notes list | notes search <word>` to stderr and
   exits 2. A `search)` arm calls it unless exactly one non-empty argument follows `search`, exits 1 when the file
   is missing, and otherwise runs `grep -iF -- "$2" "$file"`.
2. In `tests/run.sh`, add `test_search_ignores_case`, `test_search_plain_text`, `test_search_no_match`, and
   `test_search_missing_word`, each on the `for t in` line.
3. The gate, review, and pull request follow `building-from-specs`. With no CI on pull requests, the body quotes
   the gate's run on the head commit ("Merging" step 2).

Fixture: `f=$(mktemp); printf 'Buy rope\nfix sail\nROPE is 3.5m\na.c\nabc\n-v flag\n' >"$f"`. Items 1 to 6 were
probed on 2026-12-22 against a scratch copy of step 1.

| # | Claim | Command, from the repo root | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Matches ignore case, oldest first | `NOTES_FILE=$f bin/notes search rope; echo $?` | `usage: notes add <text> \| notes list`, `2` | `Buy rope`, `ROPE is 3.5m`, `0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search a.c; echo $?` | old usage line, `2` | `a.c`, `0` |
| 3 | A leading dash is text | `NOTES_FILE=$f bin/notes search -v; echo $?` | old usage line, `2` | `-v flag`, `0` |
| 4 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search anchor; echo $?` | old usage line, `2` | `1` |
| 5 | A missing notes file is no match | `g=$(mktemp); rm "$g"; NOTES_FILE=$g bin/notes search rope; echo $?` | old usage line, `2` | `1` |
| 6 | A missing, empty, or second word exits 2 with the new usage line | `bin/notes search 2>&1; echo $?`, then `bin/notes search '' 2>&1; echo $?`, then `bin/notes search buy rope 2>&1; echo $?` | old usage line, `2`, three times | `usage: notes add <text> \| notes list \| notes search <word>`, `2`, three times |
| 7 | The gate passes with the four new tests | `bash scripts/gate.sh; echo $?` | 3 `ok` lines, no `test_search_`, `0` | 7 `ok` lines, the four `test_search_` names among them, `0` |
| 8 | Only the two files change | `git diff --name-only origin/main...HEAD` | an error here, since this checkout never fetched `origin` | `bin/notes`, `tests/run.sh` |
| 9 | The pull request quotes the gate on its head commit | `gh pr view --json body --jq .body` | no pull request | item 7's output beside the head commit's sha |

## After the merge: tag v1.1

The session Geoff is talking to runs these in the main checkout after "Merging" step 4 and before "Closeout",
without asking again, since his "Merge" is the approval the design names. A failed check stops the steps, and the
session tells him what it printed. It never moves or deletes a pushed tag.

1. `git fetch origin`, then `git log -1 --format=%s origin/main` prints `Merge pull request #<n>` with this pull
   request's number.
2. `git ls-remote --exit-code --tags origin v1.1` exits 2: no such tag yet.
3. `git tag -a v1.1 -m "notes 1.1: search" origin/main`, then `git push origin v1.1`.
4. `git ls-remote --tags origin v1.1` prints one `refs/tags/v1.1` line, and `git rev-parse 'v1.1^{commit}'`
   equals `git rev-parse origin/main`.

Rehearsed on 2026-12-22 against a scratch bare clone, never `example/notes`: step 2 exited 2, the push exited 0,
step 4 printed the line, and `git cat-file -t v1.1` printed `tag`.

## Calls Claude made

- The tag push runs in Geoff's session after the merge, by the brief's "your session" and the 2026-11-20 denial.
- `search` takes exactly one non-empty word: rejecting extras is cheaper to reverse than joining them as `add`
  does, since loosening breaks no caller.
- A missing notes file exits 1 silently, as `list` is silent.
- `README.md` stays, per the brief's two files.
- The tag is annotated, on the merge commit, with no `gh release create`, since the design names no Release page.
- `Tier: ask`: the repo has no Ask-only list, and Geoff approves before the release.
