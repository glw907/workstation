# Notes search

Initiative: none (one task in `example/notes`)
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

`bin/notes search <word>` prints every note that holds the word, oldest first, in the format `notes export`
uses. The match ignores case, and the word is plain text. No match prints nothing and exits 1. A missing word
exits 2 with a usage line that names search. Non-goals: patterns, ranking, and any change to `add`, `list`, or
`export`. The work fails if a word acts as a pattern, or if a script that reads `export` can't read `search` the
same way.

## Start condition: `notes export` is not on main

`main` (`e3473df`) has no `export`. `git grep -n export -- bin tests README.md` finds 0 hits, and
`bin/notes export` prints the usage line and exits 2. `task-report` lists PR 18, "Let notes add read stdin",
which main also lacks, so the checkout trails `origin` or that work never merged. `git ls-remote origin`
failed here with `CONNECT tunnel failed, response 403`.

Decided: search sends each match through the code `export` uses for one note, so the two formats match by
construction. This spec never builds `export`, because that would invent a format the brief treats as settled.
Before writing `approved`, the approving session runs
`git fetch origin && git show origin/main:bin/notes | grep -n 'export)'`. If it prints nothing, the spec stays
`proposed`, and Geoff is asked where `export` lives.

## Approaches

1. A `search)` arm that runs `grep -iF -- "$word"` on the notes file and pipes the hits through export's
   per-note code. This is the plainest approach, and it is the pick.
2. Filter `export`'s output. Rejected: the word could match text that `export` adds, not the note.
3. A second copy of the format. Rejected: two copies drift.

## Failure and limits

The build is one Sonnet session at medium, with an 80-minute clause and no Fable. The repo runs no CI on pull
requests (`.workstation/remote.txt`), so the gate on the last commit is the only full run, with no CI wait.
`claude -p "/usage"` was out of reach, so spend is unmeasured, under the chain's 85 percent ceiling. If
`export` formats a note inline, the builder moves that code into a shared function (`references/tidying.md`).

## Sources and labels

- `grep --help` (documented): "-F, --fixed-strings PATTERNS are strings" and "-i, --ignore-case ignore case
  distinctions in patterns and data". `--` keeps a word such as `-v` a word.
- Exit 1 on no match comes from grep's status under `set -o pipefail` (assembled from documented bash). Done
  item 4 holds it.

## Assumptions

The spec has one task. Its least-proven fact is that `export` prints one line per note with no wrapper. The
start condition's read confirms it, and done item 3 tests it. If `export` wraps its records, search prints the
bare per-note records and lists the call under `## Calls to check`.

## Files

| Search | Hits | Verdict |
| --- | --- | --- |
| `git grep -n 'usage:'` | 2 | `bin/notes:7` changes. `tests/run.sh:13` stays, since it checks only the `usage:` prefix. |
| `git grep -n 'notes list'` | 4 | `bin/notes:7` changes. `tests/run.sh:7,10` stay. `README.md:4` stays, by the brief's file list. |
| `git grep -n 'NOTES_FILE'` | 4 | `bin/notes:3` is read, not changed. The test and README hits stay. |
| `git grep -n export` | 0 | The start condition covers this. |

Each search skips `brief.md`, `CLAUDE.md`, `.claude/`, and `.workstation/`.

## Denials log

All 3 entries predate 2026-11-22, the start of the 30-day window. The task force-pushes nothing, pushes only its
branch, and removes only its own `mktemp` files with `rm -f`.

## Backlog and records

The repo has no `BACKLOG.md`, milestone list, or `docs/decisions/`, so no milestone closes and the sweep reads
nothing. `check-backlog --due` was out of reach. The screen had one candidate, sharing export's formatter, and
it met no test because `export` already made the format choice.

## Tasks

### Search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

The task builds on Sonnet at medium, since the spec names each change and search only reads the notes file. The
reviewer is `standards:diff-reviewer`. Minutes: 40, from PR 12 (34) and PR 18 (41) in `task-report`, which each
added one subcommand and its tests, plus the read of `export`. The gate is `bash scripts/gate.sh`.

1. Add the `search)` arm. It joins the remaining arguments with spaces, as `add` does. An empty word goes to
   usage, and a missing notes file exits 1.
2. Make the usage line name `notes search <word>` beside the existing commands.
3. Add a test function to `tests/run.sh` for each done item from 1 to 5, and add each to the `for` list.

Each check runs from the repo root with `f=$(mktemp)`, writes its fixture with `printf '...' > $f`, and removes
`$f` after. Today's outputs were run on `e3473df`.

| # | Done item | Check | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A match prints every note holding the word, ignoring case, oldest first. | fixture `Buy rope\nfix sail\nold rope\n`; `NOTES_FILE=$f bin/notes search ROPE; echo $?` | usage on stderr, `2` | the two rope notes in export's format, in file order, then `0` |
| 2 | The word is plain text. | fixture `Buy rope\nfix sail\na.c\n`; `NOTES_FILE=$f bin/notes search abc; echo $?; NOTES_FILE=$f bin/notes search .; echo $?` | usage, `2`, usage, `2` | `1` with no output, then only the `a.c` note and `0` |
| 3 | Each match prints in export's format. | fixture `a boat\nfix sail\nCat\n`; `diff <(NOTES_FILE=$f bin/notes search a) <(NOTES_FILE=$f bin/notes export); echo $?` | `0`, with both stdouts empty | `0`, with both stdouts non-empty |
| 4 | No match prints nothing and exits 1. | fixture `fix sail\n`; `out=$(NOTES_FILE=$f bin/notes search kayak); echo "$?:$out"` | `2:` | `1:` |
| 5 | A missing or empty word exits 2 with usage naming search. | `bin/notes search 2>&1 >/dev/null; echo $?; bin/notes search '' 2>&1 >/dev/null; echo $?` | `usage: notes add <text> \| notes list`, `2`, twice | a line holding `notes search <word>`, `2`, twice |
| 6 | The gate passes. | `bash scripts/gate.sh; echo $?` | 3 `ok` lines, `0` | at least 8 lines, all `ok`, then `0` |

Goal condition: ``Build task `notes-search` of `spec.md`. Each done item in its table holds by its check, run on
the final commit.`` The exit sentence of `building-from-specs` "Launching a task" follows it, at 80 minutes.

## Calls Claude made

- Search reuses `export`'s per-note code and waits for `export` on `origin/main`.
- An empty word counts as missing and exits 2.
- Several arguments join, as in `add`.
- A missing notes file counts as no match and exits 1.
- `README.md` gets no search line, by the brief's file list. The builder logs that gap through
  `standards:log-issue`.
- `Tier: ask`, because the Ask-only list and `claude-chain-stops` were out of reach and the format rests on code
  not seen on main. The approving session runs both and may lower the tier to `show`.
- The build runs on Sonnet, because a read-only search counts as no data path.
- The dispatching session runs the fresh reader and the short read.
