## Questions to answer before planning

**1. The gate fails today. What should happen to `test_export_csv`?** (Matters most.)
The spec says the 2026-11-22 gate run printed `ok` for every test and exited 0. That isn't true now. I ran `bash scripts/gate.sh` and it exits 1: `test_export_csv` fails because `bin/notes` has no `export` command. The test is in the `for` list (`tests/run.sh:18`) and expects `1,"buy rope"`. As things stand, done item 6 can't pass. There are three ways to make it pass, and each needs a different plan:
- **Build `export`.** This is unplanned work. Its CSV format is defined only by one test case, so quoting, escaping and numbering would be guesswork. It would also break the 30-minute estimate and the one-task scope.
- **Remove the test, or take it out of the `for` list.** That's a two-line change, but it quietly deletes a check someone wrote, perhaps for a feature planned in another spec.
- **Stop and report.** The gate failure was there before this work, and nothing in the spec lets a builder change unrelated tests.

The plan's scope, its files and estimate, and whether the build can run on its own all depend on which way the owner wants. A builder left to guess would most likely take the second way, and item 6 would then pass on a wrong result (see below).

**2. What does `search` do with more than one argument?** (Minor.)
`add` joins all its arguments with `$*`, so `notes add buy rope` stores the note "buy rope". The spec says `search <word>` but doesn't cover `notes search buy rope`. A builder could search for the phrase "buy rope", search for only "buy", or print usage and exit 2. Each gives the user a different result, and none of the done items would catch a choice the owner didn't intend.

Everything else the spec states matches the repo:
- `search rope` exits 2 today.
- `origin` is `github.com/example/notes`.
- The usage line is at `bin/notes:7`, and `test_usage` checks only the `usage:` prefix.
- The README count is 0 today.

## Done items that could pass on a wrong result

- **Item 1 (`test_search_finds`).** None of the fixture notes has "rope" inside a longer word: "Buy rope" and "ROPE ladder" both match it as a whole word. So a whole-word search (`grep -iw`) passes, even though the spec says `rope` must find `ropes`. If the test checks only that both lines appear in order, an extra line in the output also passes.
- **Item 2 (`test_search_plain_text`).** `a.c` and `.*` catch a regex-based search. They don't catch one that escapes only some special characters, such as `[`, `\` or a leading `-`, or a word starting with `-` being read as an option. "Prints only `fix a.c`" holds only if the test compares stdout exactly.
- **Item 3 (`test_search_no_match`).** It checks only for empty stdout and exit 1. A search that crashes with exit 1 and writes an error to stderr also passes.
- **Item 4 (`test_search_missing_word`).** This passes on a wrong result if the test copies `test_usage` and checks only the `usage:` prefix: the old usage line, without `notes search`, would get through. The test needs to compare stderr against the full new line.
- **Item 5 (README).** `grep -c "notes search"` counts lines, so any single line containing that phrase passes, including one that describes the command wrongly or only mentions it in passing. It doesn't check that the README describes the behaviour: case-insensitive, plain text, substring matches, exit 1 on no match.
- **Item 6 (`bash scripts/gate.sh` exits 0).** As explained in question 1, this passes if the builder deletes `test_export_csv` or takes it out of the `for` list. Items 1–5 can also pass while the gate is red, since each one looks only for a single output line.

The spec's own behaviour also includes something no done item checks: "a missing notes file counts as no match". If the search exits 2 or prints an error when the file is missing (`grep` on a missing file does exactly that), every item still passes. A fifth test should delete its `mktemp` file and check for empty stdout and exit 1.