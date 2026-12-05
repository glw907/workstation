The spec is nearly plannable, but one reference points at something that doesn't exist in this repo, and every item on the done list can pass on a wrong result.

The facts the spec rests on check out: the gate prints three `ok` lines and exits 0, `git grep` finds the 4 usage hits, `search rope` exits 2 today, and the README count is 0. I could not reach `origin`; the sandbox denied the network call.

## Questions, ranked

1. **What format does `notes export` use, and where is `notes export`?** The spec says each match prints in that format, but there is no `export` command in `bin/notes`, the tests or the README. The repo has one commit, one branch, no stash and no unreachable objects. The format could be the raw line, a numbered line, a timestamped line or JSON. It decides search's output and the exact strings items 1 and 2 assert, so a wrong guess makes the feature wrong and its tests agree with it.

2. **If `export` is unlanded work elsewhere, does it land first, and what is the usage line once both exist?** The spec's new usage line has no `notes export` in it, and item 4 asserts that line exactly. Both changes would edit `bin/notes:7`, the `case` block and the `for` list in `tests/run.sh`. The answer decides which base I branch from, whether search calls a shared formatter or copies one, and whether item 4's expected string is already out of date.

3. **What does `search rope ladder` (more than one argument) do?** `add` joins its arguments, so joining them would be consistent, but the spec says "word" and gives a usage error only for a missing or empty one. Joining, rejecting with exit 2, and ignoring the extras are each defensible, and each gives a different result for an obvious thing to type.

## Done list: items that could pass on a wrong result

All six can.

1. **`test_search_finds`**
   - **Whole-word matching passes.** No fixture note has the word inside a longer word, so `grep -w` gets through and `rope` never finds `ropes`.
   - **One-sided case folding passes.** The query is lowercase only, so an implementation that lowercases the note but not the word gets through, and `search ROPE` finds nothing.
   - **Any format passes.** "In that format" is undefined (question 1), so the test asserts whatever the builder guessed.

2. **`test_search_plain_text`**
   - **A word starting with `-` is untested.** `grep -iF "$word"` without `--` passes both assertions, yet `search -v` prints every non-matching note and `search -e` errors.
   - **Backslashes are untested.** An `awk -v` implementation that mangles them gets through.
   - **The exit code of `search a.c` is not asserted.** It could print the right line and exit non-zero.

3. **`test_search_no_match`**
   - **The missing notes file is never tested.** Every new test creates its file with `mktemp`, so a bare `grep` on a missing file gets through, printing a grep error and exiting 2 instead of printing nothing and exiting 1.

4. **`test_search_missing_word`**
   - **The old usage line can survive at `bin/notes:7`.** A builder can put the new line only in the search branch, so `notes bogus` still prints the old one. `test_usage` checks only the `usage:` prefix, so nothing catches it.

5. **`grep -c "notes search" README.md` prints 1**
   - **It checks that the string exists, not what the README says.** One line reading "notes search: TODO", or one describing the wrong behaviour, passes.
   - **It also fails on correct results.** `grep -c` counts lines, so a README that mentions the command on two lines prints 2, and a line wrap between `bin/notes` and `search` prints 0.

6. **`bash scripts/gate.sh` exits 0**
   - **Dropping or weakening an existing test passes.** The gate runs only the names in the `for` list, so removing `test_usage` from it still exits 0; items 1 to 4 require only the four new `ok` lines.
   - **"Nothing about `add` or `list` changes" is barely checked.** The existing tests cover one single-note add and one empty list, so a regression in `list` with several notes passes.