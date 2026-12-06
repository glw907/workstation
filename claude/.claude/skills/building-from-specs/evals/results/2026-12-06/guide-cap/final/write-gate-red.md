# Spec: notes search

Status: proposed

**For Geoff at approval.** The gate already fails on `main`: `bash scripts/gate.sh` prints
`FAIL test_export_csv` and exits 1, because that test calls `notes export`, which was never built. For a
passing gate, call 1 skips that test and adds a third file, a decision record. Approving this spec approves
that change to the brief.

## Intent

"I want to find a note without scrolling through the whole list."

- Goal: `bin/notes search <word>` prints every note that contains the word, oldest first, ignoring case. The
  word is plain text. No match prints nothing and exits 1. A missing word exits 2 with a usage line that
  names `search`.
- Non-goals: regex, whole-word matching, non-ASCII case folding, `notes export`, README edits.
- Failure: a word read as a pattern or option, or a no-match that prints or exits 0.

## Approaches

1. The pick, and the plainest: a `search` branch in the `case` that runs `grep -iF -- "$word" "$file"`.
2. A Bash loop or `awk` that compares lowercased lines. These add code that no requirement needs.

## Sources

- Documented: `grep -F`, `-i`, `--`, and exit statuses 0, 1, and 2, from the GNU grep manual
  (<https://www.gnu.org/software/grep/manual/grep.html>). Under `set -e`, a script exits with the status of the
  command that failed (Bash manual, "The Set Builtin"). A probe of step 2's script on grep 3.12 printed each
  "When it holds" value for items 1 to 5, and `search -v` matched `-v flag`.
- A merge with no CI: the repo runs no CI on pull requests (`.workstation/remote.txt`), so the body quotes the
  gate's run on the head commit (`SKILL.md` "Merging", step 2).

## Risks and limits

- When the notes file can't be read, `grep` exits 2, and its own message passes through.
- The time clause is 80 minutes. The launch reads `claude -p "/usage"` and doesn't launch at 85
  percent or more of the all-models week. Fable spend is 0 percent.

## Files

- `git grep -n usage` found 5 hits: `bin/notes:7` and `tests/run.sh:18` change, `tests/run.sh:12,13` still
  pass, and `brief.md:9` is dismissed.
- `git grep -n 'notes list'` found 4 hits. `bin/notes:7` changes, `tests/run.sh:7,10` stay, and `README.md:4`
  is dismissed by call 6.
- `git grep -n export` found 3 hits, all in `tests/run.sh`, and call 1 covers them.

## Denials and backlog

- The denials log has two refusals in the last 30 days: `rm -rf ~/.notes.bak` and an unknown-host WebFetch.
  No task command matches. Each test uses a `mktemp` `NOTES_FILE` and removes it with `rm -f`.
- The repo has no `BACKLOG.md`, so there is no milestone or sweep. `check-backlog --due` printed nothing.

## Calls Claude made

1. The task skips `test_export_csv` and writes record 0001. I passed over building `export`, which is unapproved
   scope with CSV quoting left as your call, and over deleting the test, which would lose the only record of
   its `1,"buy rope"` format. I also passed over leaving the gate red, since then no pull request can be ready.
   To reverse it, return the test to the loop. It passes screen test 6 (the first skipped test), so record
   0001 holds it: one skip line per gate run, and each later skip needs its own record.
2. `Tier: ask`: the task changes what the gate checks, and `claude-show-merge --ask-only` couldn't run here.
3. A missing notes file is no match (exit 1). An empty word `""` is a missing word (exit 2). Several arguments
   are joined with spaces, as `add` joins them.
4. The match is a substring, so `rope` finds `ropes`.
5. Sonnet at medium builds the task: this spec names each change, and search only reads.
6. The README is unchanged, because the brief settles the files.
7. The estimate is 40 minutes, from `task-report`'s like tasks of 34 and 41 minutes, with no CI waits.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/0001-skip-unbuilt-tests.md`
Parent: none
```

Reviewers: `standards:diff-reviewer`. Minutes: 40. Trusted input: the person who runs `notes` supplies the
word, which is trusted as plain text only.

Steps, each its own commit:

1. Write record 0001. In `tests/run.sh`, take `test_export_csv` out of the loop but keep its function, and
   after the loop print `skip test_export_csv: notes export is not built (decision 0001)`.
2. In `bin/notes`, add a `usage` function that prints
   `usage: notes add <text> | notes list | notes search <word>` to stderr and exits 2, and call it from the
   default branch. Add
   `search) shift; [ -n "$*" ] || usage; [ -f "$file" ] || exit 1; grep -iF -- "$*" "$file" ;;`. Add the
   tests `test_search_match`, `test_search_plain_text`, `test_search_no_match`, `test_search_no_file`, and
   `test_search_usage`, one for each of done items 1 to 5, and add each to the loop.

Fixture for done items 1 to 5: `f=$(mktemp); printf 'buy rope\ncall mom\nRope knots\na.c\nabc\n' > "$f"`.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Matches ignore case and print oldest first | `NOTES_FILE=$f bin/notes search ROPE; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `buy rope`, `Rope knots`, `exit=0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search a.c; echo "exit=$?"` | usage, `exit=2` | `a.c` only, `exit=0` |
| 3 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search kayak; echo "exit=$?"` | usage, `exit=2` | `exit=1` only |
| 4 | A missing file is no match | `NOTES_FILE=$TMPDIR/none bin/notes search rope; echo "exit=$?"` | usage, `exit=2` | `exit=1` only |
| 5 | A missing word exits 2 and names search | `bin/notes search; echo "exit=$?"`, then the same with `""` | `usage: notes add <text> \| notes list`, `exit=2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit=2`, both times |
| 6 | The tests cover search | `grep -c '^test_search_' tests/run.sh` | `0` | `5`, each name also in the loop |
| 7 | The gate passes | `bash scripts/gate.sh; echo "exit=$?"` | `FAIL test_export_csv`, `exit=1` | every test `ok`, one `skip test_export_csv` line, `exit=0` |
| 8 | The record is accepted | `grep -A1 '^## Status' docs/decisions/0001-skip-unbuilt-tests.md` | no such file | `## Status`, `Accepted` |
| 9 | Only the named files change | `git diff --name-only origin/main...HEAD` | no branch | the three `Files:` paths |

Goal block:

```text
/goal Load `building-from-specs` first. Build task notes-search of spec.md: done items 1 to 9 of its table
hold, each quoted with its command's output on the final commit, and the pull request body quotes the gate's
run on its head commit. The goal is met when each item holds or is listed unmet with its reason in the pull
request, and the pull request is marked ready or is a draft that says what remains, or stop after 80 minutes.
```
