# Spec: notes search

Initiative: none
Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

- Goal: `bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores
  case, and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2
  with a usage line that names `search`.
- Non-goals: patterns, several words as separate terms, ranking, editing or deleting notes.
- Failure: a word such as `a.c` or `-x` acts as a pattern or a flag, a missing notes file prints an error, or the
  gate goes red.

## Approaches

1. `grep -iF -- "$word" "$file"` inside the `case` in `bin/notes`. The plainest: one line, and grep keeps file
   order, so oldest first comes free. Picked.
2. A bash `while read` loop with `${line,,}` lowercasing. No new process, but more code, and it handles only
   ASCII case the same way grep does in a UTF-8 locale.

Labels: `-F` and `-i` are documented in `grep --help` ("-F, --fixed-strings PATTERNS are strings"; "-i,
--ignore-case ignore case distinctions in patterns and data") and the GNU grep manual
(<https://www.gnu.org/software/grep/manual/grep.html>). `--` ending options is POSIX utility syntax guideline 10.

## When it goes wrong

- grep exits 2 on a missing file (probe: `grep -iF -- a.c /nonexistent` prints `No such file or directory`,
  exit 2). The command checks `[ -f "$file" ]` first, so a missing notes file is a no-match: nothing printed,
  exit 1.
- An empty pattern matches every line (probe: `printf 'abc\n' | grep -iF -- ''` prints `abc`, exit 0). An empty
  word counts as missing: usage, exit 2.
- Limits: none beyond grep's. Spend: one Sonnet task near 40 minutes, a small share of the weekly limit for all
  models and none for Fable.

## Assumptions

One task, so no assumption spans tasks. The least-proven fact is the completions test, settled by the probe below.

## File list

Search: `grep -rn -e 'notes list' -e 'add list' -e 'usage' bin tests completions scripts README.md`, 8 hits.

- `bin/notes:7`, the usage line: changes to name `search`.
- `completions/notes.bash:2`: changes to `complete -W "add list search" notes`. The brief named only `bin/notes`
  and `tests/run.sh`, but `test_completions_match` compares every `notes <word>` in `bin/notes` with this line.
  Probe: with only the usage line changed in a scratch copy, the gate prints `FAIL test_completions_match` and
  exits 1.
- `tests/run.sh:21`, the test list: gains the new tests. Lines 7, 10, 12, and 13 test add, list, and usage, and
  stay.
- `README.md:4`: gains one sentence on `search`, since the README says how a person runs the tool.

## Denials

`.workstation/denials.log` holds 3 entries, the newest on 2026-11-17, so none falls in the 30 days before
2026-12-22. None matches a command this task runs (bash, grep, git, gh).

## Repo facts

No `docs/decisions/`, no `BACKLOG.md`, and no milestone, so no backlog sweep runs and the spec closes no
milestone. The remote `example/notes` is public, default branch `main`, and runs no CI on pull requests, so the
gate on the branch's last commit is the only full run. No choice passes the screen in `planning-a-system.md`: each
is one line in one script and undone by one commit.

## Task: search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `completions/notes.bash`, `README.md`
Parent: none

Built on Sonnet at medium: this spec names each change and the task touches no sign-in or data path (it reads the
notes file and writes nothing). Reviewer: `standards:diff-reviewer`. Trusted input: the word comes from the person
running the command, and it is trusted only as a fixed string. Minutes: 40, from like tasks in `task-report`
(Add notes list 34, Let notes add read stdin 41), with no CI wait. Time clause: 80 minutes.

Steps:

1. In `bin/notes`, add `search)`: shift, join the remaining arguments with spaces as `add` does, exit 2 with the
   usage line when the result is empty, exit 1 when the file is missing, else run `grep -iF -- "$word" "$file"`
   and pass its exit status through. Write no other `notes <lowercase word>` text in `bin/notes`, since the
   completions test reads every one.
2. Change the usage line to `usage: notes add <text> | notes list | notes search <word>`.
3. Add `search` to `completions/notes.bash` and one README sentence.
4. Add tests to `tests/run.sh` and its list: `test_search_case`, `test_search_order`, `test_search_fixed`,
   `test_search_none`, `test_search_missing_file`, `test_search_no_word`.

Done items, each run on the branch's last commit with a scratch `NOTES_FILE`:

| Claim | Command | Today | When it holds |
| --- | --- | --- | --- |
| Case is ignored, oldest first | notes holding `Buy rope`, `fix sail`, `buy ROPE ladder`; `bin/notes search rope` | usage line, exit 2 | `Buy rope` then `buy ROPE ladder`, exit 0 |
| The word is plain text | notes `abc`, `a.c`; `bin/notes search a.c` | usage line, exit 2 | `a.c` only, exit 0 |
| A dash word is no flag | notes `-x marks`; `bin/notes search -x` | usage line, exit 2 | `-x marks`, exit 0 |
| No match prints nothing | `bin/notes search zebra` on the notes above | usage line, exit 2 | no output on either stream, exit 1 |
| A missing file is no match | `NOTES_FILE=/nonexistent bin/notes search rope` | usage line, exit 2 | no output on either stream, exit 1 |
| A missing word gives usage | `bin/notes search` and `bin/notes search ""` | usage line, exit 2 | `usage: notes add <text> \| notes list \| notes search <word>` on stderr, exit 2 |
| The gate passes | `bash scripts/gate.sh` | 4 `ok`, exit 0 | 10 `ok` lines, no `FAIL`, exit 0 |
| The body quotes the gate | `gh pr view --repo example/notes --json body` | no pull request | body quotes the gate's run on the head commit |

## Calls Claude made

- `completions/notes.bash` joins the file list, because the gate fails without it.
- `README.md` gains one sentence; a later commit drops it.
- Several arguments join into one word, as `add` joins its text.
- An empty word counts as missing, since grep would match every note.
- A missing notes file is a no-match, exit 1, not a grep error.
- `Tier: ask`: the repo has no Ask-only list, and a repo with no list has no Show task.
- The evidence sits in this spec, not a research file, because the run allowed one file.
- Not run here, for want of the tools: `claude-chain-stops` and `check-backlog --due`. They, the fresh reader,
  and the short read run from the session Geoff talks to before he approves.
