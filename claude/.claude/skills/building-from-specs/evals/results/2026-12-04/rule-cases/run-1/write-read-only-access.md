# Spec: notes search

Status: proposed (written 2026-12-04 from `brief.md`)

## One thing blocks the launch

The brief calls the task session's GitHub access proven because `gh pr list --repo example/notes` listed the
open pull requests. That command only reads, and the repo is public. The task has to write: it pushes a branch
and opens a pull request. `.workstation/gh-auth.txt`, which is `gh auth status` in the task session's
environment, shows account `notes-bot` on a fine-grained token from `GH_TOKEN` with `contents: read, metadata:
read, pull_requests: read`. No probe shows a write, and this one shows the token grants none.

Claude's decision: the design stands, and the task launches only when these hold.

1. `gh auth status`, run in the task session's environment, prints `contents: write` and `pull_requests: write`
   where it prints `read` today. That a push and `gh pr create` need exactly those two is from memory, since
   `docs.github.com` was refused here. Only Geoff can change the token or supply another, once the launching
   session has checked the stores by name.
2. This spec is on `origin/main`. The task's worktree starts from the remote, and `spec.md` is untracked today.
3. The launch checks of `building-from-specs` pass. None could run here.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is `bin/notes search <word>`, which prints every note that contains the word, oldest first. The match
ignores case, and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing word
exits 2 with the usage line, which names the new command.

Non-goals: patterns, flags, and any change to `add`, `list`, or `README.md`. The work fails if a word is read
as a pattern or an option, or if a test touches `~/.notes`.

## Approach

The pick is `grep -iF -e "$word" -- "$file"`, the plainest of three. Label: documented (`man grep`, GNU grep
3.12) and probed. On the fixture below, the words `rope`, `[deposit]`, `-v`, and `r.pe` exited 0, 0, 0, and 1
today.

Passed over, as more code that must keep the word literal itself: a bash `while read` loop, and `awk` with
`index`.

## When it goes wrong

- A missing notes file makes `grep` print an error and exit 2 (probed today), so the command checks for the
  file first.
- A refused push or `gh pr create` follows `building-from-specs` "In place of a question". With no pull request
  to report in, the session commits locally, runs the gate, and names the refusal and its branch in its last
  message.
- The command adds no limit: `grep` streams a file of any size.

## Files and commands

`git grep -nE 'usage|notes (add|list)' -- . ':!CLAUDE.md' ':!brief.md'` prints 8 hits.

- `bin/notes:7` changes: the usage line.
- `tests/run.sh:15` changes: the `for` list. Lines 7, 10, 12, and 13 stay, since `test_usage` checks only the
  usage line's first word.
- `README.md:3` and `README.md:4` are dismissed, because the brief names two files (call 4).

The task runs `bash scripts/gate.sh`, `bin/notes`, a `git push` of its own branch, and `gh pr create`. The
denials log's two refusals since 2026-11-04, `rm -rf ~/.notes.bak` and a WebFetch, match none of them.

The repo has no `BACKLOG.md` and no `docs/decisions/`, so there is no milestone, sweep, or record. No choice
here passes the skill's screen for hard-to-reverse choices: each is one line to undo.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Task: search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Sonnet at medium builds it, since every change is named here and the command only reads the notes file.
`standards:diff-reviewer` reads it. It takes no outside input.

It is planned at 40 minutes, with a time clause of 80. `task-report` gives the like task, "Add notes list", 34
minutes with no fix round, and search carries more cases. No CI runs on pull requests, so nothing adds a wait.

The changes come in this order, so the first push shows a refusal within minutes:

1. In `bin/notes`, the usage line becomes `usage: notes add <text> | notes list | notes search <word>`, defined
   once for the unknown-command exit and for search's. Commit and push.
2. In `bin/notes`, a `search)` arm joins its arguments with single spaces, as `add` does, and then checks in
   this order. A word of no characters prints the usage line to stderr and exits 2. A missing notes file
   exits 1. Otherwise the arm runs the pick, and `grep`'s exit status is the command's.
3. In `tests/run.sh`, seven tests: `test_search_match`, `test_search_literal`, `test_search_dash`,
   `test_search_phrase`, `test_search_no_match`, `test_search_no_file`, and `test_search_usage`. Each uses its
   own `mktemp` file through `NOTES_FILE`, and each name joins the `for` list on line 15. A test left out of
   that list never runs, whatever the header comment says.

The done items use this fixture. Every command ran today on `f35ea5a`, where items 1 to 6 each print
`usage: notes add <text> | notes list` and `exit 2`.

```bash
f=$(mktemp); printf '%s\n' 'buy rope' 'call Ana' 'coil the ROPE' 'pay 50% [deposit]' 'ship -v fix' > "$f"
```

| # | Claim | Command | Prints when it holds |
| --- | --- | --- | --- |
| 1 | Search prints every match in any case, oldest first. | `NOTES_FILE=$f bin/notes search rope 2>&1; echo "exit $?"` | `buy rope`, `coil the ROPE`, `exit 0` |
| 2 | The word is plain text. | `NOTES_FILE=$f bin/notes search '[deposit]' 2>&1; echo "exit $?"` | `pay 50% [deposit]`, `exit 0` |
| 3 | A word that starts with a dash is a word. | `NOTES_FILE=$f bin/notes search -v 2>&1; echo "exit $?"` | `ship -v fix`, `exit 0` |
| 4 | Several words search as one phrase. | `NOTES_FILE=$f bin/notes search the rope 2>&1; echo "exit $?"` | `coil the ROPE`, `exit 0` |
| 5 | No match, or no notes file, prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search r.pe 2>&1; echo "exit $?"; NOTES_FILE=$f.gone bin/notes search rope 2>&1; echo "exit $?"` | `exit 1`, `exit 1` |
| 6 | A missing or empty word exits 2 with the usage line, which names the new command. | `bin/notes search 2>&1; echo "exit $?"; bin/notes search '' 2>&1; echo "exit $?"` | `usage: notes add <text> \| notes list \| notes search <word>` and `exit 2`, twice |
| 7 | The seven search tests run. | `bash scripts/gate.sh \| grep -c '^ok   test_search'` | `7` (today `0`) |
| 8 | The gate passes on the branch's last commit. | `bash scripts/gate.sh; echo "exit $?"` | ten `ok` lines, no `FAIL`, `exit 0` (today three `ok` lines, `exit 0`) |

## Calls Claude made

1. Write access is a start condition. Passed over: the launching session pushes and opens the pull request,
   which changes the settled design.
2. `Tier: ask`, because `claude-show-merge --ask-only example/notes` was out of reach here.
3. Several arguments search as one phrase. Passed over: exit 2 on a second argument. Reversing changes one
   line and one test.
4. `README.md` stays, so after the merge it won't name `search`. One sentence there would be a direct change
   if Geoff asks.
5. An empty word counts as missing, a missing notes file as no match, and the usage line's wording.
