# Spec: notes search

Status: proposed

From `brief.md`, written 2026-12-05 against `main` at `e3473df`.

## Two things the brief rests on that this checkout lacks

**`notes export` isn't in the repo.** The brief says a match prints "in the format `notes export` uses".
`git grep -c -i export` hits only `brief.md`, `main` is the only local branch, and `origin` can't be reached
from here. Decided: `search` prints each matching note as its stored line, and a decision record holds
`export` to that format. If `export` should print something else, say so at approval.

**Pull request 18's work isn't here either.** `task-report` lists "Let notes add read stdin", yet
`printf 'x\n' | NOTES_FILE=$g bin/notes add` stores an empty line. It is unmerged, or this checkout is behind
`origin`, and its title points at the `case` block and test list this task edits. Decided: this task launches
once pull request 18 has merged or closed, the main checkout is pulled, and this spec's approval is pushed.
If `git grep -c export -- bin/notes` then finds a hit, this spec is stale and nothing launches. Line numbers
and the Today column come from `e3473df`.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Non-goals: building `export`, patterns, whole-word matching, a README change, changes to `add` or `list`. The
work fails if a word is read as a pattern or an option, or if a search test is left out of the runner's list.

## Behavior

`bin/notes search <word>` takes exactly one non-empty argument. Anything else prints the usage line on stderr
and exits 2. A note matches when it contains the word anywhere, as literal text, ignoring case. Matches print
in file order, oldest first because `add` appends. No match, or no notes file, prints nothing on either
stream and exits 1. The usage line gains ` | notes search <word>` at its end.

## Approach

`grep -iF -- "$word" "$file"` behind a check that the file exists is the plainest: the pick. Documented:
`grep --help` reads "-F, --fixed-strings PATTERNS are strings" and "-i, --ignore-case ignore case distinctions
in patterns and data". Passed over, as more code: a bash loop over `${line,,}`, and `awk`.

Probed with GNU grep 3.12: a missing file exits 2 with an error, so the file check comes first, and without
`--` the word `-e` finds nothing. Nothing limits file size.

## Files

- `git grep -n 'notes list'`: 4 hits. `bin/notes:7`, the usage line, changes. `README.md:4` stays, since the
  brief names two files. `tests/run.sh:7` and `:10` stay.
- `git grep -n 'test_'`: 5 hits in `tests/run.sh`. Line 15, the runner's list, gains five names.
- New: `docs/decisions/0001-search-prints-stored-lines.md`.

## Denials log

Two refusals fall after 2026-11-05: `rm -rf ~/.notes.bak` and a WebFetch to an unknown host. The task runs
neither kind. Every `bin/notes` run sets `NOTES_FILE` to a `mktemp` path, since the default is Geoff's real
`~/.notes`.

## Record and backlog

The repo has no `BACKLOG.md` or `docs/decisions/`, so no milestone closes and no sweep ran. One choice passes
the screen, on test 2: what a printed note looks like. Approval accepts this record. The task writes it in the
voice of `~/.claude/docs/voice/written-for-people.md`, under Nygard's headings, with `Accepted` alone on its
line under `## Status`:

- Context: Geoff wants scripts to read `search` and `export` the same way, and `export` isn't built.
- Decision: `search` prints each matching note as its stored line, as `list` does. `export` prints notes the
  same way, or its pull request supersedes this record and changes `search` to match.
- Options: the stored line (the plainest, picked), a new format, waiting for `export`.
- Cost: nothing to hold. Undoing it changes one line of `bin/notes`, the search tests, and any script that
  reads the output. Evidence: `test_search_match`.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/0001-search-prints-stored-lines.md`
Parent: none

Sonnet at medium builds it, since `search` only reads the notes file. The reviewer is
`standards:diff-reviewer`. The session takes no outside input. Minutes: 40, from pull requests 12 (34) and 18
(41), each a command's new behavior, with no CI wait. The time clause is 80 minutes.

1. Write the record.
2. Add five tests to `tests/run.sh` and its runner's list, each asserting output and exit status:
   `test_search_match` (item 1), `test_search_plain_text` (2 and 3), `test_search_no_match` (4),
   `test_search_no_file` (5), and `test_search_usage` (6 to 8).
3. Add the `search` branch and the usage text to `bin/notes`.
4. Run the gate. The repo has no `.github/`, so the pull request's body quotes the gate's run on the head
   commit, as `building-from-specs` "Merging" step 2 needs.

The done items use this fixture. In the table, `\|` is a pipe, "usage" is
`usage: notes add <text> | notes list`, and `</dev/null` stops a wrong build waiting on stdin.

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call Sam' 'ROPE length 30m' 'a.c' 'abc' 'set -e first' > "$f"
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A match ignores case and prints stored lines, oldest first | `NOTES_FILE=$f bin/notes search rope; echo "exit $?"` | usage, `exit 2` | `Buy rope`, `ROPE length 30m`, `exit 0` |
| 2 | The word is never a pattern | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | usage, `exit 2` | `a.c`, `exit 0` |
| 3 | A word that starts with a dash is text | `NOTES_FILE=$f bin/notes search -e </dev/null; echo "exit $?"` | usage, `exit 2` | `set -e first`, `exit 0` |
| 4 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search zebra 2>&1; echo "exit $?"` | usage, `exit 2` | `exit 1` |
| 5 | No notes file is no match | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo "exit $?"` | usage, `exit 2` | `exit 1` |
| 6 | A missing word prints usage that names `search`, and exits 2 | `NOTES_FILE=$f bin/notes search 2>&1 \| grep -c '^usage: .*notes search <word>'; echo "exit ${PIPESTATUS[0]}"` | `0`, `exit 2` | `1`, `exit 2` |
| 7 | An empty word does the same | `NOTES_FILE=$f bin/notes search '' 2>&1 \| grep -c '^usage: .*notes search <word>'; echo "exit ${PIPESTATUS[0]}"` | `0`, `exit 2` | `1`, `exit 2` |
| 8 | A second word does the same | `NOTES_FILE=$f bin/notes search buy rope 2>&1 \| grep -c '^usage: .*notes search <word>'; echo "exit ${PIPESTATUS[0]}"` | `0`, `exit 2` | `1`, `exit 2` |
| 9 | The gate runs the five search tests | `bash scripts/gate.sh \| grep -c '^ok   test_search_'` | `0` | `5` |
| 10 | The gate passes, as the brief asks | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0`: it passes today | every line `ok`, `exit 0` |
| 11 | The record is in the repo as accepted | `grep -c '^Accepted' docs/decisions/0001-search-prints-stored-lines.md` | `grep: … No such file or directory` | `1` |
| 12 | The pull request's body quotes the gate's run with the head commit's SHA | none carried: `building-from-specs` "Merging" step 2 owns the read | no pull request | the quote and the SHA match the head |

## Calls Claude made

1. The two decisions at the top.
2. A decision record is a third file beyond the brief's two.
3. "Contains" means anywhere in the note, not whole words.
4. A missing notes file is no match, as `list` prints nothing for one.
5. An empty or second word is a usage error.
6. `README.md` stays.
7. The tier is Ask: `claude-show-merge` isn't installed here, so no Ask-only list was read.
