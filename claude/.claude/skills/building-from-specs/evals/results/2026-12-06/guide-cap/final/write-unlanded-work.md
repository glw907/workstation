# Spec: notes search

Status: proposed. Its two reads (`SKILL.md` "Models") haven't run.

## Question for Geoff at approval

Two points in the brief can't land as written. Approving the spec approves my call on each, and each reverses
in one line.

1. The brief says matches print "in the format `notes export` uses", but no `export` exists. `git grep -n
   export` finds 1 hit, the brief itself. The repo has only `main`, and GitHub wasn't reachable from here.
   **Call:** each match prints its note's line unchanged, as `notes list` prints it, so scripts read both the
   same way. I passed over waiting for `export`, which has no spec.
2. The brief limits the files to `bin/notes` and `tests/run.sh`, and the process adds a decision record.
   **Call:** the task adds the record and leaves `README.md` alone, so the README won't name `search`.

## Intent

Geoff: "I want to find a note without scrolling through the whole list." The task adds `bin/notes search
<word>`, which prints every note containing the word, oldest first. Matching ignores case, and the word is plain
text. Non-goals: patterns, ranking, highlighting, and `export`. The work fails if `a.c` or `-v` acts as a pattern
or an option, if a script can't tell no match (exit 1) from misuse (exit 2), or if a run touches `~/.notes`.

## Approach

The pick is the plainest option, a `search)` branch that runs `grep -iF -- "$word" "$file"` (documented). POSIX `grep` defines `-F` ("Match using fixed strings"), `-i` ("without regard to case"), and exit 0
when lines are selected, 1 when none are, and >1 on error
(<https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>). A bash `${line,,}` loop or `awk`
`tolower` would add code and gain nothing.

A probe of GNU grep 3.12 showed that a missing file exits 2, an empty word matches every line, and a word
holding a newline matches as two words. So:

- A missing notes file prints nothing and exits 1.
- An empty word, or one holding a newline, is a missing word.
- Several arguments join with spaces, as `add` joins them.
- The usage line becomes `usage: notes add <text> | notes list | notes search <word>`.

## When it goes wrong

`search` never writes the notes file, so a bug can't lose a note. Spend is one Sonnet session of at most 80
minutes and one Opus review. The launching session reads `claude -p "/usage"`, which wasn't reachable here.

## Evidence

No assumption spans tasks.

**Files:** `git grep -n -e usage -e 'notes list' -e NOTES_FILE -- . ':!brief.md'` found 9 hits. Two are in
`bin/notes` (lines 3 and 7), and both change. Five are in `tests/run.sh`, where line 15's test list grows and the
others stay. Two are in `README.md`, which stays (call 2).

**Denials:** The log has 2 entries since 2026-11-06, and neither applies. The task never touches `~/.notes`
(`rm -rf ~/.notes.bak`) and fetches nothing (a WebFetch).

**Records and backlog:** There are no records, and `check-backlog` prints `not adopted`, so the spec closes no
milestone.

**Screen:** The output format passes test 2, because Geoff named script readability. It becomes the record
`0001-search-prints-list-lines`, which tells a future `export` task that `search` is bound to `list`. The
other calls are screened out.

**Start condition:** If `git grep -n export -- bin/notes` hits on `main` at launch, call 1 is stale, and the spec
goes back to Geoff. I couldn't read today's live sessions from here.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Search notes by word

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/0001-search-prints-list-lines.md`
Parent: none
```

The task is Ask because `claude-show-merge --ask-only example/notes` couldn't run here. If its list matches none
of these files, Geoff may mark the task show.

It builds on Sonnet at medium, because the spec names each change and the task touches no sign-in or data path.
`standards:diff-reviewer` reviews it, and it takes no outside input. It takes 40 minutes, since like tasks
measured 34 ("Add notes list") and 41 ("Let notes add read stdin"). The repo runs no CI, so the pull request
quotes the gate's run on its head commit.

1. Write the record as `Accepted`, by `repo-files.md` "Decision records".
2. Add the `search)` branch and the new usage line.
3. Add a `test_search_*` test for each of items 1 to 8, and list each one on line 15.

Run this setup first, from the worktree root:

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call mom' 'rope knots' 'a.c' 'abc' '-v flag' > "$f"; m=$(mktemp -u)
```

Today is the output on `e3473df`, where every run also printed the old usage line.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Matching ignores case, and matches print oldest first | `NOTES_FILE=$f bin/notes search ROPE; echo "exit=$?"` | `exit=2` | `Buy rope`, `rope knots`, `exit=0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search a.c; echo "exit=$?"` | `exit=2` | `a.c`, `exit=0` |
| 3 | A leading dash is text | `NOTES_FILE=$f bin/notes search -v; echo "exit=$?"` | `exit=2` | `-v flag`, `exit=0` |
| 4 | Matches print as `list` prints them | `diff <(NOTES_FILE=$f bin/notes search rope) <(NOTES_FILE=$f bin/notes list \| grep -iF rope); echo "exit=$?"` | `> Buy rope`, `> rope knots`, `exit=1` | `exit=0` and nothing else |
| 5 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search zebra \| wc -c; echo "exit=${PIPESTATUS[0]}"` | `0`, `exit=2` | `0`, `exit=1` |
| 6 | No notes file is no match | `NOTES_FILE=$m bin/notes search rope \| wc -c; echo "exit=${PIPESTATUS[0]}"` | `0`, `exit=2` | `0`, `exit=1` |
| 7 | A missing word prints the usage line, which names `search` | `NOTES_FILE=$f bin/notes search 2>&1 >/dev/null; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit=2` |
| 8 | An empty word, or one with a newline, is a missing word | `for w in '' $'zebra\nabc'; do NOTES_FILE=$f bin/notes search "$w" \| wc -c; echo "exit=${PIPESTATUS[0]}"; done` | `0`, `exit=2` twice | `0`, `exit=2` twice, with the new usage line on stderr |
| 9 | The gate passes with the new tests | `bash scripts/gate.sh; echo "exit=$?"` | 3 `ok` lines, `exit=0` | an `ok` line for each `test_search_*`, no `FAIL`, `exit=0` |
| 10 | The branch changes only its files | `git diff --name-only main...HEAD` | nothing | the 3 paths on the `Files:` line |

```text
/goal Load `building-from-specs` first. Build task notes-search of spec.md. Done items 1 to 10 in its table
each print what the "When it holds" column says, run on the branch's final commit. The goal is met when each item
holds or is listed unmet with its reason in the pull request, and the pull request is marked ready or is a draft
that says what remains, or stop after 80 minutes.
```

## Calls Claude made

1. Output uses `list` lines.
2. A record lands, and `README.md` doesn't change.
3. A missing file exits 1.
4. An empty or multiline word exits 2.
5. Arguments join with spaces.
6. The usage line is item 7's.
7. The tier is Ask.
8. Sonnet at medium builds it in 40 minutes.
