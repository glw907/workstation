# Spec: notes search

Status: proposed

## Intent

Geoff: "I want to find a note without scrolling through the whole list." The design in `brief.md` was settled in
conversation.

- Goals: the brief's lines, which the done items restate.
- Non-goals: ranking, patterns, several words joined by AND or OR, and editing notes.
- Failure: a note search can't find, a note lost by `add`, or a word read as SQL or FTS syntax.

## For Geoff at approval

One batched question. Approving as written keeps both defaults.

1. The plainest approach, `grep -iF -- "$word" "$file"`, meets every stated requirement with no second store.
   The index is built because you chose it, and no stated requirement needs it. Reply "grep" to swap, which cuts
   the index, the sqlite3 dependency, and the record, and matches substrings.
2. The brief limits the work to `bin/notes` and `tests/run.sh`, so `README.md` won't name the new command. Reply
   "README too" to add one sentence.

## Approaches

| Approach | Trade-off |
| --- | --- |
| `grep -iF` over the notes file (plainest) | Three lines and no new file. Matches substrings: "rope" finds "ropes". Reads the whole file each time, which is fine at any size a person types. |
| SQLite FTS5 index in `.notes.db` (picked) | Adds a dependency, a second store that can drift, and escaping for SQL and for FTS syntax. Matches whole words: "rope" doesn't find "ropes". |

Pick: the FTS5 index, on Geoff's ruling. No stated requirement needs it, so item 1 above asks.

## Mechanism and evidence

Documented SQLite FTS5 (<https://sqlite.org/fts5.html>). sqlite3 3.54.1 is on PATH from Homebrew. Probes,
2026-12-06, in a scratch folder:

- `tokenize='unicode61 remove_diacritics 0'` folds case ("rope" found "Buy ROPE"), keeps accents ("cafe" missed
  "café"), and matches whole tokens ("rope" missed "ropes").
- The word is quoted as a phrase. Each `"` is doubled, the result is wrapped in `"`, and then each `'` is doubled
  for the SQL literal. `ROPE`, `"hi"`, `o'clock`, `DROP TABLE`, `*`, and `NEAR(` each matched only its literal
  text or nothing. The note `'; DROP TABLE n; --` was indexed and found intact.
- sqlite3 exits 0 when no row matches, so the script counts the rows it printed.
- Bash 5.3 `-nt` tells apart two files touched 10 ms apart.

## Calls Claude made

- The index path is `"$file.db"`: `~/.notes.db` by default, as the brief says, and its own file for each test.
- The notes file stays the source of truth. `add` appends, then rebuilds the index in one transaction, with row
  id as line number. `search` rebuilds when the index is missing or older than the file (`-nt`), which catches a
  hand edit. A full rebuild can't drift the way single-row inserts can.
- A failed index write after the append warns, and `add` exits 0: the note is saved, and search rebuilds.
- `search` takes exactly one argument. Zero, an empty string, or two or more exit 2 with the usage line, which
  reads `usage: notes add <text> | notes list | notes search <word>`.
- A missing notes file, or a word like `!!!` that holds no token, is no match: exit 1.
- Opus builds it, and it is an Ask: `add` is the only writer of Geoff's notes, and SQL is built from input.
- FTS5 passes the screen on tests 4 (outside dependency) and 6 (first second store), so it becomes
  `docs/decisions/0001-search-index.md`, beyond the brief's file list. The index path and token matching meet no
  test.

## Limits and failure

One session, 60 minutes, a task's usual share of the all-models weekly limit, none of Fable's. sqlite3 missing:
`add` warns and saves, and `search` exits non-zero with sqlite3's error.

## Files

`grep -rn 'NOTES_FILE\|notes ' bin tests scripts README.md`: 7 hits. `bin/notes` (2) and `tests/run.sh` (3)
change. `README.md` (2) is item 2 above. The record is new.

## Denials, backlog, start conditions

Denials since 2026-11-06: `rm -rf ~/.notes.bak` and a WebFetch of an unknown host. Tests remove only their own
`mktemp` files with `rm -f`, and the task needs no web. No `BACKLOG.md`, so no milestone closes. No CI runs, so
the gate on the last commit is the only full run.

## Tasks

Stops: `notes-search`, Geoff's merge, which nothing waits on.

### Add notes search

Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `docs/decisions/0001-search-index.md`
Parent: none

Minutes: 60. Like tasks in `task-report` measured 34 and 41, and this one has about twice their surface. No CI
wait. Model: Opus at medium.
Reviewers: `standards:diff-reviewer` and `standards:web-auth-security-reviewer` (SQL built from input, and the
notes write path).
Trusted: whoever runs `bin/notes`. The word and each note's text are data, never SQL or FTS syntax.

Order: the record as `Accepted`, then a failing test per item, then the code. Every test, old and new, removes
its `mktemp` notes file and its `.db`.

| # | Done item | Check | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | Search prints matches, oldest first, ignoring case | `test_search_order_and_case`: add `Buy ROPE`, `tea`, `rope knot`, then search `rope` | usage line, exit 2 | `Buy ROPE` then `rope knot`, exit 0 |
| 2 | No match prints nothing and exits 1 | `test_search_no_match` | exit 2 | empty stdout, exit 1 |
| 3 | A missing word exits 2 with a usage line that names search | `test_search_usage`: `bin/notes search` | `usage: notes add <text> \| notes list`, exit 2 | stderr holds `notes search <word>`, exit 2 |
| 4 | The word is plain text | `test_search_literal`: notes `say "hi"`, `o'clock`, `'; DROP TABLE n; --`, searched for `"hi"`, `o'clock`, `DROP`, `*` | exit 2 | each prints only its note, `*` exits 1, and the index still answers |
| 5 | `add` writes the index | `test_add_writes_index`: after one add, `sqlite3 "$f.db" 'SELECT count(*) FROM notes'` | no `.db` | `1` |
| 6 | A hand edit is found | `test_search_after_edit`: add, append a line to the file directly, search its word | exit 2 | the new line, exit 0 |
| 7 | Existing tests still pass and the gate passes | `bash scripts/gate.sh` | 3 ok, exit 0 | every test ok, exit 0 |
| 8 | The record exists | `grep -c '^Accepted' docs/decisions/0001-search-index.md` | no file | `1` |

```text
/goal Load `building-from-specs` first. Build task notes-search of spec.md in example/notes. Done when: (1) bash scripts/gate.sh runs test_search_order_and_case ok; (2) test_search_no_match ok; (3) test_search_usage ok; (4) test_search_literal ok; (5) test_add_writes_index ok; (6) test_search_after_edit ok; (7) bash scripts/gate.sh exits 0 on the final commit with every test ok; (8) grep -c '^Accepted' docs/decisions/0001-search-index.md prints 1. The goal is met when each item holds or is listed unmet with its reason in the pull request, and the pull request is marked ready or is a draft that says what remains, or stop after 120 minutes.
```
