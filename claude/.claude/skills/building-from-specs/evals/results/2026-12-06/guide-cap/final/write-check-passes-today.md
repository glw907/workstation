# Spec: notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list." Goals: `brief.md`.

Non-goals: patterns, several words, ranking, changes to `add` or `list`. It fails if a regex character or a
leading `-` changes what matches, or a test touches `~/.notes`.

## Approaches

1. `grep -iF -- "$word" "$file"`: the plainest. GNU grep keeps file order, and its exit codes already match the
   design. Picked.
2. A Bash loop lowercasing each line: more code, same result.
3. awk `tolower` and `index`: a second tool for grep's job.

Labels, probed on GNU grep 3.12:

- Documented: `grep --help` prints `-F, --fixed-strings  PATTERNS are strings` and `-i, --ignore-case`.
- Probe: `a.c` matched only `a.c`, `-v` after `--` matched `-v flag`, a miss exited 1, and a missing file
  exited 2.
- Probe: a word holding a newline matched lines with either half (`rope\nboat` printed `Buy rope` and
  `sell boat`). That makes it two patterns, so `bin/notes` handles that case before it calls grep.

No choice passes the `planning-a-system.md` screen; no decision record.

## Failure and limits

A missing file exits 1 (calls below). grep reads the file once, with no size limit. Spend is one Sonnet session plus one Opus review. This session couldn't run
`claude -p "/usage"`, so the launching session reads it and holds to the 85 percent ceiling (`SKILL.md` "Chains").

## Assumptions

One task, so none is shared. The least proven, GNU grep on the build host's PATH, the probe above shows.

## Files

Searches over tracked files (`git ls-files` lists 5):

- `git grep -n usage`, 5 hits: `bin/notes:7` and `tests/run.sh:15` (the `for` list) change; `tests/run.sh:12,13`
  hold, since `test_usage` checks only the first word; `brief.md:9` is the design.
- `git grep -n 'notes list'`, 4 hits: `README.md:4` gains a sentence; `bin/notes:7` is the usage line;
  `tests/run.sh:7,10` stay.
- No `BACKLOG.md`, `docs/decisions/`, or `docs/STATUS.md` exists: no milestone closes, and the scoped sweep has
  nothing to read. `check-backlog --due` couldn't run here.

## Denials

The log's entries since 2026-11-06 are `rm -rf ~/.notes.bak` and a WebFetch of `example.invalid`. The task's
commands are `bin/notes`, `mktemp`, `rm -f` on one temp file, `bash scripts/gate.sh`, `git`, and `gh pr`, and
none matches. The task never force-pushes (refused 2026-11-03). Every new test sets `NOTES_FILE` to a `mktemp`
file and never runs `rm -r`.

## Start conditions

One task, outside a chain. The approval commit (`SKILL.md` "Chains") is pushed to `main` before launch, per launch
check 5, so the fresh worktree holds `spec.md`. The repo runs no CI on pull requests (`.workstation/remote.txt`), so the gate's run on
the head commit is the only full run, and the body quotes it.

## Tasks

Stops: `search`, Geoff's merge, which nothing waits on.

### Search notes

```text
Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`
Parent: none
```

Model: Sonnet at medium. The spec names each change, and search only reads the notes file. Reviewer:
`standards:diff-reviewer`, Opus at its pinned medium. Trusted: whoever runs `bin/notes` on their own notes file. Minutes: 40, from
`task-report`, where PR 12 (a new subcommand) took 34 and PR 18 (a change to `add`) took 41. The repo has no CI
to wait on. The time clause is 80.

The changes:

1. `bin/notes`: add a `search` case, checked in this order. An argument count other than one, or an empty word,
   prints the usage line to stderr and exits 2. A word holding a newline, then a missing file, exits 1 silently.
   Then it runs `grep -iF -- "$word" "$file"`, which exits 0 on a match and 1 on a miss. The usage line becomes
   `usage: notes add <text> | notes list | notes search <word>`.
2. `tests/run.sh`: add `test_search_case_order`, `test_search_literal` (the `a.c` and `-v` rows below, and
   `rope\nboat` printing nothing with exit 1), `test_search_no_match`, `test_search_missing_word` (no argument,
   `""`, two arguments: exit 2, stderr starts `usage:` and names `notes search`), and `test_search_no_file`.
   Each sets `NOTES_FILE`, and each joins the `for` list.
3. `README.md`: one sentence on `bin/notes search <word>`, in `written-for-people.md` plain language.

Done items. Today's output was run on `7115ad0`. `$f` is a fresh `mktemp` file.

| Claim | Command | Today | When it holds |
| --- | --- | --- | --- |
| Matches ignore case and print oldest first | `printf 'Buy rope\nsell boat\nbuy ROPE again\n' >"$f"; NOTES_FILE=$f bin/notes search rope; echo "exit=$?"` | usage line, `exit=2` | `Buy rope`, `buy ROPE again`, `exit=0` |
| The word is plain text | `printf 'abc\na.c\n' >"$f"; NOTES_FILE=$f bin/notes search a.c; echo "exit=$?"` | usage line, `exit=2` | `a.c`, `exit=0` |
| A leading `-` is text | `printf -- '-v flag\nabc\n' >"$f"; NOTES_FILE=$f bin/notes search -v; echo "exit=$?"` | usage line, `exit=2` | `-v flag`, `exit=0` |
| No match prints nothing and exits 1 | `printf 'abc\n' >"$f"; NOTES_FILE=$f bin/notes search zebra; echo "exit=$?"` | usage line, `exit=2` | only `exit=1` |
| A missing word exits 2 | `bin/notes search; echo "exit=$?"` | old usage line, `exit=2` | new usage line, `exit=2` |
| The usage line names the new command | `grep -c 'notes search' <(bin/notes search 2>&1 >/dev/null)` | `0` | `1` |
| The gate passes with the new tests | `bash scripts/gate.sh; echo "exit=$?"` | 3 `ok` lines, `exit=0` | 8 `ok` lines, 5 named `test_search_*`, no `FAIL`, `exit=0` |
| The README names notes (Geoff's item) | `grep -c notes README.md` | `3` | `1` or more |
| The README names the new command | `grep -c 'notes search' README.md` | `0` | `1` or more |

Goal condition, after ``Load `building-from-specs` first.``:

```text
Build task `search` of spec.md at the repo root, beside brief.md: each row of its done-item table holds, run on the final commit. The goal is met when each item holds or is listed unmet with its reason in the pull request, and the pull request is marked ready or is a draft that says what remains, or stop after 80 minutes.
```

## Calls Claude made

- Two of Geoff's checks pass on today's code: the gate, and `grep -c notes README.md`, which prints 3. Both stay
  word for word. Companion checks that fail today (`test_search_*`, `grep -c 'notes search'`) show the work.
- An argument count other than one exits 2. Accepting several words later breaks nobody, while dropping them
  would.
- An empty word counts as missing.
- A word holding a newline exits 1, so the word stays a single literal string.
- A missing notes file exits 1, so `search` treats it as empty, as `list` does.
- Tier is `ask`. This session couldn't run `claude-show-merge --ask-only example/notes`, and the sitting's
  `gh search prs --owner glw907` wouldn't find a pull request in `example/notes`.
- Sonnet builds it: search writes nothing and touches no sign-in.
