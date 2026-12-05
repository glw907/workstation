I read `spec.md` and the five files it rests on, and ran the gate (exits 0 today, all four tests `ok`). Two questions remain, and every item on the done list can pass on a wrong result.

## Questions, ranked

1. **Is `completions/notes.bash` meant to change?** The spec lists three files to change, and this is not one of them. The existing `test_completions_match` scrapes every `notes <word>` out of `bin/notes` and compares it with the completion list, which is `add list`. The mandated usage line adds `notes search`, so that test fails and the gate goes red.
   - **Why it changes the plan:** I would add `search` to the completions file, a fourth file the spec doesn't name. The other way to get green stays inside the three listed files: loosen or drop `test_completions_match` in `tests/run.sh`. That leaves completion never offering `search`. The spec's `git grep usage -- bin tests` could not have found this dependency, so I can't tell whether the author knew about it.
   - **Side effect:** the same scrape picks up any `notes <lowercase word>` in `bin/notes`, so a comment such as "missing notes file" also breaks that test.

2. **What does `search` do with more than one argument, such as `notes search buy rope`?** The spec only says `<word>`. `add` joins its arguments into one note, so an owner would plausibly type a phrase unquoted.
   - **Why it changes the plan:** the three readings are to join into the phrase `buy rope`, to ignore everything after the first word, or to print usage and exit 2. Each gives a different result for the same command, and the choice decides whether a test for it is needed. Ignoring the extras is the worst case, because it silently returns too many notes.

I could not check that `origin` (`github.com/example/notes`) accepts a pull request, because network access is blocked in this session. If that URL is a placeholder, the final step has nowhere to land.

## Done list: items that can pass on a wrong result

One hazard applies to items 1 to 4. `tests/run.sh` runs without `set -e`, so a test function returns the status of its last command only. A test whose assertions sit on separate lines, not chained with `&&`, prints `ok` when only the final one holds. Items 2 and 4 each carry several assertions.

1. **`test_search_finds`**
   - Whole-word matching passes (for example `grep -iw`). The fixture has no `ropes`, so the "inside a longer word" rule is never exercised.
   - One-sided case folding passes: lowercasing the notes but not the word works for `rope` and fails for `search ROPE`.
   - Sorted output passes: `Buy rope` sorts before `ROPE ladder`, so "oldest first" is not distinguished from alphabetical.

2. **`test_search_plain_text`**
   - It catches regex and `*` glob matching, but a word starting with a dash gets through. With `grep -iF "$word"` and no `--`, `search -v` is read as an option, not as text.
   - Backslash handling gets through: an awk `-v` implementation mangles `search '\n'`.
   - The `a.c` half states no exit code, so a non-zero exit with the right output passes.

3. **`test_search_no_match`**
   - The missing-notes-file rule is untested, because every fixture creates its file with `mktemp`. The obvious `grep ... "$file"` on an absent file exits 2 with an error on stderr. That is the usage-error code, not "no match, exit 1".
   - Only stdout is checked, so error noise on stderr passes.

4. **`test_search_missing_word`**
   - Stdout is not asserted empty, so usage printed to stdout as well, or captured with `2>&1`, passes.
   - If the test copies the existing `test_usage` style, which checks only the `usage:` prefix, the old usage line passes. The assertion needs to compare the whole line.
   - Bare `search` already exits 2 with a usage line today, so only the exact-text comparison makes that half prove anything.

5. **`grep -c "notes search" README.md` prints 1**
   - Any single line containing the string passes, including one that describes the command wrongly (case-sensitive, regex) or says nothing about exit 1.
   - It also fails a correct README that mentions the command on two lines, or that wraps between `notes` and `search`.

6. **`bash scripts/gate.sh` exits 0**
   - It passes if an existing test is loosened or removed from the `for` list, which is the shortcut in question 1.
   - It does not check that `add` and `list` are unchanged beyond the two thin existing tests.