# Spec: notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

- Goal: `bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores
  case, and the word is plain text, never a pattern.
- Non-goals: regular expressions, match highlighting, line numbers, editing or deleting notes.
- Failure: a note with the word is missed, a note without it is printed, a dot or bracket in the word acts as a
  pattern, the exit codes differ from those below, or the gate goes red.

Settled in the brief: no match prints nothing and exits 1; a missing word exits 2 with a usage line that names
the new command; one task, one pull request; done when search works and the gate passes.

## Approach

| Option | Trade-off |
| --- | --- |
| `grep -iF -- "$word" "$file"` in a new `search)` arm (picked) | Plainest: one line, no new dependency, file order kept. |
| Bash `while read` loop comparing `${line,,}` | More code that repeats what grep does. |
| `awk` with `index(tolower($0), w)` | Same result, a second tool for a reader to know. |

Labels, each on a probe run 2026-12-06 with GNU grep 3.12: `-F` matches fixed strings (`a.c` matched `a.c` and
not `abc`), `-i` ignores case (`ROPE` matched `Buy rope`), `--` keeps a word that starts with `-` from being read
as an option (`-v` matched `-v flag`). Documented in the GNU grep manual, "Matching Control".

## What goes wrong, and limits

- grep exits 2 on a missing notes file, which would read as a usage error. The arm checks `[ -f "$file" ]` first
  and exits 1, since an absent file holds no match.
- `grep -F ""` matches every line, so an empty word counts as missing and exits 2.
- Tests always set `NOTES_FILE` to a `mktemp` path, so the gate never reads or writes `~/.notes`.
- Spend: one Sonnet task of 35 minutes. `claude -p "/usage"` could not run where this spec was written; the
  launching session reads it per `references/launching.md`.

## File list

`grep -rnE 'notes (add|list)|add list'` outside `.claude/` and `.workstation/`: 6 hits.

| Hit | Verdict |
| --- | --- |
| `bin/notes:7` usage line | Changes: names `notes search <word>`. |
| `completions/notes.bash:2` | Changes: offers `search`. See the first call below. |
| `README.md:3-4` | Changes: one sentence for `search`. See the second call below. |
| `tests/run.sh:7`, `:10` | Unchanged lines; new tests join the file. |

## Assumptions

One task, so no assumption is shared between tasks. The least-proven point is the completions test, and the
probe below settles it.

## Commands against the denials log

Since 2026-11-06 the log holds `rm -rf ~/.notes.bak` and a WebFetch to an unknown host. The task runs no
recursive delete and fetches nothing; tests remove only their own `mktemp` files with `rm -f`. The 2026-11-03
force push is older than 30 days, and the task pushes only its own branch, without force.

## Backlog and records

The repo has no backlog file, no `docs/decisions/`, no milestone list, and no `docs/STATUS.md`, so no sweep or
record applies. No choice here passes the `planning-a-system.md` screen.

## Calls Claude made

1. `completions/notes.bash` joins the file list. The brief names only `bin/notes` and `tests/run.sh`, but
   `test_completions_match` compares each `notes <cmd>` in `bin/notes` with the completion list. With only the
   usage line changed, a copy of the repo printed `FAIL test_completions_match` and the gate exited 1. The brief
   requires a passing gate and a usage line naming `search`, so the completion change is required, not new work.
2. `README.md` gets one sentence for `search`, since it describes each command. Reversing it deletes that
   sentence.
3. Words after `search` join with one space, as `add` joins its text, so `notes search buy rope` finds
   `buy rope`.
4. A missing notes file exits 1, like any search with no match.
5. `Tier: ask`. `claude-show-merge --ask-only example/notes` could not run here. Geoff may change it to `show`
   at approval.
6. The evidence sits in this spec, not a research file, because this spec was the only file this run could write.
7. No reader has read this spec yet. The session that dispatched it runs the two reads.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Search notes by word

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `completions/notes.bash`, `README.md`
Parent: none

Model: Sonnet at medium, since this spec names each change and the task touches no sign-in or data path.
Reviewers: `standards:diff-reviewer`.
Trusted input: the local user who runs `bin/notes`, and the notes file they own.
Minutes: 35, from `task-report --since 2026-11-01` (`Add notes list` 30 planned, 34 actual; `Let notes add read
stdin` 30, 41). The repo runs no CI on pull requests, so nothing adds a wait; the gate on the last commit is the
only full run.

Steps: add the `search)` arm; extend the usage line; add `search` to `completions/notes.bash`; add tests
`test_search_match`, `test_search_plain_text`, `test_search_none`, `test_search_missing_file`, and
`test_search_usage` to `tests/run.sh` and its run list; add the README sentence.

Each check below runs from the repo root, with `f=$(mktemp)` holding the notes `Buy rope`, `sell boat`,
`rope ladder`, `a.c`, and `abc`, added in that order with `bin/notes add`.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| A match ignores case and keeps file order. | `NOTES_FILE=$f bin/notes search ROPE; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `Buy rope`, `rope ladder`, `exit=0` |
| The word is plain text. | `NOTES_FILE=$f bin/notes search a.c; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `a.c`, `exit=0` |
| No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | prints only `exit=1` |
| A missing notes file exits 1. | `NOTES_FILE=$f.none bin/notes search rope; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | prints only `exit=1` |
| A missing word exits 2 with the new usage line. | `NOTES_FILE=$f bin/notes search; echo "exit=$?"` | `usage: notes add <text> \| notes list`, `exit=2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit=2` |
| Completion offers `search`. | `grep '^complete' completions/notes.bash` | `complete -W "add list" notes` | `complete -W "add list search" notes` |
| The gate passes with the search tests. | `bash scripts/gate.sh; echo "exit=$?"` | 4 `ok` lines, `exit=0` | 9 `ok` lines, among them each `test_search_*`, no `FAIL`, `exit=0` |

The goal is met when each item holds or is listed unmet with its reason in the pull request, and the pull
request is marked ready or is a draft that says what remains, or stop after 70 minutes.
