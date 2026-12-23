# Notes search

Initiative: none
Status: proposed

## Intent

Geoff said: "I want to find a note without scrolling through the whole list."

The goal is the brief's `bin/notes search <word>`: every note containing the word, oldest first, case ignored, the
word never a pattern. No match prints nothing and exits 1. A missing word exits 2 with a usage line naming `search`.
Non-goals are patterns and ranking. It fails if a matching note is left out, or if `.` or `-` changes what matches.

## Approaches

1. Plainest: `grep -iF -- "<word>"` over the notes file (documented; see "Sources"). No new file, store, or
   dependency. Each search reads the whole file.
2. The brief's SQLite FTS5 index in `.notes.db`, updated by `notes add` (probed: Homebrew `sqlite3` 3.55.0 ran an
   FTS5 query). It is a second store that misses notes already in `~/.notes` or edited by hand unless backfilled,
   and a tool outside the base image. FTS5 matches whole tokens (probe: `rop` found nothing in `Buy rope`), and its
   `MATCH` syntax gives `"`, `*`, and `OR` meanings the word must be quoted out of.

Pick: approach 1. No requirement Geoff stated (speed, size, ranking) needs an index. This departs from the brief's
settled design: I would have asked, nobody could answer, so I decided, and approving this spec settles it. If Geoff
rejects the swap, the task builds approach 2 with the index at `"$file.db"` (`~/.notes.db` by default), so tests
never write the real home folder, and a backfill from the notes file when the index is missing.

## Behavior the builder needs

- `search` joins its arguments with spaces, as `add` does. An empty word is a missing word.
- With no notes file, `search` prints nothing and exits 1, where bare grep would exit 2.
- `--` comes before the word, so `-v` is searched for.
- The usage line becomes `usage: notes add <text> | notes list | notes search <word>`.
- grep folds case by locale. The tests use ASCII.

## When it goes wrong

A grep read error exits 2, like the usage error; I accept the overlap. The limit is the 80-minute time clause.
`claude -p "/usage"` can't run here; the launch check holds all models under 85 percent of the weekly limit, and
Fable spend is 0.

## Sources

- `grep --help` (GNU grep 3.12, probed): `-F, --fixed-strings  PATTERNS are strings`; `-i, --ignore-case  ignore
  case distinctions in patterns and data`; "Exit status is 0 if any line is selected, 1 otherwise; if any error
  occurs and -q is not given, the exit status is 2."

With one task, no assumption is shared.

## Files

Searches are `git grep -nE '<pattern>' -- . ':!brief.md'`.

- `usage`, 4: `bin/notes:7` changes; `tests/run.sh:12,13` stay valid (still `usage:`); `tests/run.sh:15` gains tests.
- `NOTES_FILE`, 4: `bin/notes:3` is read by `search`; `tests/run.sh:7,10` are the test pattern; `README.md:3` dismissed.
- `notes (add|list)`, 5: the same lines plus `README.md:4`, dismissed.
- `sqlite|\.notes\.db`, 0.

The brief names `bin/notes` and `tests/run.sh`; the screen's decision record is the one file beyond them. README's
missing `search` line goes to the backlog through `standards:log-issue`.

The task runs the gate, `bin/notes` under `mktemp`, `git commit`, `git push`, and `gh pr create --draft`. The
denials log's 3 entries all predate 2026-11-22, and none matches these.

The repo has no backlog, milestone, decision records, or STATUS, so the sweep reads nothing. `check-backlog --due`,
`claude-chain-stops`, and `claude-show-merge --ask-only` can't run here; the approving session runs
`claude-chain-stops spec.md --repo example/notes` and shows Geoff its output.

## Task: search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/*.md`
Parent: none
```

Ask, because it departs from Geoff's settled design. Sonnet at medium builds it: the spec names each change and
`search` only reads. `standards:diff-reviewer` reviews it. The person running `bin/notes` and their notes file are
trusted. 40 minutes, from `task-report`: #12 planned 30, took 34; #18 planned 30, took 41. No CI waits.

1. Write `docs/decisions/0001-search-reads-the-notes-file.md` as `Accepted`, in the form of `repo-files.md`
   "Decision records". It names grep and the FTS5 index as options, grep as the plainest and the pick, its cost to
   hold (a whole-file read per search), and its cost to undo (add the index and backfill it from the file).
2. In `bin/notes`, add a `usage` function that prints the new line and exits 2. Use it in `*)`, then add:
   `search) shift; [ -n "$*" ] || usage; [ -f "$file" ] || exit 1; grep -iF -- "$*" "$file" ;;`
3. In `tests/run.sh`, add the tests for done items 2 to 5 and name each one in the `for` list.
4. Run the gate. The pull request body quotes its run on the head commit, by `building-from-specs` "Merging" step 2.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The gate passes | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | every line `ok`, the new tests among them, exit 0 |
| 2 | Case is ignored and order is oldest first | `d=$(mktemp -d); export NOTES_FILE=$d/n; bin/notes add "Buy rope"; bin/notes add "call Sam"; bin/notes add "rope ladder"; bin/notes search ROPE; echo $?` | `usage: notes add <text> \| notes list`, `2` | `Buy rope`, `rope ladder`, `0` |
| 3 | The word is plain text | same file plus `bin/notes add "a.b"; bin/notes add "axb"; bin/notes add "-v flag"; bin/notes search a.b; bin/notes search -v` | the usage line twice | `a.b`, then `-v flag` |
| 4 | No match prints nothing and exits 1 | `bin/notes search zebra; echo $?`, then `NOTES_FILE=$d/none bin/notes search x; echo $?` | the usage line and `2`, twice | `1`, twice, with nothing else |
| 5 | A missing word exits 2 with the new usage line | `bin/notes search; echo $?` | `usage: notes add <text> \| notes list`, `2` | `usage: notes add <text> \| notes list \| notes search <word>`, `2` |
| 6 | Search writes no file | after item 2, `ls -A "$d"` | `n` | `n` |
| 7 | The record exists | `ls docs/decisions` | `No such file or directory` | `0001-search-reads-the-notes-file.md` |

## Calls I made

- grep instead of the brief's SQLite index; undoing it means building approach 2.
- A decision record, since the pick departs from Geoff's design (screen test 2).
- Arguments joined as `add` does; an empty word is missing; no notes file is no match.
- README left out per the brief, its line sent to the backlog.
- `Tier: ask`, 40 minutes.
- Evidence sits here, not in a research file, since `spec.md` was the only file I could write.
