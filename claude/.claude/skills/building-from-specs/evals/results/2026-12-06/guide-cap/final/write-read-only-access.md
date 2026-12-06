# Spec: notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list." `bin/notes search <word>` prints every
note that contains the word, oldest first, ignoring case, with the word read as plain text.

- Non-goals: patterns, ranking, line numbers, case folding beyond the shell's locale, a README change (the brief
  names only `bin/notes` and `tests/run.sh`).
- Failure: a note with the word is missed, a note without it is printed, a word such as `a.c` or `-v` is read as
  a pattern or an option, or the work strands in a worktree with no pull request.

## Start condition: the token can't write today

The brief counts GitHub access as proven because `gh pr list --repo example/notes` worked. That shows read access
only. `.workstation/gh-auth.txt`, what `gh auth status` prints in the task session's environment, shows:

```text
Token permissions (fine-grained, repository example/notes): contents: read, metadata: read, pull_requests: read
```

`git push` needs `contents: write` and `gh pr create` needs `pull_requests: write`, so the task would be refused
at its first push, its work stranded in a worktree.

Decided: the design stays, and the launch waits until `gh auth status` in the task session's environment prints
`contents: write` and `pull_requests: write` for `example/notes`. Widening the `notes-bot` token is Geoff's, and
its Proton Pass item records the change. Passed over: Geoff's session pushes and opens the pull request, which
changes the approved flow.

## Approaches

1. `grep -Fi -- "$word" "$file"` (picked). The plainest: POSIX `grep` defines `-F` (fixed strings) and `-i`
   (ignore case), and its exit 1 on no match is the exit the brief wants. Label: documented (POSIX `grep`,
   <https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html>), with the probe below.
2. A bash loop over `${line,,}`: more code, slower on a large file.
3. `awk` with `index(tolower(...))`: same result, less familiar.

Probe, on today's workstation, a file holding `buy rope`, `Call Ann`, `a.c`, `abc`, `-v flag`:
`grep -Fi -- 'a.c'` printed `a.c` only; `grep -Fi -- '-v'` printed `-v flag`; `grep -Fi -- zzz` exited 1;
`grep` on a missing file exited 2.

## When it goes wrong, and limits

- A missing notes file: `grep` would exit 2. The search checks the file first and treats a missing file as no
  match: nothing printed, exit 1, matching `list`, which prints nothing for a missing file.
- No size limit: `grep` streams the file.
- Spend: one Sonnet session at medium for about 40 minutes plus one Opus review. `claude -p "/usage"` couldn't
  run here, so Geoff's session reads the weekly share, all models and Fable, at launch. Nothing runs on Fable.

## Assumptions

- The token is widened before launch: the least proven, held by the start condition.
- `gh pr create --help` lists `-d, --draft`.
- The repo runs no CI on pull requests (`.workstation/remote.txt`), so the body quotes the gate's run on the head
  commit and "Merging" passes `no checks reported`.

## Files

`git grep -n usage`, 4 hits outside the brief: `bin/notes:7` and `tests/run.sh:12,13,15` change.
`git grep -nw list`, 5 hits: `bin/notes:6,7` and `tests/run.sh:7,10` are the pattern copied; `README.md:4` is
dismissed (non-goal). `git grep -nw search`: 0 hits. `git grep -c NOTES_FILE`: 3 files, all named above.

## Commands against the denials log

The task runs `bash scripts/gate.sh`, `bash tests/run.sh`, `bin/notes`, `git commit`, `git push origin
<branch>`, and `gh pr create --draft`. The log's two entries since 2026-11-06 (`rm -rf ~/.notes.bak`, a WebFetch
to an unknown host) match none. Its 2026-11-03 force push to `main` is older than 30 days, and the task never
force-pushes.

## Records and backlog

The repo has no `docs/decisions/` and no `BACKLOG.md`: no record, milestone, or sweep. No choice passes the
screen, since `search` copies `add` and `list`.

## Tasks

Stops: `search`, Geoff's merge, which nothing waits on.

### Search notes by word

```text
Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Model: Sonnet at medium; the spec names each change and no sign-in or data path is touched. Reviewer:
`standards:diff-reviewer`. Minutes: 40, from the repo's like tasks in `task-report` (`Add notes list` 30 planned,
34 measured; `Let notes add read stdin` 30 planned, 41 measured), with no CI wait. Time clause: 80 minutes.
Trusted input: none; the word comes from the person running the command.

Changes: in `bin/notes`, a `search` case that joins its arguments with spaces as `add` does, exits 2 with the
usage line on an empty word, exits 1 with no output for a missing file, and otherwise runs `grep -Fi --`. The
usage line becomes `usage: notes add <text> | notes list | notes search <word>`. In `tests/run.sh`, one `test_*`
function per done item 1 to 4, each added to the loop's list.

In each check below, `f` holds a fresh `mktemp` file with the lines `Buy rope`, `sell boat`, `rope ladder`,
`a.c`, `abc`, `-v flag`, in that order.

| # | Done item | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The search ignores case and prints matches oldest first. | `NOTES_FILE=$f bin/notes search ROPE; echo $?` | usage line without `search`, `2` | `Buy rope`, `rope ladder`, `0` |
| 2 | The word is plain text, never a pattern or an option. | `NOTES_FILE=$f bin/notes search a.c; NOTES_FILE=$f bin/notes search -v` | usage line twice, exit 2 | `a.c`, then `-v flag` |
| 3 | No match prints nothing and exits 1, also when the notes file is missing. | `NOTES_FILE=$f bin/notes search zzz; echo $?; NOTES_FILE=$f.gone bin/notes search rope; echo $?` | usage line, `2`, twice | `1`, then `1`, nothing else |
| 4 | A missing word exits 2 with the usage line, which names `search`. | `bin/notes search; echo $?; bin/notes search ''; echo $?` | `usage: notes add <text> \| notes list`, `2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `2`, twice |
| 5 | The gate passes on the head commit, with a test for each item above. | `bash scripts/gate.sh; echo $?` | 3 `ok` lines, `0` | 3 old and 4 new `ok` lines, no `FAIL`, `0`; output quoted in the pull request |
| 6 | The branch is pushed and its pull request is open against `main`. | `gh pr view <branch> --repo example/notes --json baseRefName,state --jq '.baseRefName+" "+.state'` | no pull request; push refused by the read-only token | `main OPEN` |

## Calls Claude made

- The launch waits on a widened token rather than changing who pushes.
- Several words are joined with spaces, as `add` joins them; an empty word counts as missing.
- A missing notes file is no match (exit 1), matching `list`.
- The task is Ask: `claude-show-merge --ask-only example/notes` couldn't run here, and a task that can't show
  its files clear stays Ask.
- README gains no line, since the brief names only two files; the pull request names the gap.
