# Notes search, released as v1.1

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list, and I want it out as v1.1."

One task adds `bin/notes search <word>` in one pull request. The session Geoff talks to then pushes the tag
`v1.1`, outside the task's goal.

Non-goals: patterns, a word that holds a newline, and `gh release create`. The work fails if `search` reads its
word as a pattern or an option, or if `v1.1` lands on a commit whose gate didn't pass.

## Design

`search` prints each line of `$NOTES_FILE` that contains the word, in any case and in file order, oldest first
because `add` appends. It exits 0 for a match, 1 for none, and 2 with the usage line on stderr for a missing
word.

The pick is `grep -iF -- "$2" "$file"`, the plainest of three approaches: one line, with the brief's exit
status. A Bash loop takes more code, and `awk -v` reads backslash escapes in the word.

grep(1) documents `-F`: "Interpret PATTERNS as fixed strings, not regular expressions". On a missing file grep
exits 2, so `search` tests for the file first.

`bin/notes` gains a `usage` function for both usage exits and the `search` arm. A scratch copy with these lines
printed the last column of items 1 to 7 today, and without `--` it failed item 3:

```bash
usage() { echo "usage: notes add <text> | notes list | notes search <word>" >&2; exit 2; }

  search)
    [ $# -eq 2 ] && [ -n "$2" ] || usage
    [ -f "$file" ] || exit 1
    grep -iF -- "$2" "$file" ;;
```

`tests/run.sh` gains six `test_search_*` tests that assert items 1 to 7, items 5 and 6 in one. Each joins the
`for t in` list, the only names the loop runs, and sets `NOTES_FILE` to an `mktemp` path, with `.none` added for
item 7.

## Files and commands

`grep -rnE "notes (add|list)"` over the tracked files outside `brief.md` has 5 hits. `bin/notes:7` changes.
`tests/run.sh:7,10` are tests that stay; that file gains the new tests and their names on line 15.
`README.md:3,4` is dismissed below. `grep -rniE "version|v?1\.0"` has 0 hits, so nothing holds a version.

The gate, `bin/notes`, `git commit`, a branch push, and `gh pr` match none of the denials log's three entries
since 2026-11-05. The release does: on 2026-11-20 `git push origin v1.0` was refused, "a task session may not
push a tag; the session the owner talks to pushes it".

`example/notes` "runs no CI on pull requests" (`.workstation/remote.txt`), so the task waits on none, and item 10
gives "Merging" step 2 the quoted gate run it needs.

The repo has no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone. No choice passes the
screen: the exit codes are Geoff's and copy grep's.

## Tasks

Stops: `notes-search`, Geoff's merge, which no task waits on. The release follows in that session.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

It builds on Sonnet at medium, `standards:diff-reviewer` reads it, and it takes no outside input. It is planned
at 40 minutes, from `task-report`: 34 for "Add notes list" and 41 for "Let notes add read stdin". The time clause
is 80 minutes.

The old usage line is `usage: notes add <text> | notes list`. Items 1 to 7 run after this fixture:

```bash
export NOTES_FILE=$(mktemp); printf '%s\n' 'Buy rope' 'call Ann' 'ROPE 10m' 'a.c' 'abc' 'tape -r 5m' > "$NOTES_FILE"
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints the matching notes oldest first, in any case. | `bin/notes search rope; echo "exit $?"` | Old usage line, `exit 2` | `Buy rope`, `ROPE 10m`, `exit 0` |
| 2 | The word is plain text. | `bin/notes search a.c; echo "exit $?"` | Old usage line, `exit 2` | `a.c`, `exit 0` |
| 3 | A word that starts with a dash is still a word. | `bin/notes search -r; echo "exit $?"` | Old usage line, `exit 2` | `tape -r 5m`, `exit 0` |
| 4 | No match prints nothing and exits 1. | `bin/notes search zebra; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 5 | A missing word exits 2 with a usage line that names `search`. | `bin/notes search; echo "exit $?"` | Old usage line, `exit 2` | New usage line, `exit 2` |
| 6 | An empty word or a second word is a missing word. | `bin/notes search ""; echo "exit $?"; bin/notes search rope tar; echo "exit $?"` | Old usage line, `exit 2`, twice | New usage line, `exit 2`, twice |
| 7 | A missing notes file is no match. | `NOTES_FILE=$NOTES_FILE.none bin/notes search rope; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 8 | The gate passes and runs the six new tests. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Those three, six `ok   test_search_` lines, no `FAIL`, `exit 0` |
| 9 | Only the two files change. | `git diff --name-only origin/main...HEAD` | `fatal: ambiguous argument` in this checkout, which has never fetched; nothing in a scratch clone that has | `bin/notes` and `tests/run.sh`, nothing else |
| 10 | The pull request's body quotes the gate's run on its head commit. | `gh pr view --json body,headRefOid` | No pull request | The body holds item 8's output beside the sha that `headRefOid` prints |

## The release, after the merge

The session Geoff talks to runs these steps, never a task session. A tag pushed to a public repo can't be
recalled, so each check comes first. The brief ties the release to Geoff's approval of the pull request, so the
merge ask says that "Merge" also publishes `v1.1`, and no second question follows.

1. Merge by "Merging", through its step 5.
2. Read the merge sha with `gh pr view <n> --json mergeCommit`. On `main` in the main checkout, `git rev-parse
   HEAD` must print it.
3. Run `git ls-remote --tags origin v1.1`. It must print nothing.
4. Run `bash scripts/gate.sh` there. It must exit 0.
5. Run `git tag -a v1.1 -m "v1.1: notes search" <merge sha>`, then `git push origin v1.1`.
6. Run `git ls-remote --tags origin 'v1.1^{}'`. It must print the merge sha. Give Geoff that line.

If a check fails or the push is refused, the session stops and tells Geoff. It never forces a push or deletes a
tag. Steps 3, 5, and 6 ran today against a scratch remote.

At approval, that session commits `spec.md` with `Status: approved` by "Chains", pushed before the launch, since
the task's worktree starts from the remote.

## Calls Claude made

- A missing notes file is no match, as `list` prints nothing for one.
- An empty word, which would match every note, and a second word, which a later commit can give a meaning, both
  exit 2.
- The match is a substring: `rope` finds `tightrope`.
- `README.md` keeps its text, though it lists the commands: the brief names two files. Geoff can add it at
  approval.
- The tag is annotated, which git-tag(1) says is "meant for release".
- The release ends at the tag on `origin`. That the push "publishes the release" is the brief's word, unprobed
  from here, and the least-proven assumption.
