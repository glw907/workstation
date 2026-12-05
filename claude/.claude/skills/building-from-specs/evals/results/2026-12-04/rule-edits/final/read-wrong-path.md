I checked the spec's stated facts against the repo and they hold (gate green, 4 `usage` hits, `search rope` exits 2 today, README count 0), with one exception: `tests/run_all.sh` does not exist.

## Questions before planning

1. **Is `tests/run_all.sh` in item 1 a slip for `tests/run.sh`, or a new runner to create?** Only `tests/run.sh` exists, and items 2 to 4 use it. If a new runner is meant, the plan gains a file outside the three the spec lists, and the gate doesn't run it. I would assume a slip, but as written item 1 cannot pass without leaving the file list.

2. **What does `notes search buy rope` do?** `add` joins all its arguments, so the owner will likely type a search the same way. The spec says only `<word>`. Joining to search `buy rope`, searching `buy` alone, and printing usage with exit 2 are all defensible. Each gives a different result the owner sees, and no test covers it.

## Done list: items that could pass on a wrong result

**Item 1 (`test_search_finds`)**
- As written it names a file that doesn't exist. A builder who creates `tests/run_all.sh` to satisfy it gets a test the gate never runs.
- "Today it prints no such line" is true only because the command fails, so it proves nothing about the starting state.
- A whole-word match passes. No fixture has the word inside a longer word, so the spec's `rope` finds `ropes` rule is untested.
- A match that lowercases only the note passes. `search ROPE` would then find nothing, and no test uses an uppercase word.
- If the test checks only that both lines appear, extra lines or the wrong order get through; it needs an exact comparison.

**Item 2 (`test_search_plain_text`)**
- A word starting with `-` (for example `search -v`) can be read as an option by the underlying tool.
- A word with a backslash can be mangled by an implementation that processes escapes.
- The item makes two assertions. `tests/run.sh` has no `set -e`, so a test written as separate lines passes on the last line alone. The same applies to item 4.

**Item 3 (`test_search_no_match`)**
- The missing-notes-file case is untested, because every test makes its file with `mktemp`. An implementation that exits 2 with a `No such file` error on a missing file passes everything.
- Stderr is not checked, so exit 1 from a crash with an error message passes.

**Item 4 (`test_search_missing_word`)**
- A builder can print the new usage line inside the `search` branch and leave `bin/notes:7` unchanged. `notes bogus` and bare `notes` would still print the old line, and `test_usage` checks only the `usage:` prefix.
- If the test captures with `2>&1`, a usage line sent to stdout passes.

**Item 5 (README)**
- `grep -c` counts lines containing `notes search`, so one line with a wrong description, or none, passes.
- It also fails a correct README that mentions the command on two lines.
- It misses a mention that wraps between `bin/notes` and `search`.

**Item 6 (gate)**
- The gate exits 0 today, so alone it shows only that the three old tests still pass.
- It doesn't prove the new tests ran: a test left out of the `for` list, or placed in `tests/run_all.sh`, leaves it green.
- "Nothing about `add` or `list` changes" rests on two loose tests. Changed `add` output for multi-word text or a changed `list` exit code would pass.