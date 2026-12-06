# Spec: notes search and notes count

Status: proposed

Design: `brief.md`, which Geoff approved in conversation. This spec changes one thing in it, the launch order
(see "Approaches").

## Intent

Geoff: "Two small commands: one to find a note, and one to tell me how many I have."

The goals are the brief's bullets. Non-goals: regular expressions, whole-word matching, searching for more than one
word, and editing or deleting notes. The work fails if a search reads the word as a pattern or an option, if
`count` errors when the notes file is missing, if a test touches `~/.notes`, or if a merge drops a command from
the usage line.

## Approaches

1. Two tasks launched at once, as the brief says. Probe: in a scratch clone, one branch per command added its arm
   after `list)`, its usage text, and its tests. After the first branch merged,
   `git merge-tree --write-tree main count` reported `CONFLICT (content)` in `bin/notes` and `tests/run.sh` and
   exited 1. Both tasks must edit the same usage line (`bin/notes:7`) and the same list of tests
   (`tests/run.sh:15`). "Merging" step 2 resolves a conflict only when `merge-tree` exits 0, so the second pull
   request would need a send-back.
2. One task for both commands. This breaks the brief's two pull requests.
3. A preparatory task that splits the shared lines. This is too heavy for two small commands.
4. **Picked:** a chain, with `count` building on `search`. This is the plain way to change one file twice, and it
   costs one wait.

## When it goes wrong

Each task stops at its time clause, 90 minutes for `search` and 70 for `count`. A task launches only when
`Current week (all models)` is under 85 percent. Their share of it is unmeasured, since `/usage` can't be read here.
If `search` is sent back or rejected, `count` waits or never launches.

## Sources and assumptions

- `grep -F -i --`: documented (POSIX `grep`). Probe on the notes `buy rope`, `Rope ladder`, and `feed cat`:
  searching for `ROPE` printed the first two and exited 0. Searching for `.` in a file with no dot exited 1. A
  missing file exited 2, so `search` checks for the file first.
- `wc -l < file`: documented (POSIX `wc`). A probe printed a bare `3`.
- In a scratch copy, the code named below printed the "When it holds" values for S1 to S4, S6, C1, C2, and C4.
- Both tasks assume one note per line. `add` writes `printf '%s\n' "$*"` (`bin/notes:5`).
- Both tasks assume GNU `grep` and coreutils, as Fedora has. This assumption is the least proven, since BSD `wc`
  pads its output.

## Files

`git grep -n -e 'notes list' -e 'usage' -e 'notes add' -- . ':!brief.md'` found 8 hits. Each task adds a sentence
for its command after the description at `README.md:3` and `README.md:4`. Both tasks change the usage line at
`bin/notes:7` and append to the list of tests at `tests/run.sh:15`. The existing tests at `tests/run.sh:7`, `:10`,
`:12`, and `:13` stay as they are.

## Commands and the denials log

In the last 30 days the log refused `rm -rf ~/.notes.bak`, so tests set `NOTES_FILE` to a `mktemp` file and
remove only it, with `rm -f`. Its `WebFetch` refusal doesn't apply. An older refusal of a force push means each task
pushes only its own branch, without force. No task command appears in the log.

## Records and backlog

The repo has no `docs/decisions/` and no `BACKLOG.md`, so this spec closes no milestone. `check-backlog --due`
printed nothing. No choice passes the screen in `planning-a-system.md`.

## Tasks

Stops: `search`, Geoff's merge, which `count` waits on; then `count`, which nothing waits on.

The chain runs by `SKILL.md` "Chains", with
`/loop 15m Run one chain tick for spec.md, by building-from-specs "Chains".` `example/notes` runs no CI on pull
requests (`.workstation/remote.txt`), so this spec waives launch check 3 for it. Each pull request body quotes the
gate's run on its head commit. With that quote, "Merging" step 2 accepts `no checks reported`.

Both tasks build on Sonnet at medium, because every change is named here and both commands only read the notes
file. `standards:diff-reviewer` reviews each. Each launch goal lists its task's items by id and claim. Minutes rest
on PR 12, "Add notes list", which took 34 (`task-report`). Nothing adds waits.

"Today" in the tables means `main` at `1295541`, where both new commands print the old usage,
`usage: notes add <text> | notes list`, and exit 2. Every item's commands run on the branch's last commit.

### Search

```text
Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
```

The task takes 45 minutes: PR 12's 34, plus a tidy commit and more cases. Its input comes from the person running
`bin/notes`, who is trusted. The word is still never read as a pattern or an option.

1. In a tidy commit that changes no behavior, move the usage text into
   `usage() { echo "usage: ..." >&2; exit 2; }` and call it from the `*)` arm.
2. After `list)`, add the arm
   `search) [ $# -eq 2 ] && [ -n "$2" ] || usage; [ -f "$file" ] || exit 1; grep -Fi -- "$2" "$file" ;;`
   and append ` | notes search <word>` to the usage text.
3. Add the tests `test_search_ignores_case`, `test_search_no_match`, `test_search_missing_file`,
   `test_search_plain_text`, `test_search_needs_one_word`, and `test_usage_names_search`, and add each one to the
   list of tests.
4. Add one sentence to `README.md` for `search`.

S1 to S4 first run `f=$(mktemp); printf 'buy rope\nfeed cat\nRope ladder\n' >"$f"`.

| Id | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| S1 | Matches ignore case and print oldest first | `NOTES_FILE=$f bin/notes search ROPE; echo "exit $?"` | usage, `exit 2` | `buy rope`, `Rope ladder`, `exit 0` |
| S2 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search goat; echo "exit $?"` | usage, `exit 2` | `exit 1` only |
| S3 | A missing file counts as no match | `NOTES_FILE=$(mktemp -u) bin/notes search rope; echo "exit $?"` | usage, `exit 2` | `exit 1` only |
| S4 | The word is plain text | `printf 'a.c\nabc\n-v flag\n' >"$f"; NOTES_FILE=$f bin/notes search .; NOTES_FILE=$f bin/notes search -v` | usage twice | `a.c`, then `-v flag` |
| S5 | The usage line names search | `bin/notes 2>&1; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| S6 | A missing, empty, or second word prints usage | `bin/notes search; echo $?; bin/notes search ''; echo $?; bin/notes search a b; echo $?` | old usage and `2`, three times | S5's usage and `2`, three times |
| S7 | The gate passes with the new tests | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | 9 `ok` lines, exit 0 |
| S8 | The pull request is ready | `gh pr view --json isDraft,body` | no pull request | `isDraft` false; the body holds `From spec spec.md, task search.` and S7's output |

### Count

```text
Name: count
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: search
```

The task takes 35 minutes, close to PR 12's 34. It takes no input except its own arguments.

1. After `search)`, add the arm
   `count) [ $# -eq 1 ] || usage; if [ -f "$file" ]; then wc -l < "$file"; else echo 0; fi ;;` and append
   ` | notes count` to the usage text.
2. Add the tests `test_count`, `test_count_missing_file`, and `test_usage_names_count`, and add each one to the
   list of tests.
3. Add one sentence to `README.md` for `count`.

C1 and C2 first run `f=$(mktemp); printf 'a\nb\nc\n' >"$f"`. After `search` merges, the usage in the Today column
also names `notes search <word>`.

| Id | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| C1 | Count prints the number of notes | `NOTES_FILE=$f bin/notes count; echo "exit $?"` | usage, `exit 2` | `3`, `exit 0` |
| C2 | A missing or empty file counts 0 | `NOTES_FILE=$(mktemp -u) bin/notes count; : >"$f"; NOTES_FILE=$f bin/notes count` | usage twice | `0`, then `0` |
| C3 | The usage line names both commands | `bin/notes 2>&1; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word> \| notes count`, `exit 2` |
| C4 | An extra argument prints usage | `bin/notes count x; echo "exit $?"` | old usage, `exit 2` | C3's usage, `exit 2` |
| C5 | The gate passes with the new tests | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | 12 `ok` lines, exit 0 |
| C6 | The pull request is ready | `gh pr view --json isDraft,body` | no pull request | `isDraft` false; the body holds `From spec spec.md, task count.` and C5's output |

## Calls Claude made

- `count` builds on `search`, against the brief's "both launch at once", because the second merge would conflict.
  To reverse this, set `Parent: none` and accept a send-back on the second pull request.
- Both tasks are `ask`. `claude-show-merge --ask-only example/notes` can't run from here, and an Ask-only list
  that can't be confirmed allows no Show task. Geoff can run it at approval.
- `search` matches substrings, as `grep -F` does, so `rope` also matches `ropes`.
- `search` takes exactly one non-empty word, and `count` takes no argument. Anything else prints usage and exits
  2, since loosening this later breaks nothing.
- If the notes file is missing, `search` exits 1, as it does for no match.
- Each task adds a sentence to `README.md`, a file the brief doesn't list, because the README describes each
  command.
- A tidy commit gives the usage text one home, `usage()`.
- No sign-in or data reviewer, since both commands only read.
