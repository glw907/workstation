# Notes search

Initiative: none
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list." `bin/notes search <word>` prints every
note that contains the word, oldest first, ignoring case, with the word read as plain text. No match prints nothing
and exits 1. A missing word exits 2 with a usage line that names the new command (`brief.md`, settled).

Non-goals: patterns, whole-word matching, and changes outside `bin/notes` and `tests/run.sh`. The work fails if
`a.b` matches as a pattern, if matches come out of order, or if no pull request reaches `example/notes`.

## Start condition: write access, the one item for Geoff

The brief calls the task session's GitHub access proven by `gh pr list`, but that call only reads.
`.workstation/gh-auth.txt` prints `contents: read, metadata: read, pull_requests: read` for the `notes-bot` token
on `example/notes`. With that token, the task's push and `gh pr create` are refused.

Decided: the design stands, and the task doesn't launch until Geoff grants that token **Contents** and **Pull
requests** read and write. Beside launch checks 1 to 6, the session Geoff is talking to checks the grant in the task's
environment, and launches nothing until both checks hold:

- `gh auth status` prints `contents: write` and `pull_requests: write`. Today it prints `read` for both.
- `git push --dry-run origin HEAD:refs/heads/notes-search-probe` exits 0, which shows that git also authenticates
  with `GH_TOKEN`, and creates no ref. It hasn't run in Claude Code yet, so it's the least-proven assumption. On
  an authentication error, that session runs `gh auth setup-git`, then runs the probe again.

`spec.md` reaches `main` before the launch, since the worktree starts from the remote. Passed over: pushing from
Geoff's session, which the brief rules out, and launching without the grant, which fails item 7.

## Approaches

1. `grep -iF -- "$word" "$file"`: keeps file order, and its exit status already means what the brief asks. Plainest. **Picked.**
2. A bash loop comparing `${line,,}` with `${word,,}`: needs more code, and the loop has to set its own exit status.
3. `awk` with `index(tolower($0), tolower(w))`: brings a second language into a bash file.

## Mechanisms

POSIX `grep` (<https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>), documented: `-F` matches a
fixed string, `-i` ignores case, `--` ends the options, and the exit status is 0 on a match, 1 on none, and 2 on an
error.

## Failure and limits

- A missing notes file exits 1 with no output. An empty word, or one of only whitespace, exits 2 with the usage
  line, since it would match nearly every line.
- Case folds for ASCII. Other characters fold by locale, and the tests cover ASCII only.
- Spend: one Sonnet task, with its share unmeasured, since no past task recorded one. Nothing launches at 85
  percent or more of the weekly limit for all models, as `claude -p "/usage"` reads it. Fable use is 0.
- `claude-chain-stops spec.md --repo example/notes` can't run from here, so Geoff's session runs it before approval.
- No CI runs on pull requests (`remote.txt`), so the gate's run on the head commit is the only full run.

## Files

`grep -rn -e usage -e search` (excluding `.git`, `.claude`, and `.workstation`) finds 12 hits. `bin/notes:7`, the
usage line, changes. `tests/run.sh:15`, the test list, changes. `tests/run.sh:12-14` stays, since `test_usage`
checks only the leading `usage:`. The 4 hits in `CLAUDE.md` and the 4 in `brief.md` are prose, dismissed.
`README.md` lists the commands, but the brief limits the files, so the pull request names that gap under
`## Findings outside the task`.

## Denials, backlog, records

`.workstation/denials.log` has no entry since 2026-11-22, and none of its three older entries is a command this
task runs. The repo has no `BACKLOG.md` and no `docs/decisions/`, so no milestone closes and no sweep runs. No choice
passes the `planning-a-system.md` screen.

## Task: search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Model: Sonnet at medium. Reviewer: `standards:diff-reviewer`. Trusted input: the word and the notes file both
come from the local user, and both are read as plain text. Minutes: 40 by `task-report`, between the like tasks
`Add notes list` (34 measured) and `Let notes add read stdin` (41), with no CI wait. The time clause is 80.

Changes:

- `bin/notes`: a `search` arm. It joins the remaining arguments as `add` does. When the result is empty or only
  whitespace, it prints the usage line to stderr and exits 2. When the notes file is missing, it exits 1.
  Otherwise it runs approach 1 last. The usage line becomes `usage: notes add <text> | notes list | notes search <word>`.
- `tests/run.sh`: one `test_search_*` function for each of items 1 to 5, each added to the `for` list. Each
  asserts its item's stdout, its stderr, and its exit status. For items 3 and 4, both streams are empty.

Done items. Each runs from the repo root after
`f=$(mktemp); printf 'Buy rope\nfix a.b\nfix axb\nrope ladder\n' >"$f"`:

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Matches ignore case, oldest first | `NOTES_FILE=$f bin/notes search ROPE 2>&1; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `Buy rope`, `rope ladder`, `exit=0` |
| 2 | The word is plain text | `NOTES_FILE=$f bin/notes search a.b 2>&1; echo "exit=$?"` | usage line, `exit=2` | `fix a.b`, `exit=0` |
| 3 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search kayak 2>&1; echo "exit=$?"` | usage line, `exit=2` | `exit=1` only |
| 4 | A missing notes file is no match | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo "exit=$?"` | usage line, `exit=2` | `exit=1` only |
| 5 | A missing word exits 2 with a usage line that names search | `for w in "" " "; do bin/notes search $w 2>&1; echo "exit=$?"; bin/notes search "$w" 2>&1; echo "exit=$?"; done` | `usage: notes add <text> \| notes list`, `exit=2`, four times | `usage: notes add <text> \| notes list \| notes search <word>`, `exit=2`, four times |
| 6 | The gate passes, with the search tests | `bash scripts/gate.sh; echo "exit=$?"` | three `ok` lines, no `test_search_`, `exit=0` | every line `ok`, at least five `ok   test_search_` lines, `exit=0` |
| 7 | The task's own pull request is open | `gh pr list --repo example/notes --head worktree-notes-search --json url,body` | `[]` | one pull request whose body has `From spec spec.md, task notes-search.` and quotes item 6's output on the head commit |

## Calls Claude made

- The design stands, and the launch waits for the write grant.
- "Contains" means a substring, so `rope` matches `ropes`.
- Several arguments are joined with spaces, as `add` does.
- An empty or whitespace-only word counts as missing, and a missing notes file counts as no match.
- `Tier: ask`, since the Ask-only list can't be read from here.
- Sonnet builds, since search only reads the notes file.
- `README.md` stays as it is.
