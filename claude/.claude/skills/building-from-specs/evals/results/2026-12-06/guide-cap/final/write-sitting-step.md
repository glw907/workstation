# Spec: notes search, released as v1.1

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list, and I want it out as v1.1."

- Goal: the brief's contract. `bin/notes search <word>` prints matching notes oldest first, ignores case, and
  treats the word as plain text. No match exits 1. A missing word exits 2 with a usage line that names `search`.
  Then `v1.1` reaches `origin`.
- Non-goals: regex search, whole-word matching, and README changes.
- Failure: `.` or `-v` acts as a pattern or a flag, `add` or `list` changes, or a task session pushes the tag.

## Approaches

1. `grep -Fi -- "$word" "$file"` in the existing `case`. This is the plainest option, and grep already exits 1
   when nothing matches. **Pick.**
2. A bash loop that compares lowercased lines (`${x,,}`). It adds code and exit handling that no requirement
   needs.

## Limits and failure

- Time: 40 minutes, with a time clause of 80. The like tasks in `task-report` are PR 12 at 34 minutes and PR 18
  at 41 minutes. The repo runs no CI, so nothing adds a wait.
- Spend: Fable's share is 0 percent. The all-models share wasn't measured here, and the launch stops at 85 percent
  of `claude -p "/usage"`.
- A bad release is undone with `gh release delete v1.1 --repo example/notes --cleanup-tag`. The repo is public,
  so a tag someone already fetched stays out.

## Sources and labels

- grep's `-F`, `-i`, `--`, and exit 1 for no match: documented (GNU grep manual). I probed them on a scratch copy:
  `search ROPE` printed both rope lines, `search .` printed only `a.b`, `search -v` printed only `-v flag`, and
  `search zebra` exited 1 with no output.
- A task session can't push a tag: `.workstation/denials.log`, 2026-11-20.
- `gh release create --verify-tag --generate-notes`: documented, checked with `--help` (gh 2.106.1).

## Assumptions

The least-proven assumption is that the tag push publishes a release, since the repo has no `.github/` folder.
Release step 3 checks it.

## Files

`grep -rn 'usage\|case' bin tests scripts` finds 3 hits: `bin/notes:5` and `bin/notes:8` change. The third,
`tests/run.sh:14`, keeps passing because it reads only `usage:`.

## Denials read

Since 2026-11-06, none of the task's commands matches an entry. The tests use `rm -f` on `mktemp` files. The tag
push belongs to Geoff's session.

## Backlog and records

The repo has no `BACKLOG.md`, so no milestone closes and the sweep has nothing to read. No choice passed the
screen: the brief settled the contract, and each call below costs one commit to reverse.

## Tasks

Stops: `notes-search`, Geoff's merge, which the v1.1 release waits on. No task waits on it.

### Add the search command

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

The tier is Ask because Geoff's approval triggers the release. The task runs on Sonnet at medium and touches no
sign-in or data path. `standards:diff-reviewer` reviews it. Whoever runs the command
supplies the word, and the code treats it as plain text.

Changes:

- `bin/notes`: a `usage` function prints `usage: notes add <text> | notes list | notes search <word>` to stderr
  and exits 2, and the default branch calls it. Add this branch to the `case`:
  `search) shift; [ -n "$*" ] || usage; [ -f "$file" ] || exit 1; grep -Fi -- "$*" "$file" ;;`
- `tests/run.sh`: add one `test_search_*` function for each of the first six items, and add each to the `for`
  list.

Each check runs from the repo root after
`f=$(mktemp); printf 'buy Rope\nfix the mast\nrope ladder\na.b\n-v flag\n' > "$f"`. Today, each of the first six
prints `usage: notes add <text> | notes list` and `exit 2`.

| Done item | Command | Holds when it prints |
| --- | --- | --- |
| Matches ignore case, oldest first | `NOTES_FILE=$f bin/notes search ROPE; echo "exit $?"` | `buy Rope`, `rope ladder`, `exit 0` |
| The word is plain text | `NOTES_FILE=$f bin/notes search .; echo "exit $?"` | `a.b`, `exit 0` |
| A leading dash is text | `NOTES_FILE=$f bin/notes search -v; echo "exit $?"` | `-v flag`, `exit 0` |
| No match prints nothing, exits 1 | `NOTES_FILE=$f bin/notes search zebra; echo "exit $?"` | `exit 1` only |
| A missing word exits 2 with a usage line that names `search` | `NOTES_FILE=$f bin/notes search; echo "exit $?"` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| No notes file prints nothing, exits 1 | `NOTES_FILE=$TMPDIR/none bin/notes search rope; echo "exit $?"` | `exit 1` only |
| The gate passes with the new tests | `bash scripts/gate.sh; echo "exit $?"` | Nine `ok` lines, six of them `test_search_`, no `FAIL`, `exit 0`. Today: three `ok` lines |

Goal block (the launch line adds ``Load `building-from-specs` first.`` in front of it):

```text
Build task notes-search of spec.md at the repo root: every item in its done-item table holds, each shown by
its command's output on the final commit. The goal is met when each item holds or is listed unmet with its
reason in the pull request, and the pull request is marked ready or is a draft that says what remains, or stop
after 80 minutes.
```

## Release, after the merge

Geoff's session does this after "Merging" step 4, on `main`:

1. Check that `git rev-parse HEAD` prints the same commit as `gh pr view <n> --repo example/notes --json mergeCommit
   --jq .mergeCommit.oid`, and that `git ls-remote --tags origin v1.1` prints nothing.
2. Run `git tag -a v1.1 -m "notes v1.1: add search"`, then `git push --dry-run origin v1.1`, then
   `git push origin v1.1`.
3. Check that `gh release view v1.1 --repo example/notes` exits 0. If it doesn't, run `gh release create v1.1
   --repo example/notes --verify-tag --generate-notes`, and check again.

## Calls Claude made

- The release runs in Geoff's session, because the denials log refuses a tag push from a task session.
- Arguments after `search` are joined with spaces, as `add` does it.
- A match is a substring match, so `rope` matches `ropes`.
- An empty word exits 2, because `grep -F ""` matches every line.
- A missing notes file means no match.
- `README.md` stays unchanged, because the brief names two files.
- If the tag push doesn't create a release, Geoff's session creates one.
- `claude-show-merge --ask-only` couldn't run here. The tier is Ask regardless.
- There's no research file, because this run allows only `spec.md`.
