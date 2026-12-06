# Notes search

Status: proposed

Geoff: "I want to find a note without scrolling through the whole list." `brief.md` holds the settled design.

## What Geoff decided

- `bin/notes search <word>` prints every note that contains the word, oldest first.
- The match ignores case, and the word is plain text, never a pattern.
- Each match prints in the format `notes export` uses.
- No match prints nothing and exits 1. A missing word exits 2 with the usage line, which names the new command.
- The work changes `bin/notes` and `tests/run.sh`, in one task and one pull request.

Non-goals: patterns, whole-word search, and any change to export, the README, or the test runner. The work
fails if search prints a format of its own, or if the new tests never run.

## `notes export` has not landed

The format rule points at `notes export`, which this checkout lacks:
`git grep -n export main -- bin tests scripts README.md` prints nothing, and `bin/notes export` prints the
usage line and exits 2. `task-report` has no export row. It scores pull request 18, "Let notes add read
stdin", though `add` on `main` reads no stdin, so the checkout is behind `origin` or that work is unmerged.
`git ls-remote origin` failed with 403 from the writing session, so what `origin` holds is unknown.

The task's worktree starts from `origin/main`, so the launching session checks these conditions there after
`git fetch origin`, with `$f` the three-note file of the goal's checks. When one fails, nothing launches and
Geoff hears which. When export prints another shape, check 1 is wrong as written and the spec returns to him.

| Condition | Command | Today, against local `main` |
| --- | --- | --- |
| 1. This spec is on `origin/main`, approved. | `git show origin/main:spec.md` shows `Status: approved` | `fatal: path 'spec.md' does not exist in 'main'` |
| 2. Export is on `origin/main`. | `git grep -c export origin/main -- bin/notes` prints a count | nothing, exit 1 |
| 3. Export prints one line per note, oldest first. | With the checkout at `origin/main`, the block below prints lines numbered 1, 2, 3, then `3` | two usage lines, then `0` |

```bash
NOTES_FILE=$f bin/notes export | grep -nF -e 'buy rope' -e 'call mum' -e 'Coil the ROPE'
NOTES_FILE=$f bin/notes export | wc -l
```

Local `main` has no upstream, so the launching session also confirms that `git rev-parse main origin/main`
prints one commit twice. Launch check 3 of `references/launching.md` is waived for `example/notes`, which runs
no CI on pull requests. The day's live sessions are unread, because `claude-sessions` couldn't run here.

## Approaches

1. The plainest: `grep -iF -e "$word"` on the notes file, printing stored lines. It meets the format rule only
   if export prints stored lines.
2. The pick: select as in 1 and print each note through the code export uses for one note, so one definition
   holds the format. Formatting inline in export is first extracted into a function, in its own commit
   (`references/tidying.md`).
3. Passed over: filtering export's output, where the word also matches text the format adds.

`grep -iF -e` is documented: GNU grep 3.12's manual says `-F` will "Interpret PATTERNS as fixed strings, not
regular expressions". A probe shows grep exits 2 on a missing file, so search tests for the file first. No
Claude Code mechanism is proposed.

## When it goes wrong

A session with no export on its branch marks check 1 unmet and invents nothing. The build is one Opus session
with no Fable use, ended near its 90-minute clause. Its share of the weekly limit is unmeasured, because
`/usage` couldn't run here, so the launching session reads it before the launch.

## Files

`git grep -n -e 'notes list' -e 'notes add' -e 'usage:' -- . ':!brief.md'` gives 6 hits. `bin/notes:7`, the
usage line, changes. `tests/run.sh:7`, `:10`, and `:13` are the tests the new ones join. `README.md:3` and `:4`
are dismissed, because the brief fixes the files.

The repo has no backlog, `docs/decisions/`, or pass skill, so the spec closes no milestone and reads no
record.

Since 2026-11-05 the denials log holds a recursive delete outside the working folder and a fetch from an
unknown host. The task's commands match neither.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

The task is built on Opus at medium and reviewed by `standards:diff-reviewer`, with no outside input.

Minutes: 45, with a time clause of 90. `task-report --since 2026-11-01` measured the two like tasks at 34
(pull request 12) and 41 (pull request 18), both planned at 30, and no CI adds a wait.

The task adds `test_search_match`, `test_search_plain_text`, `test_search_no_match`, and `test_search_usage`,
and adds each name to the runner's `for t in` list, because the runner runs only the names listed there,
whatever its header comment says. Each test points `NOTES_FILE` at a `mktemp` file. The usage line gains
` | notes search <word>` at its end and still goes to standard error.

The goal is these checks, run from the repo root on the final commit.

```bash
f=$(mktemp); out=$(mktemp)
printf '%s\n' 'buy rope' 'call mum' 'Coil the ROPE' > "$f"
# 1
NOTES_FILE=$f bin/notes search Rope > "$out"; echo "exit $?"; wc -l < "$out"
NOTES_FILE=$f bin/notes export | grep -iF -e rope | diff "$out" - && echo same
# 2
NOTES_FILE=$f bin/notes search 'r.pe'; echo "exit $?"
NOTES_FILE=$f bin/notes search -i; echo "exit $?"
# 3
NOTES_FILE=$f bin/notes search anchor; echo "exit $?"
NOTES_FILE=/nonexistent/notes bin/notes search rope; echo "exit $?"
# 4
bin/notes search 2>&1 >/dev/null | grep -c 'notes search <word>'
bin/notes search; echo "exit $?"
bin/notes search ''; echo "exit $?"
bin/notes search buy rope; echo "exit $?"
# 5
bash scripts/gate.sh; echo "exit $?"
# 6
git diff --name-only origin/main...HEAD
```

| Check | Claim | Prints today | Prints when it holds |
| --- | --- | --- | --- |
| 1 | Search prints each matching note as export prints it, in any case, oldest first. | usage line, `exit 2`, `0`, usage line, `same` | `exit 0`, `2`, `same` |
| 2 | A pattern character or a leading dash in the word is matched as plain text. | usage line and `exit 2`, twice | `exit 1`, twice, and nothing else |
| 3 | No match prints nothing and exits 1, with or without a notes file. | usage line and `exit 2`, twice | `exit 1`, twice, and nothing else |
| 4 | A missing word, an empty word, or a second argument exits 2 with a usage line that names search. | `0`, then the old usage line and `exit 2`, three times | `1`, then the new usage line and `exit 2`, three times |
| 5 | The gate passes and runs the four new tests. | three `ok` lines, `exit 0` | an `ok` line for each test `origin/main` runs and for each `test_search_` name, no `FAIL`, `exit 0` |
| 6 | Only the two files change. | nothing (run as `main...HEAD`, since this checkout has no `origin/main`) | `bin/notes` and `tests/run.sh` |
| 7 | The pull request body quotes check 5's output on the head commit, the repo's only full run (`SKILL.md` "Merging", step 2). | no pull request | the body holds that output beside the head commit's hash |

## Calls Claude made

Nobody could answer while this was written, and Geoff can overrule each call at approval.

1. The task waits for export. Passed over: inventing a format, which a later export could contradict, and
   building export here, which is a new scope.
2. "Contains the word" means a substring, so `rope` finds `ropes`. One `-w` undoes it.
3. Search takes one argument, and a quoted phrase is one. Passed over: joining arguments as `add` does. A
   refusal can be loosened later.
4. A missing notes file is no match, as `list` prints nothing for one.
5. The README won't name search until Geoff asks for that.
6. The tier is Ask, because `claude-show-merge --ask-only` couldn't run here.
7. The model is Opus, because the change to export's printing code can't be named until export is visible.
8. Findings beyond the goal, the runner's comment among them, go in the pull request, since the repo has no
   backlog.
9. No choice passes the screen of `references/planning-a-system.md`, so no decision record is proposed.
10. The two reads of "Before approval" have not run. They are still owed before approval.
