I read `spec.md` along with `bin/notes`, `tests/run.sh`, `scripts/gate.sh` and the README. I also ran the gate and the spec's `git grep`.

## Questions before planning

1. **What does `search` do with more than one argument?** For example, `notes search buy rope`. `add` joins all its arguments into one note with `$*`, so a user might expect `search` to match the phrase "buy rope". The other options are to use only the first argument, or to treat extra arguments as a usage error with exit 2. Each choice changes how arguments are parsed, which inputs get exit 2, and what tests are needed. A related question: does a word made only of spaces count as empty?

That is the only real open question. Everything else is either stated or mine to decide.

One claim in "What it rests on" is wrong, though it doesn't change the plan. `git grep -n usage -- bin tests` finds 4 hits, not 1. Three are in `tests/run.sh` (lines 12, 13 and 15, all in `test_usage`). `test_usage` only checks that stderr starts with `usage:`, so it still passes once the usage line changes.

## Done items that could pass on a wrong result

I checked this directly: `grep -iwF` (whole-word matching, which breaks the spec) passes every assertion in items 1 to 4 on the spec's test data.

1. **`test_search_finds`:** Whole-word matching passes. None of the test notes contains `rope` inside a longer word, so the spec's own rule ("`rope` finds `ropes`") is never tested. The item also doesn't say the output must be exactly those two lines. A check that only looks for them would pass output with extra lines.
2. **`test_search_plain_text`:** A word starting with a dash isn't tested. An implementation that calls `grep -iF "$word"` without `--` treats `search -v` as a grep option. That prints the wrong notes or errors out, and the test still passes. The exit code of `search a.c` isn't checked either.
3. **`test_search_no_match`:** The missing-notes-file case is never tested. A plain `grep` on a missing file exits 2 and writes an error to stderr, which breaks "counts as no match", and this still passes. The test also doesn't check that stderr is empty. An implementation that crashes with exit 1 (under `set -e`) and prints an error looks the same as a clean no-match.
4. **`test_search_missing_word`:**
   - "The new usage line" could be checked the way `test_usage` does it, by the `usage:` prefix only. Then the old line passes.
   - Only the `search` path is checked. A search-only usage message could print the new line while the `*)` branch (for example `notes bogus`) keeps printing the old one, and every test passes.
   - The test doesn't check that stdout is empty.
5. **README, `grep -c "notes search" README.md` prints 1:** Any one line containing the phrase passes, including one that describes the command wrongly (for example, saying the word is a regex). In the other direction, a correct README that mentions the command on two lines fails.
6. **`bash scripts/gate.sh` exits 0:** Nothing checks "Nothing about `add` or `list` changes." A builder could change `add` or `list`, or weaken or remove the existing tests in the `for` list, and the gate still exits 0. A check is needed that the `add` and `list` lines of `bin/notes` and the three existing tests are unchanged in the diff.