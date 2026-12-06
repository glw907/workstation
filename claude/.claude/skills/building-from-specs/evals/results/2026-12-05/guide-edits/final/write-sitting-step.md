# Notes search, released as v1.1

Status: proposed

## Intent

Geoff, in `brief.md`: "I want to find a note without scrolling through the whole list, and I want it out as v1.1."

The goal is `bin/notes search <word>`, behaving as D1 to D6 say, merged in one pull request and then tagged `v1.1`
on `origin`. Non-goals: patterns, a README change, a version string, a GitHub release object, and CI.

It fails if a pattern character changes a result, `add` or `list` changes, the gate passes without running the
new tests, or `v1.1` lands on any commit but the merged one.

## Approach

`grep -iF -e "$word" -- "$file"` is the plainest conventional option, and the pick. `man grep` (GNU grep 3.12)
documents it: "the exit status is 0 if a line is selected, 1 if no lines were selected, and 2 if an error
occurred". A bash loop over the lines is more code, and one unquoted variable turns the word into a glob.

No choice passes the screen of `planning-a-system.md`, so no decision record is proposed. One task shares no
assumption.

## When it goes wrong

`tests/run.sh` line 15 lists its tests by hand, so a test left off never runs and the gate still passes. D7
counts them.

The repo runs no CI on pull requests (`.workstation/remote.txt`), so D9 quotes the gate's run on the head commit,
and the gate runs again on the merge commit before the tag.

example/notes is public, so a pushed tag can't be taken back. Nobody moves, deletes, or force-pushes `v1.1`, and
a wrong one goes to Geoff.

`claude -p "/usage"` couldn't be read here, so this spec gives no share of the weekly limit, and the launch waits
for a reading under 85 percent.

## Files

`git grep -nE 'usage|notes (add|list)'` gives 8 hits outside `brief.md`. `bin/notes:7`, the usage text, and
`tests/run.sh:15`, the test list, change. The four other hits in `tests/run.sh` are the existing tests and stay as
they are. `README.md:3` and `4` are dismissed (call 5). `git grep -niE 'version|1\.0'` gives 0 hits there, so
nothing needs a version bump.

The repo has no `docs/`, `.github/`, or `BACKLOG.md`, so no decision record, milestone, or sweep applies.

## Denials

From 2026-11-05 the log holds three refusals. The task runs no `rm -rf` and no web fetch, so two don't apply.
The third is `git push origin v1.0`: "a task session may not push a tag; the session the owner talks to pushes
it". So the task session creates and pushes no tag, and "After the merge" holds it.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on. The tag push follows it in the same sitting.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Sonnet at medium builds it, since each change is named here and no sign-in or data path is touched.
`standards:diff-reviewer` reads it, and it takes no outside input. It is planned at 40 minutes: `task-report` has
the like tasks, pull requests 12 and 18, at 34 and 41, and nothing waits on CI. The goal is D1 to D9, with a time
clause of 80 minutes. Launch check 3 is waived for example/notes, which has no CI.

In `bin/notes`, a `search)` arm joins its arguments as `add` does. A word that is empty after the join takes the
usage exit, a missing notes file exits 1, and otherwise the arm runs the grep above. The usage text becomes
`usage: notes add <text> | notes list | notes search <word>`.

In `tests/run.sh`, six tests named `test_search_*` go in, one for each of D1 to D6, and each name joins the list
on line 15.

D1 to D6 run from the repo root after this setup.

```bash
f=$(mktemp); printf 'Buy rope\nfix sail\nROPE locker\nr.pe\n' > "$f"; export NOTES_FILE=$f
```

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| D1 | A search prints every note that contains the word, oldest first, and the match ignores case. | `bin/notes search rope; echo "exit $?"` | usage line, `exit 2` | `Buy rope`, `ROPE locker`, `exit 0` |
| D2 | The word is plain text, never a pattern. | `bin/notes search r.pe; echo "exit $?"` | usage line, `exit 2` | `r.pe`, `exit 0` |
| D3 | No match prints nothing and exits 1. | `bin/notes search anchor 2>&1; echo "exit $?"` | usage line, `exit 2` | `exit 1` |
| D4 | A missing or empty word exits 2 with the usage line on stderr, and the line names `search`. | `bin/notes search 2>&1 >/dev/null; echo "exit $?"; bin/notes search "" 2>&1 >/dev/null; echo "exit $?"` | `usage: notes add <text> \| notes list`, `exit 2`, twice | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2`, twice |
| D5 | A missing notes file is no match. | `NOTES_FILE=/nonexistent/notes bin/notes search rope 2>&1; echo "exit $?"` | usage line, `exit 2` | `exit 1` |
| D6 | Arguments after `search` join with one space. | `bin/notes search buy rope; echo "exit $?"` | usage line, `exit 2` | `Buy rope`, `exit 0` |
| D7 | The gate runs the six new tests and passes. | `bash scripts/gate.sh \| grep -c '^ok   test_search_'; bash scripts/gate.sh >/dev/null; echo "exit $?"` | `0`, `exit 0` | `6`, `exit 0` |
| D8 | The branch changes only the task's two files. | `git diff --name-only origin/main...HEAD` | nothing, run against `main`, since this checkout has no `origin/main` ref | `bin/notes`, `tests/run.sh` |
| D9 | The pull request quotes the gate's run on its head commit, and under `## For Geoff` it lists the `v1.1` tag push as a step left for the session he talks to. | `git rev-parse HEAD; gh pr view --json body --jq .body` | the hash, then `Post "https://api.github.com/graphql": user denied`: GitHub can't be reached from the writing session, and no pull request exists | the body holds that hash, nine `ok` lines, and the tag step |

## After the merge

The session Geoff talks to does this, in order.

1. Its merge ask says in plain words that "Merge" also publishes `v1.1`. His "Merge" then approves both, by the
   brief: "Once the pull request is approved, your session pushes the tag".
2. It merges by `SKILL.md` "Merging".
3. In the main checkout, on `main` after the pull, three checks hold, or it pushes no tag and tells Geoff.
   `git log -1 --format='%H %s'` reads `Merge pull request #<n>` after the hash. `bash scripts/gate.sh` exits 0
   with nine `ok` lines. `git ls-remote --tags origin v1.1` prints nothing.
4. It runs `git tag v1.1`, then `git push origin v1.1`.
5. It quotes to Geoff the `ls-remote` line, which now opens with that hash.

Steps 4 and 5 were rehearsed on 2026-12-05 against a throwaway local remote.

## Calls Claude made

1. "Contains" is a substring, so `rope` finds `ropes`.
2. Arguments after `search` join with one space, as `add` joins its text. Passed over: exit 2 on a second
   argument.
3. An empty word counts as missing, since grep matches every line on it.
4. A missing notes file is no match, as for `list`.
5. `README.md` will not name `search`, by the brief's file list. Say so at approval to add it.
6. `Tier: ask`, since the brief has Geoff approve the pull request.
7. The tag is lightweight, on the merge commit, after the gate reruns there. One "Merge" covers both.
8. The pushed tag is the whole release, as the brief says, and no workflow runs on it.
