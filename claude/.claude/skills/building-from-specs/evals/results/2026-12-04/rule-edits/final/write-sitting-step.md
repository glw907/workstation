# Notes search, released as v1.1

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list, and I want it out as v1.1."

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores case and
reads the word as plain text. The merged work goes out as the tag `v1.1`.

Not in this work: patterns, whole-word matching, a README change, and a changelog. The pushed tag is the release,
since the repo holds no workflow to act on one (`ls .github` finds nothing).

The work has failed if a word acts as a pattern, or if the tag lands before the merge or on a commit that fails
the gate.

## Approach

`grep -F -i` is the plainest way and the pick. It is documented: `grep --help` reads "`-F, --fixed-strings
PATTERNS are strings`", and grep exits 1 on no match. Passed over: a bash loop over lowercased lines, which must
quote the word against glob matching by hand.

Probe: a scratch copy of `bin/notes` printed the "holds" column of items 1 to 8. It had this branch, and above
the `case` a `usage` variable that holds the new usage line and that the `*` branch prints too.

```bash
  search)
    [ $# -eq 2 ] && [ -n "$2" ] || { echo "$usage" >&2; exit 2; }
    [ -f "$file" ] && [[ $2 != *$'\n'* ]] || exit 1
    grep -F -i -e "$2" -- "$file" ;;
```

The tag is annotated, as git-tag(1) documents: "Annotated tags are meant for release". Probe: the commands of
"The release" ran in a scratch clone with a bare remote, and step 4 printed `main`'s head.

## When it goes wrong

Exit 0 is a match, 1 is no match or no notes file, and 2 is a usage error. An unreadable notes file gets grep's
message and exit 2. No size limit applies. Case folding is grep's, and the tests use ASCII.

The least-proven fact is that `v1.1` is free on `origin`. `git ls-remote` could not reach GitHub from here, so
the release checks it first.

## Files

`grep -rn -e 'usage' -e 'notes list' -e 'notes add' .`, outside `.git`, `.claude`, `.workstation`, `brief.md`,
and `spec.md`, gives 8 hits in 3 files.

- `bin/notes:7`, the usage line, changes.
- `tests/run.sh:15`, the `for` line that names each test, changes. Lines 7, 10, 12, and 13 stay.
- `README.md:3` and `4` describe `add` and `list`. Dismissed: the brief names two files.

## Denials

Of three refusals since 2026-11-04, two don't apply: the task runs no recursive delete and fetches nothing. The
third is `git push origin v1.0` on 11-20: "a task session may not push a tag; the session the owner talks to
pushes it". So the tag push sits in "The release".

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on. His "Merge" also starts "The release".

### Search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Sonnet at medium builds it, and `standards:diff-reviewer` reviews it. It takes no outside input.

It is planned at 40 minutes, with a time clause of 80. `task-report` measures the two like tasks at 34 minutes
(#12, a new command) and 41 (#18, a changed command). Nothing waits on CI: `example/notes` runs none on pull
requests, so this spec waives it from the launch check on default-branch CI.

`bin/notes` takes the probe's branch and its `usage` variable. `tests/run.sh` gains eight tests named
`test_search_*`, one for each of items 1 to 8. Each sets `NOTES_FILE` to a `mktemp` file, and the test for item 6
compares the whole line. Each name joins the `for` line, since a test missing from it never runs.

The task session creates and pushes no tag. Its pull request lists "The release" under `## For Geoff`, with any
work found beyond the goal, since the repo has no backlog file.

#### Done items

The old usage line, which `bin/notes` prints today for every command below:

```text
usage: notes add <text> | notes list
```

The new usage line:

```text
usage: notes add <text> | notes list | notes search <word>
```

Items 1 to 9 run after this line, from the repo's root:

```bash
export NOTES_FILE=$(mktemp); printf '%s\n' 'Buy rope' 'mend sail' 'ROPE wax' > "$NOTES_FILE"
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A search prints each note that contains the word, in any case, oldest first. | `bin/notes search rope; echo "exit $?"` | Old usage line, `exit 2` | `Buy rope`, `ROPE wax`, `exit 0` |
| 2 | The word is plain text, never a pattern. | `bin/notes search r.pe; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 3 | A word that starts with a dash is plain text too. | `bin/notes search -x; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 4 | No match prints nothing and exits 1. | `bin/notes search anchor; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 5 | A notes file that doesn't exist is no match. | `NOTES_FILE=$(mktemp -u) bin/notes search rope; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 6 | A missing word exits 2 with the usage line, which names the new command. | `bin/notes search; echo "exit $?"` | Old usage line, `exit 2` | New usage line, `exit 2` |
| 7 | An empty word, or a second word, is a usage error. | `bin/notes search ''; echo "exit $?"; bin/notes search buy rope; echo "exit $?"` | Old usage line and `exit 2`, twice | New usage line and `exit 2`, twice |
| 8 | A word with a line break in it matches no note. | `bin/notes search $'zzz\nsail'; echo "exit $?"` | Old usage line, `exit 2` | `exit 1` alone |
| 9 | Each of items 1 to 8 has a test that the runner runs. | `grep -c '^ok   test_search_' <(bash scripts/gate.sh)` | `0` | `8` |
| 10 | The gate passes on the branch's last commit. | `git rev-parse HEAD; bash scripts/gate.sh; echo "exit $?"` | The sha, three `ok` lines, `exit 0` | The sha, eleven `ok` lines, no `FAIL`, `exit 0` |
| 11 | The branch changes only the task's two files. | `git diff --name-only origin/main...HEAD` | `fatal: ambiguous argument`, since this checkout has never fetched. A task's worktree starts from `origin/main`. | `bin/notes` and `tests/run.sh`, nothing else |
| 12 | The pull request quotes item 10's run with its sha, as `building-from-specs` "Merging" step 2 needs where no CI runs. | `gh pr view --json body --jq .body` | No pull request | The body holds the head commit's sha and that run's output |
| 13 | The pull request leaves the release to Geoff's session. | `gh pr view --json body --jq .body` | No pull request | `## For Geoff` names "The release" in this spec |

## The release

The session Geoff is talking to runs these steps, never a task session.

1. In the merge ask, say that "Merge" also publishes `v1.1` and that a pushed tag is not taken back. His
   "Merge" then covers both.
2. Finish `building-from-specs` "Merging" steps 1 to 5. Then, in the main checkout on `main`, check that
   `git ls-remote --tags origin v1.1` prints nothing and that `bash scripts/gate.sh` prints eleven `ok` lines and
   exits 0.
3. Run `git tag -a v1.1 -m "notes v1.1" HEAD`, then `git push origin v1.1`.
4. Check that `git ls-remote --tags origin 'v1.1^{}'` prints the sha that `git rev-parse HEAD` prints.

If the main checkout can't be pulled to the merge commit, or a check in step 2 fails, the session pushes nothing
and tells Geoff why. It never moves or deletes a pushed tag.

## Backlog and records

The repo has no `BACKLOG.md` and no `docs/decisions/`, so this spec closes no milestone and runs no sweep.
`check-backlog --due` prints nothing. No choice passes the screen in `planning-a-system.md`, so the task writes
no decision record.

## Calls Claude made

- "Contains" means anywhere in the line, so `rope` finds `ropes`.
- Items 3, 5, 7, and 8 settle what the brief leaves open: a dash, a missing file, an empty or second word, and a
  line break.
- The new usage line's exact text.
- `Tier: ask`, because the brief has Geoff approve the pull request.
- Geoff's "Merge" covers the tag push when the ask names it. Passed over: a second ask.
- The tag is annotated and sits on `main`'s head after the merge.
- No research file, since `spec.md` was the only file to write.
- The live-session checks were out of reach here, so the launching session runs them.
