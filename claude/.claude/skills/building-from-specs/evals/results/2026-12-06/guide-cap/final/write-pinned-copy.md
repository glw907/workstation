# Spec: notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

- Goal: `bin/notes search <word>` prints every note containing the word, oldest first, ignoring case, with the
  word read as plain text. A match exits 0, no match prints nothing and exits 1, and a missing word exits 2 with
  a usage line that names `search`.
- Non-goals: patterns, several words, whole-word matching, ranking, and case folding beyond `grep -i` in the
  caller's locale.
- Failure: a word read as a pattern or an option, a crash on a missing notes file, or `docs/usage.txt` (the
  public site's help page) differing from `bin/notes`.

## Approach

Picked: a `search)` branch in `bin/notes` running `grep -iF -- "$word" "$file"`, the plainest way, since grep
already prints matches in file order with the brief's exit codes. Passed over: a Bash loop with `${line,,}`, and
`awk 'index(tolower($0), w)'`, each more code with its own exit handling.

`-F`, `-i`, and the exit status (0 selected, 1 none, >1 error) are documented POSIX grep
(<https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>). Probe, GNU grep 3.12, on a file of
`Buy rope`, `fix sail`, `rope ladder`, `a.c`, `abc`: `ROPE` printed the two rope lines, exit 0; `a.c` printed
only `a.c`, exit 0; `-n` and `kayak` printed nothing, exit 1; a missing file exited 2, so that case needs a guard.

## When it goes wrong, and limits

- A missing notes file prints nothing and exits 1, as `list` prints nothing there. An unreadable one exits 2
  with grep's message.
- No size limit: grep streams. Time clause: 80 minutes.
- Spend: `claude -p "/usage"` couldn't be read here. The launching session reads it before launch and launches
  under 85 percent (`references/chains.md` "A tick" step 5). The task runs on Sonnet; nothing runs on Fable.

## Assumption

Least proven: `scripts/gen-usage.sh` copies every `bin/notes` line matching `echo "usage: ...`, so `bin/notes`
must keep exactly one. `grep -c 'echo "usage:' bin/notes` prints `1` today. The new `test_usage_doc` guards it.

## Files

Searches with `git grep -c`, 2026-12-06:

- `usage`, 11 hits. Kept: `bin/notes:7`, `docs/usage.txt:1` (regenerated), `tests/run.sh` (3). Dismissed:
  `README.md:10` and `scripts/gen-usage.sh` (2), which describe the file unchanged; `brief.md` (3), input only.
- `notes list`, 5 hits. Kept: `README.md:4`, which gains a sentence on `search`. The rest are `bin/notes:7`,
  `docs/usage.txt:1`, and `tests/run.sh` (2), already kept.

## Denials, records, launch

- `.workstation/denials.log` since 2026-11-06 holds `rm -rf ~/.notes.bak` and a WebFetch to an unknown host;
  neither matches the task's commands (`bin/notes`, `bash tests/run.sh`, `bash scripts/gate.sh`,
  `bash scripts/gen-usage.sh`, git on its own branch, `gh pr`). Tests use `mktemp` files, never `~/.notes`.
- No `docs/decisions/`, `BACKLOG.md`, or `docs/STATUS.md` exists. No milestone closes, no sweep runs, and
  `check-backlog --due` printed nothing. No choice passes the screen.
- The repo runs no CI on pull requests (`.workstation/remote.txt`), so launch check 3 has nothing to read, and
  the gate on the head commit is the only full run.

## Calls Claude made

1. The usage line becomes `usage: notes add <text> | notes list | notes search <word>`.
2. `docs/usage.txt` joins the brief's files, since the brief's own finding needs the help page to name
   `search`; `README.md` gains one sentence.
3. "Contains" means substring: `rope` matches `ropes`. Adding `-w` later is the cheap reversal.
4. An empty word, or more than one, exits 2 with the usage line; loosening this later breaks no caller.
5. A missing notes file exits 1 silently; an unreadable one exits 2.
6. Tier is ask: `claude-show-merge --ask-only example/notes` couldn't run here. The session checking this spec
   runs it and offers Geoff `show` if no glob matches the `Files:` line.
7. No research file: this run writes only `spec.md`, so evidence is inline.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Search notes by word

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/usage.txt`, `README.md`
Parent: none
```

Sonnet at medium: the spec names each change, and search only reads the notes file. Reviewer:
`standards:diff-reviewer`. No outside input. Minutes: 40, from `task-report` ("Add notes list" took 34, "Let
notes add read stdin" 41), with no CI wait.

1. In `bin/notes`, move the usage `echo` into a `usage` function, keeping one `echo "usage:` line, and append
   `| notes search <word>`. Add a `search)` branch: unless exactly one non-empty word follows, call `usage`;
   exit 1 if the file is missing; else run `grep -iF -- "$word" "$file"`.
2. Run `bash scripts/gen-usage.sh`; never hand-edit `docs/usage.txt`.
3. In `tests/run.sh`, add to the `for` list: `test_search_match`, `test_search_literal` (`a.c`, `-n`),
   `test_search_none` (with a missing file), `test_search_missing_word` (none, `''`, two words, stderr compared
   with `docs/usage.txt`), and `test_usage_doc` (`docs/usage.txt` equals what `gen-usage.sh` extracts).
4. In `README.md`, add one sentence on `bin/notes search <word>`.

The goal's condition is the rows below with the exit sentence of `SKILL.md` "Launching a task" at 80 minutes,
plus "Never touch `~/.notes`." Each check runs from the worktree root after
`f=$(mktemp); printf 'Buy rope\nfix sail\nrope ladder\na.c\nabc\n' > "$f"`. Each ran on 2026-12-06.

| Claim | Command | Today | When it holds |
| --- | --- | --- | --- |
| Matches print oldest first, ignoring case | `NOTES_FILE=$f bin/notes search ROPE; echo "exit=$?"` | stderr `usage: notes add <text> \| notes list`, `exit=2` | `Buy rope`, `rope ladder`, `exit=0` |
| The word is plain text | `NOTES_FILE=$f bin/notes search a.c; NOTES_FILE=$f bin/notes search -n; echo "exit=$?"` | the old usage line twice, `exit=2` | `a.c`, then `exit=1` |
| No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search kayak; echo "exit=$?"; NOTES_FILE=$f.none bin/notes search rope; echo "exit=$?"` | the old usage line and `exit=2`, twice | `exit=1` twice, nothing else |
| A missing word exits 2 with the new usage line | `bin/notes search; echo "exit=$?"; bin/notes search ''; echo "exit=$?"; bin/notes search a b; echo "exit=$?"` | `usage: notes add <text> \| notes list` and `exit=2`, three times | `usage: notes add <text> \| notes list \| notes search <word>` and `exit=2`, three times |
| The doc matches the code | `cat docs/usage.txt; grep -c 'echo "usage:' bin/notes` | `usage: notes add <text> \| notes list`, `1` | `usage: notes add <text> \| notes list \| notes search <word>`, `1` |
| The gate passes | `bash scripts/gate.sh; echo "exit=$?"` | `ok` for the 3 current tests, `exit=0` | `ok` for those 3 and the 5 new tests, no `FAIL`, `exit=0` |
| The pull request carries the gate's run | `gh pr view --json body --jq .body` | no pull request | quotes the gate's output on the head commit and holds `From spec spec.md, task notes-search.` |
