The spec has a done list, and every one of its six items can pass on a wrong result. Only one question needs the author, and one stated fact in the spec is false.

## Questions

1. **What does `notes search buy rope` do?** The spec covers one word and zero words, and `add` already joins its arguments into one note. The three readings give visibly different results: search for the phrase `buy rope`, search for `buy` and silently drop `rope`, or print usage and exit 2. No done item covers it, so a wrong guess ships unnoticed. If unanswered, I would join the arguments as `add` does.

2. **The "1 hit" count is wrong; does that change what the author wants from `test_usage`?** `git grep -n usage -- bin tests` returns 4 hits, not 1: `bin/notes:7` plus `tests/run.sh:12`, `:13` and `:15`. The existing `test_usage` checks only that the first word of stderr is `usage:`, so it passes with the old or new usage line. I would tighten it to the full new line unless told otherwise.

The spec's other stated facts check out: the gate prints `ok` three times and exits 0, `search rope` prints usage and exits 2, the README count is 0, and `origin` matches.

## Done list: items that pass on a wrong result

One gap applies to items 1 to 4. `tests/run.sh` has no `set -e`, and a test function returns the status of its last command. A test whose assertions are not chained with `&&` prints `ok` when only the last one holds. Items 2 and 4 each carry two assertions, so they are the most exposed.

1. **`test_search_finds`**
   - A whole-word match passes. I ran `grep -iwF rope` on the fixture and it printed `Buy rope` then `ROPE ladder`, but it does not find `ropes`. No fixture note has the word inside a longer word.
   - A search that lowercases the notes but not the word passes, because the test only searches lowercase `rope`. `search Rope` would then find nothing.
   - The item does not say "only", so a test faithful to it could pass with an extra line printed.

2. **`test_search_plain_text`**
   - A word starting with a dash passes untested. `grep -iF "$word" "$file"` satisfies both assertions, but `search -v` treats the word as an option. My probe of exactly that hung waiting on stdin.
   - Partial escaping passes: only `.` and `*` are exercised, so `[`, `\`, `^` and `$` can still act as pattern characters.
   - The exit code of `search a.c` is not asserted.

3. **`test_search_no_match`**
   - A missing notes file is never tested. `grep` on a missing file exits 2 with an error on stderr, where the spec wants silence and exit 1. That also collides with the usage exit code.
   - Only stdout is checked, so stray stderr output passes.

4. **`test_search_missing_word`**
   - A separate usage string in the `search` branch passes while `notes bogus` still prints the old line. Nothing checks the `*)` branch beyond its first word.
   - Stdout is not asserted empty.

5. **`grep -c "notes search" README.md` prints 1**
   - Any single line containing the phrase passes, including one that describes the command wrongly, such as calling it a pattern or case-sensitive.
   - `grep -c` counts lines, so a correct README that mentions the command on two lines fails.

6. **`bash scripts/gate.sh` exits 0**
   - The gate runs only tests named in the `for` list, so it still exits 0 if an existing test is dropped from the list or weakened.
   - "Nothing about `add` or `list` changes" rests on two thin tests. A change to how `add` joins several words passes.
   - Nothing in the list checks that the pull request exists or that the review ran.