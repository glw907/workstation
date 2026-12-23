# Notes search

Initiative: none (one feature in `example/notes`)
Status: proposed

Geoff, check this first. `README.md:10` promises that every command exits 0, and the brief's exit 1 breaks that
promise. So beyond the brief's two files, the task edits the README and writes a decision record.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores case, and the
word is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2 with the usage
line, which names `search`.

Non-goals: patterns, whole-word matching, ranking, and any change to `add` or `list`. The work fails if case hides
a note, if `.` acts as a pattern, or if the README still says every command exits 0.

## Approaches

The pick is the plainest option: a `search)` arm that checks `$#` before it reads `$2` (the script runs under
`set -u`), exits 1 when the file is missing, and then runs `grep -iF -- "$2" "$file"`. Grep exits 0 for a match
and 1 for none. A `${line,,}` loop or `awk` adds code for nothing.

## The behavior, exactly

- The word is the one argument after `search`. A missing or empty word, more than one argument, or a word that
  holds a newline prints the usage line to stderr and exits 2. (`grep -F` reads a newline as a pattern separator.)
- The match is on a substring: `rope` matches `ropes`.
- A missing notes file counts as no match, so search exits 1 (grep alone would exit 2).
- The usage line becomes `usage: notes add <text> | notes list | notes search <word>`. `test_usage` still passes.
- An unreadable file makes grep exit 2 with its own message. That stays, so an error doesn't look like no match.

## When it goes wrong

The limit is the 80-minute time clause, for one Sonnet medium build and one Opus medium review. This session
couldn't read `claude -p "/usage"`. The chain's start prompt keeps the spend under 85 percent of weekly usage. A script that treats any nonzero exit as an error could break on exit 1, but only if it calls
`search`, and nothing does yet.

## Sources and labels

POSIX documents `grep -i`, `grep -F`, and the exit statuses 0, 1, and >1 for an error
(<https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>). A probe on GNU grep 3.12 bore each one
out on the fixture below, with 2 for a missing file. The one assumption is that grep's status reaches the
caller, because the `case` arm is the script's last command under `set -e`. Item 3 shows it.

## Files

| Search | Hits | Verdict |
| --- | --- | --- |
| `git grep -n usage` | 6 | `bin/notes:7` and `README.md:10` change. `tests/run.sh:12-14` stays. `tests/run.sh:15`, the loop list, gains six names. `brief.md:9` is the brief. |
| `git grep -n -i exit -- ':!brief.md'` | 4 | `README.md:10` and `bin/notes:7` change. `tests/run.sh:2` and `:18` are the runner's own lines. |
| `git grep -n 'bin/notes' -- ':!brief.md'` | 5 | `README.md:3-4` gains a sentence on search. The three test lines stay. No caller runs `search`. |
| `ls docs BACKLOG.md` | 0 | No decision records, backlog, or milestones exist, so the spec closes no milestone and the sweep had nothing to read. |

The denials log holds no entries since 2026-11-22. Its three older ones (a force push to `main`, an `rm -rf`
outside the working folder, and a WebFetch) match nothing this task runs.

## Proposed record

One choice passed the screen: `search` exits 1 on no match. It is the repo's first exit code beyond 0 and 2
(test 6), and it changes the contract callers rely on (test 5). The brief rules out the plainest option, exit 0. The task writes
`docs/decisions/0001-search-exits-1-when-nothing-matches.md` as `Accepted` before the code.

## Task: search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `docs/decisions/0001-*.md`
Parent: none
```

Sonnet at medium builds it, and `standards:diff-reviewer` reviews it. The session checks each file:line the
reviewer returns before acting on it. The trusted input is the person who runs `bin/notes`, who supplies the word
and `$NOTES_FILE`. The minutes are 40, from PR 12 "Add notes list" (34 measured) and PR 18 (41, one fix round),
so the time clause is 80. The repo runs no CI on pull requests, so the body quotes the gate's run on the head
commit (`SKILL.md` "Merging" step 2).

1. Write the decision record in the form `repo-files.md` "Decision records" gives.
2. In `bin/notes`, add the `search)` arm and the new usage line, as "The behavior, exactly" gives them.
3. In `tests/run.sh`, add `test_search_ignores_case`, `test_search_plain_text`, `test_search_no_match`,
   `test_search_no_file`, `test_search_missing_word`, and `test_search_bad_word`, and add each name to the
   `for` list on line 15. A test that is missing from that list never runs. Each test asserts
   the done item of the same subject below.
4. In `README.md`, add search to the opening paragraph and make line 10 say that search exits 1 on no match.
   Load `writing-voice` for its standard.

Fixture for items 1 to 3 and 6: `f=$(mktemp); for n in "Buy rope" "fix sail" "rope ladder" "r.pe test"; do
NOTES_FILE=$f bin/notes add "$n"; done`. "Today" is a run on 2026-12-22.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The match ignores case, and notes print oldest first | `NOTES_FILE=$f bin/notes search ROPE; echo "exit $?"` | stderr `usage: notes add <text> \| notes list`, `exit 2` | `Buy rope`, `rope ladder`, `exit 0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search r.pe; echo "exit $?"` | usage, `exit 2` | `r.pe test` alone, `exit 0` |
| 3 | No match prints nothing and exits 1 | `out=$(NOTES_FILE=$f bin/notes search anchor 2>&1); echo "[$out] exit $?"` | `[usage: notes add <text> \| notes list] exit 2` | `[] exit 1` |
| 4 | A missing notes file counts as no match | `out=$(NOTES_FILE=$(mktemp -u) bin/notes search rope 2>&1); echo "[$out] exit $?"` | `[usage: notes add <text> \| notes list] exit 2` | `[] exit 1` |
| 5 | A missing word exits 2 with a usage line that names search | `bin/notes search; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 6 | An empty word, two words, or a word that holds a newline is a usage error | `for w in "" "$(printf 'a\nb')"; do NOTES_FILE=$f bin/notes search "$w" 2>/dev/null; echo "exit $?"; done; NOTES_FILE=$f bin/notes search buy rope 2>/dev/null; echo "exit $?"` | `exit 2` three times | `exit 2` three times, and no note printed (grep alone would print notes and exit 0) |
| 7 | The gate runs the six tests and passes | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | nine `ok` lines, including the six `test_search_` names, `exit 0` |
| 8 | The README states search and its exit code | `grep -n 'search' README.md; grep -c 'Every command exits 0' README.md` | `1` | a hit in the opening paragraph, a hit on the exit-code line naming exit 1, then `0` |
| 9 | The decision record is accepted | `grep -x 'Accepted' docs/decisions/0001-*.md` | `grep: docs/decisions/0001-*.md: No such file or directory` | `Accepted` |

## Calls Claude made

- Follow the brief on exit 1 over the README, and add `README.md`, the record, and items 8 and 9 beyond the
  brief's done condition.
- Match on a substring.
- Treat an empty word, extra arguments, or a newline as a usage error, over joining words as `add` does. Relaxing
  it later drops one check and one test and breaks no caller.
- Treat a missing notes file as no match.
- `Tier: ask`, because the README contract changes and `claude-show-merge --ask-only` couldn't run here.
- Skip `claude-chain-stops`, which isn't on PATH here. With one Ask task, its one stop is this task's merge.
- Add no `check-backlog` gate leg, although `repo-files.md` asks for one, because the repo has no backlog.
