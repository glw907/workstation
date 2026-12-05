# Notes search

Status: proposed

Geoff asked for this: "I want to find a note without scrolling through the whole list." The spec adds
`bin/notes search <word>`, from the settled design in `brief.md`.

The non-goals are patterns, flags, any change to `add` or `list`, and any work on the project's site beyond
regenerating `docs/usage.txt`. The work fails if a search reads the word as a pattern or an option, if no match
prints anything or exits 0, or if `docs/usage.txt` stops matching the usage line that `bin/notes` prints.

## What search does

Geoff settled these points.

- `bin/notes search <word>` prints each note that contains the word, oldest first, and exits 0. A note is one
  line of `$NOTES_FILE`.
- The match ignores case. The word is plain text, never a pattern.
- No match prints nothing and exits 1.
- A missing word prints the usage line on stderr and exits 2. The usage line names the new command.

## Approach

The pick is `grep -iF -e "$word" -- "$file"` in a new `search` branch. It is the plainest way, and its exit
statuses for a match and for no match are the ones Geoff asked for. A Bash loop over lowercased lines and `awk`
with `index` were passed over: each is longer and tracks the status itself.

The `grep` flags are documented. The GNU grep 3.12 manual here says `-F` will "Interpret PATTERNS as fixed
strings, not regular expressions", `-i` will "Ignore case distinctions", and "the exit status is 0 if a line is
selected, 1 if no lines were selected". `-e` and `--` keep a word that starts with a dash from being read as an
option. A prototype in a scratch copy printed the "When it holds" column of items 1 to 9.

The usage line stays one `echo "usage: ..."` line in `bin/notes`, which a search with no word reuses.
`scripts/gen-usage.sh` copies every line of that shape into `docs/usage.txt`: in a probe, a second such line
made it write two lines, and the gate still passed. `docs/usage.txt` changes only by running the script.

No choice passes `planning-a-system.md` "The screen", since one commit to `bin/notes` undoes each. With one
task, no assumption is shared between tasks.

## When it goes wrong

A missing notes file exits 1 on a `[ -f "$file" ]` test before `grep` runs. A notes file that can't be read
lets `grep`'s message and status through. The task adds no limit.

`.workstation/remote.txt` says "The repo runs no CI on pull requests", so the pull request body quotes item
11's run, as `building-from-specs` "Merging" step 2 asks.

## Files

Both searches leave out `spec.md`. `git grep -n -i usage` gives 11 hits. Three change: `bin/notes:7`,
`docs/usage.txt:1`, and `tests/run.sh:15`. That last line is the runner's list of test names, and each new test
joins it. The rest stay: `README.md:10` is still true, `brief.md:9,14,15` is the design note,
`scripts/gen-usage.sh:2,5` already copies the new line, and `tests/run.sh:12-13` checks only the line's first
word.

`git grep -n 'notes list\|notes add'` gives 6 hits. `README.md:3-4` changes: its paragraph on the commands gains
a sentence on `search`. The other four are counted above or are tests that stay unchanged.

## Commands and the denials log

The task runs `bash scripts/gate.sh`, `bash scripts/gen-usage.sh`, `bin/notes`, `mktemp`, `git`, and `gh`. The
log's last 30 days hold two refusals, a recursive delete outside the working folder and a web fetch, and no task
command matches either. To keep it so, every run of `bin/notes` sets `NOTES_FILE` to a `mktemp` path, and no
test removes anything with `rm -r`.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/usage.txt`, `README.md`
Parent: none

Sonnet at medium builds the task, and `standards:diff-reviewer` reads it. It takes no outside input, so nobody
is trusted. The README sentence follows `~/.claude/docs/voice/written-for-people.md`.

The plan is 40 minutes. `.workstation/task-report.txt` measures the two like tasks at 34 minutes (#12) and 41
minutes (#18), and the repo has no CI to wait on. The goal's time clause is "or stop after 80 minutes". The
task launches outside a chain, once the approved spec is on `origin/main`, where its worktree starts.

The goal is the eleven items below. The old usage line is `usage: notes add <text> | notes list`. The new one
is `usage: notes add <text> | notes list | notes search <word>`. Items 1 to 8 run after this fixture, in the
same Bash call, because a Bash call keeps no variables:

```bash
export NOTES_FILE=$(mktemp)
printf '%s\n' 'buy rope' 'call Ann' 'Rope bag' 'use -v flag' > "$NOTES_FILE"
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints the matching notes, oldest first, ignoring case. | `bin/notes search rope; echo "exit $?"` | The old usage line, `exit 2` | `buy rope`, `Rope bag`, `exit 0` |
| 2 | The word is plain text, never a pattern. | `out=$(bin/notes search 'r.pe' 2>&1); echo "[$out] exit $?"` | The old usage line in brackets, `exit 2` | `[] exit 1` |
| 3 | A word that starts with a dash is text, never an option. | `bin/notes search -v; echo "exit $?"` | The old usage line, `exit 2` | `use -v flag`, `exit 0` |
| 4 | No match prints nothing and exits 1. | `out=$(bin/notes search zebra 2>&1); echo "[$out] exit $?"` | The old usage line in brackets, `exit 2` | `[] exit 1` |
| 5 | A missing word prints the new usage line and exits 2. | `bin/notes search; echo "exit $?"` | The old usage line, `exit 2` | The new usage line, `exit 2` |
| 6 | An empty word counts as missing. | `bin/notes search ''; echo "exit $?"` | The old usage line, `exit 2` | The new usage line, `exit 2` |
| 7 | A missing notes file is no match. | `out=$(NOTES_FILE="$NOTES_FILE.none" bin/notes search rope 2>&1); echo "[$out] exit $?"` | The old usage line in brackets, `exit 2` | `[] exit 1` |
| 8 | Several words search as one text. | `bin/notes search buy rope; echo "exit $?"` | The old usage line, `exit 2` | `buy rope`, `exit 0` |
| 9 | `docs/usage.txt` is the script's output, committed, and one line. | `bash scripts/gen-usage.sh && git status --porcelain docs/usage.txt; cat docs/usage.txt` | The old usage line and nothing else | The new usage line and nothing else |
| 10 | The README describes `search`. | `grep -c 'notes search' README.md` | `0` | `1` or more |
| 11 | The gate passes on the head commit. `tests/run.sh` holds `test_search_match`, `test_search_plain_text`, `test_search_dash_word`, `test_search_no_match`, `test_search_missing_word`, `test_search_empty_word`, `test_search_missing_file`, and `test_search_phrase` for items 1 to 8, and `test_usage_doc`, which fails unless the stderr of `bin/notes bogus` equals the content of `docs/usage.txt`. | `git diff HEAD --stat; git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | No diff output, `e79209b990777e668194214f2ac77dae8251e72d` on `main` as written, three `ok` lines, `exit 0` | No diff output, the branch's head commit, 12 `ok` lines that include the nine named tests, no `FAIL` line, `exit 0` |

## Calls Claude made

Geoff can strike any of these at approval.

1. The new usage line's wording.
2. The match is on any part of a note, so `rope` finds `ropes`.
3. An empty word counts as missing, since `grep -F ''` would print every note.
4. Several words search as one text, joined by spaces, as `add` joins its words.
5. A missing notes file is no match, as `list` prints nothing for one.
6. The file list grows past the brief's two files. This call alone widens what Geoff settled, so it is the one
   to rule on at approval. `docs/usage.txt` is regenerated, since the site's help page is built from it. The
   README gains a sentence on `search`, and striking that drops item 10.
7. `test_usage_doc` joins the gate, so the two copies of the usage line can't drift.
8. The tier is Ask, because `claude-show-merge --ask-only` couldn't run here to print the repo's Ask-only list.
9. Sonnet builds the task, because search only reads the notes file, which Claude read as no data path.
10. The repo tracks no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone and ran no sweep.
11. `claude-sessions` couldn't run here, so the launch checks test the start against the day's live sessions.
