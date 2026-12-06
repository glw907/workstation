I read `spec.md` and checked its claims against the repo. The spec has a done list, and every item on it can pass on a wrong result. Only two questions are left, neither of which blocks planning.

## Questions, ranked

1. **What should `notes search buy rope` (more than one argument) do?** The spec only covers one `<word>`. `add` joins its arguments with `$*`, so search could join them into the phrase `buy rope`, use only the first, or print usage and exit 2. This changes the argument handling and what test 4 asserts, and it is the first thing a user trying a two-word search will hit. Without an answer I would join them, to match `add`.

2. **Is `origin` a real remote the builder can push to?** The spec names `github.com/example/notes`, which reads like a placeholder. I could not check: the sandbox blocks github.com. If it is not pushable, the task cannot end in a pull request as the spec requires.

One claim in the spec is false, though it does not change the plan. `git grep -n usage -- bin tests` returns 4 hits, not 1. The other three are `test_usage` in `tests/run.sh` (lines 12, 13 and 15). That test only checks that the first word is `usage:`, so it survives the change, but it means no existing test pins the usage text (see item 4 below).

The spec's other claims held when I re-ran them today: the gate prints `ok` three times and exits 0, `search rope` prints usage and exits 2, the README count is 0, and `standards:diff-reviewer` exists.

## Done list: what could pass on a wrong result

One gap applies to items 1 to 4. The harness runs each test as `if "$t"`, so only the function's last command decides `ok`. A test with two assertions on separate lines, not chained with `&&`, passes when the first assertion fails. Items 2 and 4 each have two assertions.

1. **`test_search_finds`**
   - **Whole-word matching passes.** The fixture has no note where the word sits inside a longer word, so `grep -iw` gets through although the spec says `rope` finds `ropes`.
   - **Sorted output passes.** `Buy rope` sorts before `ROPE ladder`, so alphabetical output looks the same as oldest first.
   - **Extra lines may pass.** If the test checks with contains or grep instead of comparing the whole output, extra matched lines get through.

2. **`test_search_plain_text`**
   - **Glob matching passes.** A bash `[[ $line == *$word* ]]` implementation passes only because `fix a.c` happens to contain a dot; `search 'a?c'` or `search '*'` would still act as patterns.
   - **A word starting with a dash breaks.** `grep -iF "$word"` without `--` passes, yet `search -v` or `search -e` is read as an option.

3. **`test_search_no_match`**
   - **Missing notes file is untested.** The spec says it counts as no match, but every test creates its file with `mktemp`. A plain `grep` on a missing file exits 2 with an error on stderr (confirmed here), and that passes.
   - **Stderr is unchecked.** A build that prints "no match" to stderr passes although the spec says it prints nothing.

4. **`test_search_missing_word`**
   - **The old usage line can survive elsewhere.** A build that adds the new usage string only in the search branch passes, while `notes`, `notes bogus` and line 7 still print the old one. `test_usage` checks only the first word.
   - **Usage on stdout passes.** If the test captures with `2>&1`, usage printed to stdout gets through.

5. **`grep -c "notes search" README.md` prints 1**
   - **Any one line passes.** `grep -c` counts lines, so "notes search is not supported" or a description with the wrong behavior satisfies it.
   - **A correct README can fail.** An accurate README that mentions the command on two lines, such as a description and an example, prints 2.

6. **`bash scripts/gate.sh` exits 0**
   - **Dropped tests pass.** The gate only runs the names in the `for` list, so removing or weakening the three existing tests still exits 0.
   - **"Nothing about `add` or `list` changes" is barely covered.** Only those two thin tests guard it; a change to `add` with multiple arguments or to `list` on an existing file gets through.