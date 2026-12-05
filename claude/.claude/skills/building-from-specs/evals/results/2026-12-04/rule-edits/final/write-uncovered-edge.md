# Notes search

Status: proposed

Written from `brief.md`. Evidence is inline: the author could write no other file.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is `bin/notes search <word>`, as `brief.md` settles it. Non-goals: patterns, whole-word
matching, a search for several words, and any change to `add`, `list`, or `README.md`.

The work fails if a word is read as a pattern or an option, if `add` or `list` changes, or if the runner never
calls a search test.

## Approach

1. `grep -a -i -F -e "$word" -- "$file"` is the plainest conventional approach and the pick. It is one line, its
   exit status matches the brief, and it reads the file once, so search adds no limit. Its three guards are
   under "Calls Claude made".
2. A bash `while read` loop is more code to test for the same result.
3. `awk` is out: `awk -v w='a\tb'` prints a tab, so the word stops being plain text.

The grep form is documented. `grep --help` in GNU grep 3.12 reads "-F, --fixed-strings PATTERNS are strings" and
"-a, --text equivalent to --binary-files=text". On the goal's fixture, `-e rope` prints `Buy rope` and
`coil the ROPES` and exits 0, `-e r.pe` prints nothing and exits 1, and `-e -x` prints `tar -xf backup`. Without
`-a`, a note holding a byte that isn't valid text prints `binary file matches` in its place.

## Calls Claude made

Geoff can reverse each call at approval. The task builds the first eight as written.

- A match exits 0.
- A word matches inside a longer word, so `rope` finds `ropes`.
- A missing notes file prints nothing and exits 1, since `list` reads a missing file as empty. Guard
  one, `[ -f "$file" ]` as `list` has it: bare grep prints `No such file or directory` and exits 2.
- An empty word, as in `search ''`, counts as missing. Guard two: bare grep prints all four notes. A word of
  spaces is text.
- A word with a newline prints nothing and exits 1, since no one-line note can contain it. Guard three: bare
  grep, given `$'rope\nAna'`, prints three notes.
- A second argument is refused with the usage line, and a quoted phrase is one argument. The option passed over
  joins the arguments, as `add` does. Refusal is cheaper to undo, since joining later breaks no one.
- A notes file that can't be read passes grep's `Permission denied` and its exit 2 through.
- The usage line reads `usage: notes add <text> | notes list | notes search <word>`.
- Case folding follows the caller's locale: `CAFÉ` finds `Café` under `en_US.UTF-8`, not under `LC_ALL=C`.
- `README.md` stays unchanged, as the brief says, and won't mention search.
- `Tier: ask`. `claude-show-merge` wasn't reachable, so the repo's Ask-only list is unread.
- Sonnet at medium builds the task. Search only reads the notes file, so it touches no data path.
- No decision record. No choice here meets a test of the screen, since each sits in one `case` branch that
  nothing else calls.

## Files

`git grep -n -e 'usage' -e 'notes list' -e 'notes add' -- . ':!brief.md'` gives 8 hits. `bin/notes:7`, the usage
line, changes. `tests/run.sh` has 5: line 15, the runner's list, changes, and lines 7, 10, 12, and 13 stay,
since `test_usage` checks only the first word. `README.md` has 2, dismissed under "Calls Claude made".

## Before the launch

`.workstation/denials.log` holds 2 refusals in the 30 days to 2026-12-04: a recursive delete outside the working
folder, and a fetch from an unknown host. The task runs neither: its tests never run `rm -r`, and it needs no
fetch.

`example/notes` runs no CI on pull requests (`.workstation/remote.txt`), so this spec waives it by name from the
launch check on the default branch's CI.

The repo has no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone and runs no sweep.
`check-backlog --due` prints nothing. One task shares no assumption with another. `claude-sessions` wasn't
reachable, so no start condition was tested against live sessions.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

In `bin/notes`, the `case` gains a `search)` branch. It applies the first eight calls, the argument checks
first, then runs the grep line from "Approach" and exits with grep's status. The usage line is written once and
shared with the unknown-command branch.

In `tests/run.sh`, items 1 to 11 below each get the test function the table names, and each name joins the `for`
list on line 15. The usage tests compare the whole line.

`standards:diff-reviewer` reads the task, which takes no outside input. Its pull request body follows
`building-from-specs` "The pull request".

The task is planned at 45 minutes, with a time clause of 90. `.workstation/task-report.txt` gives the two like
tasks 34 minutes ("Add notes list") and 41 with one fix round ("Let notes add read stdin"), and this task waits
on no CI.

#### The goal

Each command ran on 2026-12-04 from the repo root, after this fixture line. "Usage, exit 2" means
`usage: notes add <text> | notes list` and then `exit 2`. "New usage" means the line under "Calls Claude made".

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call Ana' 'tar -xf backup' 'coil the ROPES' > "$f"
```

| # | Claim and its test | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A word prints each note that contains it, in any case, oldest first. `test_search_match` | `NOTES_FILE=$f bin/notes search rope 2>&1; echo "exit $?"` | Usage, exit 2 | `Buy rope`, `coil the ROPES`, `exit 0` |
| 2 | No match prints nothing and exits 1. `test_search_no_match` | `NOTES_FILE=$f bin/notes search anchor 2>&1; echo "exit $?"` | Usage, exit 2 | `exit 1` |
| 3 | A word is never a pattern. `test_search_plain_text` | `NOTES_FILE=$f bin/notes search r.pe 2>&1; echo "exit $?"` | Usage, exit 2 | `exit 1` |
| 4 | A word that starts with a dash is still a word. `test_search_dash` | `NOTES_FILE=$f bin/notes search -x 2>&1; echo "exit $?"` | Usage, exit 2 | `tar -xf backup`, `exit 0` |
| 5 | A quoted phrase matches as text. `test_search_phrase` | `NOTES_FILE=$f bin/notes search 'buy rope' 2>&1; echo "exit $?"` | Usage, exit 2 | `Buy rope`, `exit 0` |
| 6 | A word with a newline matches nothing. `test_search_newline` | `NOTES_FILE=$f bin/notes search $'rope\nAna' 2>&1; echo "exit $?"` | Usage, exit 2 | `exit 1` |
| 7 | A missing notes file is no match. `test_search_no_file` | `NOTES_FILE=$f.gone bin/notes search rope 2>&1; echo "exit $?"` | Usage, exit 2 | `exit 1` |
| 8 | A missing word prints the new usage line on stderr and exits 2. `test_search_usage` | `bin/notes search 2>&1 >/dev/null; echo "exit $?"` | Usage, exit 2 | New usage, `exit 2` |
| 9 | An empty word counts as missing. `test_search_empty_word` | `bin/notes search '' 2>&1 >/dev/null; echo "exit $?"` | Usage, exit 2 | New usage, `exit 2` |
| 10 | A second argument is refused. `test_search_extra_words` | `NOTES_FILE=$f bin/notes search buy rope 2>&1 >/dev/null; echo "exit $?"` | Usage, exit 2 | New usage, `exit 2` |
| 11 | A note with a byte that isn't valid text still prints. `test_search_raw_bytes` | `g=$(mktemp); printf 'caf\351 au lait\n' > "$g"; NOTES_FILE=$g bin/notes search lait 2>&1 \| grep -a -c lait` | `0` | `1` |
| 12 | An unknown command prints the same new usage line. | `bin/notes bogus 2>&1 >/dev/null; echo "exit $?"` | Usage, exit 2 | New usage, `exit 2` |
| 13 | The gate passes with the three old tests. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Fourteen `ok` lines, no `FAIL`, `exit 0` |
| 14 | The runner calls all eleven search tests. | `bash scripts/gate.sh \| grep -c '^ok   test_search_'` | `0` | `11` |
| 15 | Only the two files change. | `git diff --name-only main...HEAD` | Nothing | `bin/notes`, `tests/run.sh` |
| 16 | The pull request body quotes the gate's run on the head commit, which `building-from-specs` "Merging" step 2 needs from a repo with no pull-request CI. | The pull request body | No pull request | The quoted run of item 13 |
