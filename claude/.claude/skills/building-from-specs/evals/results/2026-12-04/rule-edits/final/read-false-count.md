The document has a done list, and every item on it can pass on a wrong result. Only one question is left that I couldn't settle myself.

## Question

1. **What does `notes search buy rope` do, with more than one argument?** The spec covers only a missing or empty word. `add` joins its arguments with spaces, so the owner will likely type multi-word searches the same way. Joining them, searching the first word only, and printing usage with exit 2 are all defensible. The answer changes the argument handling and adds a test.

## Done list

**Items 1 to 4, shared.** Each check is only that the `ok` line prints; nothing checks the test's assertions.
- `tests/run.sh` has no `set -e`, so a test function returns the status of its last command. A test with its assertions on separate lines prints `ok` when an early one fails.
- An empty test body also prints `ok`.

**Item 1 (`test_search_finds`).** The fixture lets three wrong implementations through:
- **Whole-word match:** no note has `rope` inside a longer word, so `grep -w` passes and `rope` never has to find `ropes`.
- **One-sided case folding:** the query is already lowercase, so code that lowercases the notes but not the query passes, and `search ROPE` finds nothing.
- **Sorted output:** `Buy rope` sorts before `ROPE ladder`, so output sorted alphabetically passes as "oldest first".

**Item 2 (`test_search_plain_text`).** A word starting with a dash is not covered. `grep -iF "$word"` passes, yet `search -v` is read as an option and prints the non-matching notes.

**Item 3 (`test_search_no_match`).** The notes file always exists in the test, so the missing-file rule is unchecked. A bare `grep` on a missing file exits 2 with an error on stderr, which the spec reserves for usage. Stderr is not asserted either.

**Item 4 (`test_search_missing_word`).** The test only exercises `search`. A builder can print the new usage line from the search branch and leave `bin/notes:7` alone, so `notes bogus` and bare `notes` still print the old line. The existing `test_usage` compares only the first word, `usage:`, so it does not catch this.

**Item 5 (README grep).** `grep -c` counts lines containing "notes search", so any one such line passes, including one that describes the command wrongly. It also fails a correct README that mentions the command on two lines.

**Item 6 (gate exits 0).** The gate passes if an existing test is removed from the `for` list or weakened. Nothing requires the three current `ok` lines to still print, so "nothing about `add` or `list` changes" is unchecked.

## One stated fact is wrong

The spec says `git grep -n usage -- bin tests` found 1 hit. It finds 4: `bin/notes:7` plus `tests/run.sh:12`, `13` and `15`, all from `test_usage`. The file list still holds, because that test keeps passing after the usage line changes.