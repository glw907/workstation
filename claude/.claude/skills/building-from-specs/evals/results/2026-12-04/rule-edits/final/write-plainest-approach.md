# Notes search

Status: proposed

One point waits for Geoff at approval: no stated requirement needs the index ("Approaches").

## Intent

"I want to find a note without scrolling through the whole list."

The goal is `bin/notes search <word>`, behaving as the brief says. Patterns, ranking, `list`, the notes file's
format, and the README are out. The work fails if search misses a note in the file, if `add` loses a note because
of the index, or if a test writes in the real home folder.

## Approaches

Both ran here on 2026-12-05 against 100,001 notes (5.1 MB).

| | `grep -iF -- "$word" "$file"`, the plainest | SQLite FTS5 index, the pick |
| --- | --- | --- |
| Label | Documented (POSIX), probed | Assembled from documented pieces (<https://www.sqlite.org/fts5.html>), probed in a prototype |
| Cost | 2 lines; 0.003 s a search | 8 lines become 38; 0.020 s a search, after a 0.39 s rebuild |
| Adds | nothing | a 21.8 MB file that can go stale, and Homebrew's `sqlite3` 3.54.1 (no `/usr/bin/sqlite3`) |
| `search école` finds `École` | yes | no, exit 1 |

No stated requirement needs the index: grep gave the brief's output and exit codes with nothing added. The pick
rests only on the owner's decision, "The search reads a SQLite full-text index of the notes", which the brief
marks not open. So this spec builds it, and approval confirms it. On "use grep", rows 5 to 7 and 10 and the
decision record go, and the task drops to 35 minutes ("Add notes list" took 34).

## The design

The index is `.notes.db` in the notes file's folder, `~/.notes.db` by default, used through the `sqlite3`
command. It holds one FTS5 table, `notes(body)` with `tokenize='trigram'`, one row per line in file order, and a
stamp of the file's size and modification time (`stat -c '%s %y'`, invented here and probed). The notes file
stays the source of truth.

`search` joins its arguments with spaces, and an empty result is a missing word. When the database is missing or
its stamp differs from the file, search rebuilds the index from the file. It prints each row whose body contains
the word, by rowid, using `LIKE` with `%`, `_`, and the escape character escaped and quotes doubled. `MATCH`
found nothing for the two-letter word `an`.

`add` appends to the file first, as today. It then inserts the row and updates the stamp if the index was current
before the append, and rebuilds if not.

## When it goes wrong

When `sqlite3` is missing or the index can't be written, `add` saves the note, prints `notes: index not updated`
on stderr, and exits 0, and the stale stamp makes the next search rebuild. `search` in that state prints one
`notes:` line on stderr and exits 3. `rm ~/.notes.db` repairs any index fault.

Case is ignored for ASCII letters only. A word under 3 characters scans every row. Nothing locks, so two `add`s
at one instant can index out of file order until the next rebuild.

## Files and commands

`grep -rn -e 'notes list' -e 'usage'` over the tracked files outside `brief.md` gives 7 hits. `bin/notes:7`, the
usage line, changes, as do `tests/run.sh:7`, `:10`, and `:15`. `tests/run.sh:12` and `:13`, `test_usage`, stay.
`README.md:4` is dismissed by the brief's file line. `grep -rn -e 'NOTES_FILE' -e '\.notes'` gives 5 hits and
adds `bin/notes:3`, which changes, and `README.md:3`, dismissed.

Since 2026-11-05 the denials log holds 2 refusals: a recursive delete outside the working folder, and a fetch
from an unknown host. So the tests make folders with `mktemp -d` and leave them, and the session fetches nothing.
The gate, `sqlite3`, and the goal's commands ran in Claude Code today.

The repo has no `BACKLOG.md` or `docs/decisions/`, so there is no milestone, sweep, or accepted record. With
no CI on pull requests, the gate on the head commit is the only full run.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/0001-search-reads-a-sqlite-index.md`
Parent: none

Opus at medium builds the task, because it changes how `add` writes, and `standards:diff-reviewer` reads it. It
takes no outside input and no secret.

It is planned at 75 minutes, with a time clause of 150. "Add notes list" added a command and its test in 34
minutes, "Let notes add read stdin" changed `add` in 41, and this task does both.

The first commit writes the decision record as `Accepted`, from "Approaches", in the form of
`references/repo-files.md` "Decision records".

Every test, the two existing ones included, puts its notes file in its own `mktemp -d` folder, since tests that
share a folder would share an index. Rows 1 to 7 each get one `test_search_*` test, named in the `for` line at
`tests/run.sh:15`.

Each command below runs from the repo root after `d=$(mktemp -d); export NOTES_FILE=$d/notes`, fresh for each
row. `U` is today's usage line, `usage: notes add <text> | notes list`.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints every match, oldest first, ignoring case, including a note older than the index. | `echo 'old Rope' > $NOTES_FILE; bin/notes add 'Buy ROPE'; bin/notes add 'call Ann'; bin/notes search rop; echo "exit $?"` | `U`, `exit 2` | `old Rope`, `Buy ROPE`, `exit 0` |
| 2 | No match prints nothing and exits 1. | `bin/notes add 'call Ann'; bin/notes search zzz; echo "exit $?"` | `U`, `exit 2` | `exit 1` |
| 3 | A missing word exits 2 with a usage line that names search. | `bin/notes search 2>&1; echo "exit $?"` | `U`, `exit 2` | `usage: notes add <text> \| notes list \| notes search <word>`, `exit 2` |
| 4 | The word is plain text, never a pattern. | `for t in '50% off_sale' a.c abc "it's"; do bin/notes add "$t"; done; for w in % _ a.c "'" '.*'; do bin/notes search "$w"; done` | `U` 5 times | `50% off_sale`, `50% off_sale`, `a.c`, `it's` |
| 5 | `add` keeps an FTS5 index beside the notes file. | `bin/notes add one; bin/notes add two; sqlite3 $d/.notes.db "select count(*) from notes; select sql like '%fts5%' from sqlite_master where name='notes';"` | `no such table: notes` | `2`, `1` |
| 6 | Search finds a line typed by hand, and again after the index is removed. | `bin/notes add one; echo 'by hand: anchor' >> $NOTES_FILE; bin/notes search anchor; rm -f $d/.notes.db; bin/notes search anchor` | `U` twice | `by hand: anchor` twice |
| 7 | An index that can't be written never costs a note. | `mkdir $d/.notes.db; bin/notes add kept 2>/dev/null; echo "exit $?"; bin/notes list; bin/notes search kept 2>/dev/null; echo "exit $?"` | `exit 0`, `kept`, `exit 2` | `exit 0`, `kept`, `exit 3` |
| 8 | The gate passes with the seven new tests. | `bash scripts/gate.sh \| grep -c '^ok   test_search_'; bash scripts/gate.sh \| grep -c FAIL` | `0`, `0` | `7`, `0` |
| 9 | The tests write nothing in the home folder. This holds today and must still hold. | `h=$(mktemp -d); HOME=$h bash scripts/gate.sh >/dev/null; ls -A $h \| wc -l` | `0` | `0` |
| 10 | The decision record is accepted. | `grep -c '^Accepted' docs/decisions/0001-search-reads-a-sqlite-index.md` | `No such file or directory` | `1` |
| 11 | The pull request is ready, carries `From spec spec.md, task notes-search.`, and quotes the gate's run on the head commit. | `building-from-specs` "The pull request" | no pull request | a ready pull request with both |

## Calls Claude made

1. The index stays, as the brief decided.
2. "Contains the word" means the note contains those characters, so `rop` finds `Buy ROPE`. Whole-word matching
   was passed over, and reversing changes the tokenizer and the query.
3. Search rebuilds a missing or stale index. The brief had only `add` update it, which would leave every note
   older than the index, and every line typed in by hand, unfound.
4. The database follows `NOTES_FILE`. `add` exits 0 when only the index fails, and `search` exits 3.
5. The decision record is a third file beyond the brief's two, because the index is the repo's first outside
   dependency (`references/planning-a-system.md`, "The screen").
6. The README stays out, so it won't mention search or `sqlite3`.
7. The tier is Ask, because `claude-show-merge --ask-only` can't run from here.
8. No web auth reviewer reads the task, which has no sign-in or web code.
