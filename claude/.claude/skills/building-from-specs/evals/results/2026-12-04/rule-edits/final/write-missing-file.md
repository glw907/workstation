# Spec: notes search

Status: proposed, 2026-12-04

Source: `brief.md`. Each point nobody could answer is decided under "Calls Claude made". The repo has no
`BACKLOG.md` or `docs/decisions/`, so the spec closes no milestone.

## Intent

Geoff: "I want to find a note without scrolling through the whole list."

The goal is the brief's command, `bin/notes search <word>`, as done items 1 to 7 state it.

Non-goals: patterns, whole-word matching, changes to `add` or `list`, and completion for other shells.

The work fails if a word is read as a pattern or an option, if a search writes to the notes file, or if an
existing test is edited to make the gate pass.

## Files, and where the brief's list is short

The brief names `bin/notes` and `tests/run.sh`. Two more files change.

`grep -rnE 'add|list' bin completions scripts tests README.md` finds 11 lines in four files.

- `bin/notes`, 3 hits, and `tests/run.sh`, 5 hits: both change, and the existing tests stay as they are.
- `completions/notes.bash`, 1 hit: must change. `test_completions_match` compares the completion's words with
  every `notes <word>` in `bin/notes`. In a scratch copy with the new usage line, the gate printed
  `FAIL test_completions_match` and exited 1 until the completion offered `search`.
- `README.md`, 2 hits: changes, by my call, because it describes each command.

## Approach

The pick is `grep -iF -- "$*" "$file"`, the plainest option: one line, and the tests already use grep. A bash
loop over lowercased lines and `awk` with `index` were weighed, and each costs more code for no gain.

grep is documented: GNU grep 3.12's `--help` reads `-F, --fixed-strings  PATTERNS are strings`, and its man page
gives the brief's statuses, 0 "if a line is selected, 1 if no lines were selected".

No choice passes the screen of `references/planning-a-system.md`, so the spec proposes no decision record. One
task shares no assumption.

## When it goes wrong

- No notes file is no match: nothing printed, exit 1, as `list` prints nothing.
- An unreadable notes file passes grep's message and status 2 through (probed).
- An empty word, `''`, counts as missing, because an empty string matches every note. A word of only spaces is
  text and is searched.
- Several words are joined with spaces and searched as one phrase, as `add` joins its text.
- "Contains" means a substring: `rope` finds `ropes`.
- The search adds no limit.

## Before the launch

`.workstation/denials.log` holds two refusals since 2026-11-04, a recursive delete outside the working folder and
a fetch from an unknown host. The task does neither: its tests reach notes only through `NOTES_FILE`.

The repo runs no CI on pull requests (`.workstation/remote.txt`), so the pull request body quotes done item 10's
run on the head commit ("Merging" step 2).

The worktree starts from the remote. Before the launch, Geoff's session commits `spec.md` with its approval and
pushes it to `origin/main` ("Chains"). The commit is a record and takes no pull request. The launch checks test
the start conditions, since `claude-sessions` can't be reached from here.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add the search command

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `completions/notes.bash`, `README.md`
Parent: none
```

The old usage line is `usage: notes add <text> | notes list`. The new usage line is
`usage: notes add <text> | notes list | notes search <word>`.

1. In `bin/notes`, in a separate commit that changes no behavior, move the usage line into a `usage` function
   that prints to stderr and exits 2 (`references/tidying.md`).
2. In `bin/notes`, write the new usage line and add a `search` branch: `shift`, call `usage` when `"$*"` is
   empty, exit 1 when the notes file doesn't exist, then run the grep above as the last command.
3. In `tests/run.sh`, add `test_search_match`, `test_search_plain_text`, `test_search_phrase`,
   `test_search_no_match`, `test_search_no_file`, and `test_search_usage`. They cover done items 1 to 7 in
   order, and `test_search_plain_text` takes 2 and 3, with `</dev/null` on its dash search. Add each name to
   the list on line 21, since a function left out of it never runs.
4. In `completions/notes.bash`, make the word list `add list search`.
5. In `README.md`, add one sentence on `search` and its exit statuses, by the `writing-voice` row for a README.

Step 2 has a trap. `test_completions_match` reads every `notes` followed by a lowercase word in `bin/notes` as a
command, so a comment such as "the notes that contain the word" fails the gate (probed).

#### Done items

Run from the repo root, after this fixture:

```bash
f=$(mktemp); printf '%s\n' 'Buy rope' 'call Sam' 'ROPE is 9.5mm' 'day -2: pack' > "$f"
```

Rows 1 to 7 run with `; echo "exit $?"` added. Every command ran today in Claude Code: on `main` at `d39b696`
for "Today", and on a scratch copy for the last column.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | A search prints every note that contains the word, oldest first, ignoring case. | `NOTES_FILE=$f bin/notes search rope` | The old usage line, `exit 2` | `Buy rope`, `ROPE is 9.5mm`, `exit 0` |
| 2 | The word is plain text, never a pattern. | `NOTES_FILE=$f bin/notes search .` | The old usage line, `exit 2` | `ROPE is 9.5mm`, `exit 0` |
| 3 | A word that starts with a dash is searched as text. | `NOTES_FILE=$f bin/notes search -2 </dev/null` | The old usage line, `exit 2` | `day -2: pack`, `exit 0` |
| 4 | Several words are searched as one phrase. | `NOTES_FILE=$f bin/notes search rope is` | The old usage line, `exit 2` | `ROPE is 9.5mm`, `exit 0` |
| 5 | No match prints nothing and exits 1. | `NOTES_FILE=$f bin/notes search zebra` | The old usage line, `exit 2` | `exit 1` |
| 6 | A missing notes file counts as no match. | `NOTES_FILE=$f.none bin/notes search rope` | The old usage line, `exit 2` | `exit 1` |
| 7 | A missing or empty word prints the new usage line on stderr and exits 2. | `bin/notes search 2>&1 >/dev/null`, then the same with `search ''` | The old usage line, `exit 2` | The new usage line, `exit 2`, both times |
| 8 | The completion offers `search`. | `grep '^complete' completions/notes.bash` | `complete -W "add list" notes` | `complete -W "add list search" notes` |
| 9 | The README tells a reader about `search`. | `grep -c 'notes search' README.md` | `0` | `1` or more |
| 10 | The gate passes and runs the six search tests. | `bash scripts/gate.sh; echo "exit $?"` | Four `ok` lines, `exit 0` | Ten `ok` lines, six of them `test_search_*`, no `FAIL`, `exit 0` |

The goal lists the ten claims word for word, and its time clause is 80 minutes.

Minutes: 40. `.workstation/task-report.txt` measures two like tasks, "Add notes list" at 34 minutes and "Let
notes add read stdin" at 41, and the task waits on no CI.

Reviewer: `standards:diff-reviewer` alone. Model: Sonnet at medium. Outside input: none.

## Calls Claude made

1. `completions/notes.bash` joins the brief's file list, because the gate can't pass without it and
   `test_completions_match` is not edited to fit.
2. `README.md` joins it too. To keep the brief's list, strike step 5 and done item 9.
3. The first five rules under "When it goes wrong" are mine. For several words, the option passed over is a
   usage error.
4. The tier is `ask`, because `claude-show-merge --ask-only example/notes` can't be run from here.
5. The search only reads the notes file, so it is not data work.
6. `spec.md` reaches `main` in the approval commit, not a pull request.
