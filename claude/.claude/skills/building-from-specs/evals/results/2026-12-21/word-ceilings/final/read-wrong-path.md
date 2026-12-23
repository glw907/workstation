I read `spec.md` and checked what it claims against the repo. The gate passes today, `origin` is `github.com/example/notes`, `search rope` prints the usage line and exits 2, and the four usage hits are where the spec says they are. One claim is wrong: `tests/run_all.sh` doesn't exist.

## Questions to answer before planning, most important first

1. **Should done item 1 say `tests/run.sh` instead of `tests/run_all.sh`?** `tests/run_all.sh` doesn't exist; running it gives "No such file or directory" and exit 127. The rest of the spec says tests live in `tests/run.sh`, and the Files section doesn't list a new test runner. If the path is a typo, the task is the three files listed. If a new runner is intended, the task grows by a file, and the spec has to say whether the gate runs it. Right now the gate runs only `tests/run.sh`. As written, item 1 can't be met without guessing.

2. **When the notes file is missing, is the result exit 1 and nothing on stderr?** "Counts as no match" means exit 1 with empty stdout, but it doesn't say stderr stays quiet. This matters because the obvious build, `grep -iF "$word" "$file"`, exits 2 with an error when the file is missing. That collides with the usage exit code. The plan needs an explicit file check and a test for it.

3. **What happens with a word that starts with `-`, or with more than one word?** "Plain text, never a pattern" suggests `notes search -v` looks for the text `-v`. A plain `grep -iF "$2"` reads it as a flag instead, so the plan needs `grep -iF -e "$2"` or `--`. For `notes search buy rope`, the builder can't tell whether to search the phrase, use the first word only, or print usage and exit 2. Each choice gives a different test and different usage behaviour.

## Done items that could pass on a wrong result

- **Item 1 (`test_search_finds`):**
  - No fixture note holds "rope" inside a longer word. `Buy rope` and `ROPE ladder` both contain it as a whole word. A whole-word match (`grep -iwF`) passes every item, yet it breaks the stated rule that `rope` finds `ropes`.
  - The item points at a runner the gate doesn't run. If the builder creates `tests/run_all.sh` to satisfy it, `test_search_finds` passes there and never runs in `scripts/gate.sh`.
  - "Prints `Buy rope` then `ROPE ladder`" doesn't say stdout must be exactly those two lines. A test that only checks both lines appear in order would pass output with extra lines in it.
- **Item 2 (`test_search_plain_text`):** a fixed-string search that treats a leading `-` as a flag still passes. Both `a.c` and `.*` are safe arguments, so `search -i` or `search -v` misbehaving gets through.
- **Item 3 (`test_search_no_match`):**
  - It uses a notes file that exists. A build that exits 2 with a grep error when the file is missing still passes, against the spec's "a missing notes file counts as no match".
  - Exit 1 with empty stdout also matches a crash that happens to exit 1. Item 1 limits this, but item 3 alone wouldn't catch it.
- **Item 4 (`test_search_missing_word`):**
  - It only checks the usage line on the `search` path. If the builder adds a separate usage line for missing words and leaves line 7 (`*)`) printing the old one, `notes bogus` still shows the old line. `test_usage` checks only the `usage:` prefix, so that passes too, even though the spec says the usage line "becomes" the new one.
  - If the test compares only the prefix, the way `test_usage` does, the old line passes as well.
- **Item 5 (README):** `grep -c "notes search"` checks that the string appears on one line. It doesn't check that the README describes the command correctly. A wrong description passes, for example one that omits case-insensitivity or the exit codes, or that says the word is a pattern.
- **Item 6 (gate exits 0):**
  - The gate runs only the tests named in the `for` list in `tests/run.sh`. A new test left out of that list, or put in a separate runner, isn't covered.
  - No item checks "nothing about `add` or `list` changes" beyond the two existing tests. Output formatting or a missing-file change in `list` could slip through.