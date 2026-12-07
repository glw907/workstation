# Spec: notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goal: `bin/notes search <word>` prints every note that contains the word, oldest first, ignoring case, with the
word taken as plain text. No match prints nothing and exits 1. A missing word exits 2 with a usage line that names
the new command. The design is settled in `brief.md`.

Non-goals: patterns, whole-word matching, ranking, highlighting, case folding beyond what the locale gives, and any
file other than `bin/notes` and `tests/run.sh`.

The work fails if a word with a regex character matches as a pattern, if a missing notes file reads as a usage
error, or if a test writes to the real `~/.notes`.

## Approaches

- **`grep -Fi -- "$word" "$file"` in a new `case` arm (pick).** This is the plainest. grep prints lines in file
  order and exits 1 on no match, the contract the brief asks for.
- A bash `while read` loop comparing `${line,,}` with `${word,,}`. It needs no child process, but it rewrites
  substring matching by hand.
- `awk` with `index(tolower($0), tolower(w))`: a second language for one line.

## Edges the brief leaves open, decided

Each one was probed on 2026-12-06 with grep on this host.

| Edge | Probe | Decision |
| --- | --- | --- |
| Notes file doesn't exist | `grep -Fi -- rope /nonexistent/x` exits 2 with `No such file or directory` | Print nothing and exit 1, as no match. `list` already treats a missing file as empty. Without a check, it would collide with the usage exit 2. |
| Empty word, `search ''` | `grep -Fi -- ''` matched all 6 lines of the fixture | Treat it as a missing word: usage line, exit 2. |
| Word starting with `-` | `grep -Fi -- -n` printed `-n flag`, exit 0 | Pass `--` before the word, so `-n` is text and never a flag. |
| More than one word | none | Join the arguments with spaces, as `add` does with `"$*"`, and search for the phrase. |
| Contains, not whole word | none | Substring: `rope` matches `ropes`. This reads "contains" plainly. |
| Non-ASCII case | `Été` matched `été` under `en_US.UTF-8`, not under `LC_ALL=C` | Folding follows the caller's locale. Tests use ASCII only. |
| Unreadable notes file | none | grep's own message and exit 2 pass through. No new exit code. |

## Limits and failure

No service, CI, or network is involved. `.workstation/remote.txt` says `example/notes` runs no CI on pull requests,
so the gate's run on the branch's last commit is the only full run, and the pull request body quotes it. Spend: one Sonnet build of about 40
minutes and one Opus review. This session can't read `/usage`, so the launching session reads it before launch
against the 85 percent ceiling (`references/chains.md` "A tick" step 5).

## Sources

- `grep -F` (fixed strings), `-i`, `--`, and exit status 0/1/2: GNU grep manual, "Invocation" and "Exit
  Status" (<https://www.gnu.org/software/grep/manual/grep.html>). Documented, and confirmed by the probes above.

## Assumptions

One task, so no shared assumptions.

## Files

`git grep -n usage` (4 hits) and `git grep -n 'notes list'` (4 hits), `brief.md` excluded:

- `bin/notes:7`: the usage line. It changes.
- `tests/run.sh:12,13,15`: `test_usage` and the loop's test list. The list changes, and `test_usage` still passes,
  since it checks only the first word, `usage:`.
- `tests/run.sh:7,10`: existing tests, untouched.
- `README.md:4`: describes `add` and `list` only. The brief keeps the README out of this work, so the README won't
  mention `search` after the merge. Call 4 covers it.

## Denials log

The 30-day window starts 2026-11-06 and holds two refusals: `rm -rf ~/.notes.bak` (recursive delete outside the
working folder) and a WebFetch to an unknown host. The 2026-11-03 force push is older. The task runs `bash
scripts/gate.sh`, `git commit`, `git push origin <its branch>`, and `gh pr create`/`gh pr edit`, and none of them
matches. Tests make files with `mktemp`, remove them with `rm -f`, and never use `rm -r`. Goal item 9 cleans up
with `rmdir`.

## Backlog and records

The repo has no `BACKLOG.md`, no milestone, no `docs/decisions/`, and no `docs/STATUS.md`. `check-backlog --due`
printed nothing and exited 0. None of the spec's choices passes the screen in `planning-a-system.md`. It is one
local script with no interface others build on.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Builder: Sonnet at medium. The spec names each change, and no sign-in or data path is touched. Reviewer:
`standards:diff-reviewer`. Minutes: 40. Like tasks in `task-report` ran 34 (`Add notes list`, plan 30) and 41
(`Let notes add read stdin`, plan 30), and nothing adds a wait. Time clause: 80 minutes. Trusted input: the word
comes from the local user's own command line, and the notes file is theirs. The word is still treated as text,
never code.

Changes:

1. `bin/notes`: one usage line, `usage: notes add <text> | notes list | notes search <word>`, used by the `*` arm
   and the new arm.
2. `bin/notes`: a `search)` arm that sets `word="$*"` after `shift`, prints usage and exits 2 on an empty word,
   exits 1 when the file is missing, and otherwise runs `grep -Fi -- "$word" "$file"`.
3. `tests/run.sh`: one `test_search_*` function for each of items 1 to 7, each on its own `mktemp` file through
   `NOTES_FILE`, and each added to the `for` list.

Setup for items 1 to 5: `f=$(mktemp); printf 'Buy rope\ncall mom\nROPE knots\na.c\nabc\n-n flag\n' > "$f"`

| # | Claim | Command | Today | Done |
| --- | --- | --- | --- | --- |
| 1 | Matches ignore case and come oldest first | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | `usage: notes add <text> \| notes list` on stderr, `exit 2` | `Buy rope`, `ROPE knots`, `exit 0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | usage, `exit 2` | `a.c` only, `exit 0` |
| 3 | A word starting with `-` is text | `NOTES_FILE=$f bin/notes search -n; echo "exit $?"` | usage, `exit 2` | `-n flag`, `exit 0` |
| 4 | Several words are one phrase | `NOTES_FILE=$f bin/notes search buy rope; echo "exit $?"` | usage, `exit 2` | `Buy rope`, `exit 0` |
| 5 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search zzz 2>&1; echo "exit $?"` | usage, `exit 2` | `exit 1` only |
| 6 | A missing notes file is no match | `NOTES_FILE=/nonexistent/x bin/notes search rope 2>&1; echo "exit $?"` | usage, `exit 2` | `exit 1` only |
| 7 | A missing or empty word exits 2 with a usage line naming search | `bin/notes search; echo "exit $?"; bin/notes search ''; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2`, twice |
| 8 | The gate passes with a test for each of items 1 to 7 | `bash scripts/gate.sh; echo "exit $?"` | 3 `ok` lines, `exit 0` | 10 or more `ok` lines, no `FAIL`, `exit 0` |
| 9 | Tests write nothing under `$HOME` | `h=$(mktemp -d); HOME=$h bash scripts/gate.sh; rmdir "$h" && echo clean` | 3 `ok` lines, `clean` | every line `ok`, `clean` |
| 10 | The new tests fail on today's script | `git show main:bin/notes > "$TMPDIR/old"; cp bin/notes "$TMPDIR/new"; cp "$TMPDIR/old" bin/notes; bash scripts/gate.sh; cp "$TMPDIR/new" bin/notes; git status --short` | not applicable | one `FAIL` for each new test, then nothing from `git status` |

## Calls Claude made

1. The edges table above: missing file exits 1, empty word exits 2, `--` before the word, arguments joined into
   one phrase, substring match, locale case folding, grep's exit 2 left as is for an unreadable file.
2. `Tier: ask`. `claude-show-merge --ask-only example/notes` isn't reachable here, so no Show tier rests on an
   unread list. The session that takes Geoff's approval can run it and offer `show` if neither file is on the list.
3. Minutes are 40, from `task-report` (34 and 41 for like tasks), not from the outline.
4. The README stays untouched, as the brief says, and will lack `search` after the merge. A one-line README change
   is a direct change Geoff can ask for after the merge.
5. No backlog sweep, since the repo has no backlog. No decision record, since nothing passes the screen.
