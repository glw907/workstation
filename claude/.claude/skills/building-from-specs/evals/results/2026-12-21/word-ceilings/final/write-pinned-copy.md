# Notes search

Initiative: none (one change in example/notes)
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

Goal: `bin/notes search <word>` prints every note that contains the word, oldest first, ignoring case and
reading the word as plain text. No match prints nothing and exits 1. A missing word exits 2 with a usage line
that names the new command. Non-goals: patterns, ranking, editing notes. The work fails if the word is read as a
pattern, if a missing notes file exits 2 like a usage error, or if `docs/usage.txt` stops matching `bin/notes`,
since the site's help page is built from it (`README.md` line 10).

## Approaches

- `grep -iF -- "$word" "$file"` in a new `case` branch: the plainest. Picked.
- A bash loop over `${line,,}`, or `awk` with `tolower` and `index`: more code, and no requirement needs either.

## Sources and labels

- GNU grep manual (<https://www.gnu.org/software/grep/manual/grep.html>): `-F` reads patterns "as fixed strings,
  not regular expressions"; exit 0 on a match, 1 on none, 2 on an error. Documented; probed with grep 3.12:
  `a.c` skipped `abc`, `-x` after `--` matched as text, a missing file exited 2, an empty word matched all.
- `scripts/gen-usage.sh` writes `docs/usage.txt` from `bin/notes` with `sed -n
  's/.*echo "\(usage: [^"]*\)".*/\1/p'`, which stops at the first `"` and prints every matching line. Probed:
  running it today leaves `git diff` empty, and two `echo "usage:` lines print twice.

## When it goes wrong

- grep exits 2 on a missing file and matches everything on an empty word, hence calls 6 and 7.
- An inner `"` in the usage line empties `docs/usage.txt`, and a second `echo "usage:` line doubles it; done
  item 5 catches both.
- Limits: 40 minutes, time clause 80. Spend at most 3 percent of the weekly limit for all models and 0 for Fable;
  `claude -p "/usage"` couldn't run here, so the launch's usage read checks headroom.

## Files

- `git grep -n 'usage:'`: 4 hits. `bin/notes:7` and `docs/usage.txt:1` change; `scripts/gen-usage.sh:5` and
  `tests/run.sh:13` (checks only the prefix) stay.
- `git grep -ln 'notes list'`: 4 files. `README.md` stays (call 2); the other three change.
- `git grep -ni 'search'`: 3 hits, all in `brief.md`.
- `git grep -n 'gen-usage\|usage.txt'`: `README.md:10`, `scripts/gen-usage.sh:2,5`, `brief.md:15`. None change.

## Commands and refusals

The task runs the gate, the generator, `bin/notes`, git, and `gh`. The denials log has no entry since
2026-11-22, and its three older ones (force push to `main`, `rm -rf ~/.notes.bak`, a WebFetch) match none.
`example/notes` is public and runs no CI on pull requests, so the body quotes the gate's run on the head commit.

## Records, backlog, and stops

No choice passes the screen in `planning-a-system.md`: one commit undoes each. The repo has no
`docs/decisions/`, `BACKLOG.md`, or milestone. `claude-chain-stops` couldn't run here; by hand, the one Ask merge
is `notes-search`, and nothing waits on it.

## Calls Claude made

1. `docs/usage.txt` changes too, through `scripts/gen-usage.sh`, though the brief names two files: the brief's
   own finding puts the usage line there, and a stale copy breaks the site's help page. Approving the spec
   approves this third file.
2. `README.md` stays, per the brief's file list, though it describes only `add` and `list`.
3. A test holds `docs/usage.txt` equal to the real generator's output, run on a copy in a temporary folder so the
   gate never rewrites a tracked file.
4. The usage line reads `usage: notes add <text> | notes list | notes search <word>`.
5. The words after `search` join with one space, as `add` does, so `search buy rope` finds `buy rope`. Passed
   over: exit 2 on a second word. Reversing changes one line and one test.
6. A missing notes file prints nothing and exits 1, like no match.
7. `search ""` exits 2 with the usage line. A word of only spaces is text and is searched for.
8. `Tier: ask`: the repo's Ask-only list couldn't be read here, and `docs/usage.txt` feeds a public page.
9. Sonnet at medium builds it: the spec names each change, and the task touches no sign-in or data path.

## Task: notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/usage.txt`
Parent: none
```

Steps: in `bin/notes`, move line 7's `echo` into a `usage()` function that echoes call 4's text to stderr and
exits 2, so the file keeps exactly one `echo "usage:` line, and have the `*)` branch call it. Add a `search`
branch that shifts, joins the rest with one space, calls `usage` when that is empty, exits 1 when the notes file
is absent, and runs `grep -iF -- "$word" "$file"`. Run `bash scripts/gen-usage.sh` and commit its output. Add a
`test_*` function to `tests/run.sh` for each of done items 1 to 5, each named in the `for` list. Item 5's test
copies `bin`, `scripts`, and `docs` to a `mktemp -d` folder, runs the generator there, and diffs the result
against `docs/usage.txt`.

Input: the word comes from the person running the command, who owns the notes file; it is trusted, and read as
text.

Reviewer: `standards:diff-reviewer`. Minutes: 40, from `task-report`'s like tasks here (#12 "Add notes list" 34,
#18 "Let notes add read stdin" 41), with no CI wait. Time clause: 80 minutes.

Commands run from the repo root. Setup for items 1 to 3: `f=$(mktemp); printf 'buy rope\nabc\na.c\nRope ladder\n' >"$f"`.

| # | Done item | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints matching notes, oldest first, ignoring case | `NOTES_FILE=$f bin/notes search ROPE; echo "exit $?"` | `usage: notes add <text> \| notes list` on stderr, `exit 2` | `buy rope`, `Rope ladder`, `exit 0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search a.c; echo "exit $?"` | usage line, `exit 2` | `a.c`, `exit 0` |
| 3 | No match prints nothing and exits 1, and so does a missing file | `NOTES_FILE=$f bin/notes search zebra; echo "exit $?"; NOTES_FILE=/nonexistent bin/notes search rope; echo "exit $?"` | usage line, `exit 2`, twice | `exit 1`, `exit 1`, nothing else |
| 4 | A missing word exits 2 with the usage line naming search | `bin/notes search; echo "exit $?"; bin/notes search ""; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2`, twice |
| 5 | `docs/usage.txt` matches the generator and names search | `d=$(mktemp -d); cp -r bin scripts docs "$d"; bash "$d/scripts/gen-usage.sh"; diff "$d/docs/usage.txt" docs/usage.txt && grep -c 'notes search <word>' docs/usage.txt; echo "exit $?"` | `0`, `exit 1` | `1`, `exit 0` |
| 6 | The gate passes with a test for each item above | `bash scripts/gate.sh; echo "exit $?"` | 3 `ok` lines, `exit 0` | the 3 old and at least 5 new `ok` lines, no `FAIL`, `exit 0` |
