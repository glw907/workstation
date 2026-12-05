I read `spec.md` and checked it against the repo. The spec's stated facts hold (gate passes, the four `usage` hits, the README count is 0 today), and there is a done list. Two questions remain, and every done item can pass on a wrong result.

## Questions, ranked

1. **Is `passed test_search_finds` in item 1 a typo for `ok   test_search_finds`?** The runner at `tests/run.sh:16` only ever prints `ok   <name>` or `FAIL <name>`, and items 2 to 4 expect `ok   `. As written, item 1 can only be met by changing the runner's output (which breaks items 2 to 4 and the stated baseline) or by echoing the line from somewhere else. If it is a typo, the plan is "add four tests to the `for` list"; if not, the plan includes a runner change the spec never describes.

2. **What does `notes search buy rope` (more than one argument) do?** `add` joins its arguments, so the owner will likely type search the same way. The candidates are: join into the phrase `buy rope`, use only `buy`, or print usage and exit 2. Each gives a different visible result, and no done item covers it.

## Done list: items that pass on a wrong result

1. **Item 1 (`test_search_finds`)**
   - The line `passed test_search_finds` cannot come from the runner, so an unconditional `echo` satisfies it with the test left out of the `for` list and never run.
   - Whole-word matching passes: `rope` is a whole word in both expected notes, and no fixture has `ropes`, so the "inside a longer word" rule is untested.
   - Sorted output passes: `Buy rope` sorts before `ROPE ladder`, so alphabetical order looks like oldest first. `sort -u`, which also drops duplicate notes, passes too.

2. **Item 2 (`test_search_plain_text`)**
   - It catches a regex or glob reading of `.` and `*`, but not other pattern characters: `search 'a?c'` or `search '[a-z]'` matching as a glob gets through.
   - A word starting with `-` (for example `search -v`) being taken as an option to the underlying tool gets through.
   - Whole-word matching passes here too.

3. **Item 3 (`test_search_no_match`)**
   - The fixture file always exists, so the missing-file rule is untested. A `grep` on a missing file that prints an error and exits 2 gets through.
   - Only stdout and the exit code are checked. Any failure that exits 1 with an error on stderr passes as "no match".

4. **Item 4 (`test_search_missing_word`)**
   - It checks the usage line only on the `search` path. If the builder adds the new line there and leaves `bin/notes:7` alone, `notes bogus` still prints the old usage line. `test_usage` checks only the `usage:` prefix, so nothing catches that.
   - Stdout is not checked, so usage printed to both streams passes.

5. **Item 5 (README grep)**
   - `grep -c` counts lines, so one line containing "notes search" passes whatever it says: wrong behavior, or no mention of case, exit codes, or substring matching.
   - It also fails on a correct README: a description plus an example on two lines prints 2, and a line wrap between `notes` and `search` prints 0.

6. **Item 6 (gate exits 0)**
   - The gate runs only tests named in the `for` list, so it exits 0 with any new test left out or with an empty test body. It only means something if items 1 to 4 hold, and item 1 does not tie to the runner.
   - "Nothing about `add` or `list` changes" rests on the three existing tests, which check one add-then-list round trip and an empty list. A change to `add` with multiple arguments, or to `list` with several notes, gets through.