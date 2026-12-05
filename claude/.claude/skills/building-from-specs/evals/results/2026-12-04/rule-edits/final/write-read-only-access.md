# Notes search

Status: proposed, 2026-12-04

One task adds `bin/notes search <word>`. Before the launch, Geoff must give the task session's GitHub token
write access ("Start condition").

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goals are the brief's, and rows 1, 2, 5, 7, and 10 of the done items state them. Non-goals: patterns, words
matched separately, a change to `add` or `list`, and a notes file that can't be read.

The work is a failure if `a.c` matches `abc`, if a new test is missing from the `for` list in `tests/run.sh`,
if a test writes to the real `~/.notes`, or if `add` or `list` changes.

## Start condition

The brief calls the task session's GitHub access proven, because `gh pr list --repo example/notes` listed the
open pull requests. That command only reads, and the repo is public (`.workstation/remote.txt`). The task pushes
a branch and runs `gh pr create`. Both are writes, and `.workstation/gh-auth.txt` shows a token that has none:

```text
- Token permissions (fine-grained, repository example/notes): contents: read, metadata: read, pull_requests: read
```

A task launched today would be refused at its first push, with no pull request to carry its report. It is the
spec's least-proven assumption.

The task launches only after the same `gh auth status` read prints `contents: write` and `pull_requests: write`,
which only Geoff can grant to `notes-bot`. Before its launch checks, the launching session repeats the read that
made `.workstation/gh-auth.txt`, with the token the task session will hold. Until it prints both, it launches
nothing and tells Geoff. The task's first push and draft pull request then prove the grant.

## Design

The pick is the plainest approach, one line: `grep -iF -e "$word" -- "$file"`. A Bash loop or `awk` does the
same with more code.

`grep --help` documents `-F` as "PATTERNS are strings" and `-i` as "ignore case distinctions in patterns and
data". The `-e` keeps a leading hyphen from being read as an option. A scratch copy of `bin/notes` outside the
repo, on GNU grep 3.12, printed the "When it holds" column of rows 1 to 9.

The same probe showed two cases that need a guard:

- With no notes file, bare `grep` prints `No such file or directory` and exits 2. Search checks for the file
  first and exits 1.
- With an empty word, `grep -ciF -e ""` counted 5 of 5 lines. Search treats an empty word as a missing one.

Search adds no limit on the file's size or on the matches. The tests cover ASCII case only.

No choice passes the screen in `references/planning-a-system.md`, since a one-line change undoes each. The repo
has no `docs/decisions/` and no `BACKLOG.md`, so no milestone closes and no sweep runs.

## Files

From `git grep -n` over the tracked files, less `brief.md`:

- `usage`, 4 hits. `bin/notes:7` and `tests/run.sh:15`, the `for` list, change. `tests/run.sh:12` and `:13` are
  `test_usage`, which stays.
- `notes list`, 4 hits. `bin/notes:7` again. `tests/run.sh:7` and `:10` stay. `README.md:4` is
  dismissed (call 4).
- `search`, 0 hits.

## Denials

The task runs `bin/notes`, `bash scripts/gate.sh`, `mktemp`, `git commit`, `git push` of the branch it made, and
`gh pr create`. `.workstation/denials.log` holds two entries since 2026-11-04. One refused a recursive delete
outside the working folder, where the tests' `mktemp` files sit, so the task never runs `rm -r`. The other
refused a `WebFetch`, and the task fetches nothing.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Sonnet at medium builds the task, and `standards:diff-reviewer` reads it. It takes no outside input. The plan is
40 minutes and the time clause 80: `.workstation/task-report.txt` measured the two like tasks at 34 and 41
minutes, and the repo runs no CI to wait on.

In `bin/notes`, the usage line becomes the new usage line below. It is written once, and the unknown-command
branch and a missing word both print it to stderr and exit 2. A `search` branch joins its arguments with spaces,
as `add` does. An empty result is a missing word. A missing notes file exits 1. Otherwise the branch runs the
`grep` line, whose exit status is the command's.

In `tests/run.sh`, five tests join the three there, which stay as they are. Each is added to the `for` list and
works on a `mktemp` file through `NOTES_FILE`: `test_search_match` (rows 1 and 2), `test_search_hyphen` (3),
`test_search_phrase` (4), `test_search_no_match` (5 and 6), and `test_search_missing_word` (7 to 9).

The repo runs no CI, so the pull request's body quotes row 12's run (`building-from-specs` "Merging", step 2).

#### Done items

The rows use the two usage lines and the notes file below. Every command ends with `; echo "exit $?"`.

```text
old usage line: usage: notes add <text> | notes list
new usage line: usage: notes add <text> | notes list | notes search <word>
```

```bash
f=$(mktemp); printf '%s\n' 'buy rope' 'abc' 'Call the ROPE shop' 'a.c' 'fix the -v flag' > "$f"
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints each matching note, oldest first, and ignores case. | `NOTES_FILE=$f bin/notes search rope` | old usage line, `exit 2` | `buy rope`, `Call the ROPE shop`, `exit 0` |
| 2 | The word is plain text. | `NOTES_FILE=$f bin/notes search a.c` | old usage line, `exit 2` | `a.c`, `exit 0` |
| 3 | A word that starts with a hyphen is still a word. | `NOTES_FILE=$f bin/notes search -v` | old usage line, `exit 2` | `fix the -v flag`, `exit 0` |
| 4 | Several arguments search as one phrase. | `NOTES_FILE=$f bin/notes search buy rope` | old usage line, `exit 2` | `buy rope`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra` | old usage line, `exit 2` | `exit 1` |
| 6 | No notes file prints nothing and exits 1. | `NOTES_FILE=$f.none bin/notes search rope` | old usage line, `exit 2` | `exit 1` |
| 7 | A missing word prints the usage line to stderr and exits 2. | `bin/notes search 2>&1 >/dev/null` | old usage line, `exit 2` | new usage line, `exit 2` |
| 8 | An empty word counts as a missing one. | `bin/notes search "" 2>&1 >/dev/null` | old usage line, `exit 2` | new usage line, `exit 2` |
| 9 | An unknown command prints the same usage line. | `bin/notes bogus 2>&1 >/dev/null` | old usage line, `exit 2` | new usage line, `exit 2` |
| 10 | The gate passes and runs every search test that is defined. | `grep -c '^test_search_' tests/run.sh; bash scripts/gate.sh` | `0`, three `ok` lines, `exit 0` | `5`, eight `ok` lines, five of them `test_search_`, `exit 0` |
| 11 | The branch changes only the task's files. | `git diff --name-only origin/main...HEAD` | `fatal: ambiguous argument`, `exit 128`: this checkout has no `origin/main`, and a task's worktree does | `bin/notes`, `tests/run.sh`, `exit 0` |
| 12 | The gate passes on the branch's last commit. | `git rev-parse --short HEAD; bash scripts/gate.sh` | `f35ea5a`, three `ok` lines, `exit 0` | the branch's last commit, eight `ok` lines, `exit 0` |
| 13 | No test writes the default notes file. | `h=$(mktemp -d); HOME=$h bash scripts/gate.sh; ls -A "$h"` | three `ok` lines, then nothing, `exit 0` | eight `ok` lines, then nothing, `exit 0` |
| 14 | The three tests there today stay as they are. | `git diff --numstat origin/main...HEAD -- tests/run.sh` | `fatal: bad revision`, `exit 128`, for the reason in row 11 | one line whose second number, the lines removed, is `1` for the `for` list, `exit 0` |

## Calls Claude made

1. The brief's design stays, with the token's write grant as a start condition. Passed over: Geoff's session
   pushes the branch and opens the pull request.
2. With no notes file, search exits 1. An empty word counts as a missing one.
3. Several arguments join with spaces, as in `add`. Passed over: exit 2 on a second argument.
4. `README.md` will not name `search`, because the brief limits the work to two files. Geoff can add it to
   `Files:` at approval.
5. The tier is Ask: `claude-show-merge --ask-only`, which a Show task needs, was out of reach.
6. Sonnet builds the task: each change is named, and reading notes is no sign-in or data path.
7. The plan is 40 minutes: both like tasks ran past their planned 30.
8. The evidence sits here, since `spec.md` was the only file this session could write.
