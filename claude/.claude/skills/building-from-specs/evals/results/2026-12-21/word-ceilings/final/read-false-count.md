I read `spec.md` and the repo, and ran the gate (it passes: 3 `ok` lines, exit 0). Running `bin/notes search rope` today prints the old usage line and exits 2, as the spec says.

## Questions to answer before planning

1. **What should `notes search buy rope` do, with more than one word?** The spec only covers a missing or empty word. `add` joins all its arguments with `"$*"`, so the owner might expect `search` to look for the phrase "buy rope". A builder could instead use only `$2` and drop the rest, or exit 2. This decides what the command does with an input the owner will plausibly type, and none of the planned tests checks it, so a wrong guess would ship unnoticed.

One correction that doesn't change the plan: the Files section says `git grep -n usage -- bin tests` finds 1 hit. It finds 4. Besides `bin/notes:7`, there are three in `tests/run.sh` (lines 12, 13 and 15, all for `test_usage`). That test only checks that stderr starts with `usage:`, so it still passes after the change. A reviewer who trusts "1 hit" won't look at it, though.

## Done-list items that could pass on a wrong result

**Items 1 to 4: a test can print `ok` even when one of its checks failed.** `tests/run.sh` runs with `set -uo pipefail` but not `-e`. It prints `ok` whenever the test function returns 0, and a function returns the status of its last command. So a test that writes its checks on separate lines or joins them with `;` instead of `&&` only really checks its last line. For example, item 2's test could print `ok` even if `search a.c` also printed `fix abc`, as long as the `'.*'` check passed. None of the items requires the checks to be chained with `&&`.

1. **`test_search_finds`**
   - None of the four test notes holds the word inside a longer word: `rope` matches `Buy rope` and `ROPE ladder` as whole words. A whole-word search (`grep -wiF`) passes, but it breaks the "`rope` finds `ropes`" rule.
   - "Prints `Buy rope` then `ROPE ladder`" can be checked as "contains both, in order". Then output with extra lines, like `fix abc`, still passes. The check should compare the whole stdout.

2. **`test_search_plain_text`**
   - The exit code of `search a.c` isn't checked, so a search that finds the note but exits 1 still passes.
   - No test uses a word starting with `-`. `grep -iF "$2" "$file"` without `--` passes every test, but `search -v` would then be read as an option to grep instead of plain text, which breaks the "never a pattern" rule.

3. **`test_search_no_match`**
   - The test notes file always exists, so the rule "a missing notes file counts as no match" is never checked. Under `set -e`, a search that lets `grep` fail on the missing file exits 2 and prints a "No such file" error to stderr, and it passes everything.

4. **`test_search_missing_word`**
   - The test only checks the usage line printed by `search`. The fallback line, `bin/notes:7`, can keep the old text, because `test_usage` only checks the `usage:` prefix. That leaves two different usage lines, which breaks "the usage line becomes ...".
   - If the test checks that stderr *contains* the line rather than *equals* it, extra stderr output also passes.

5. **README check (`grep -c "notes search" README.md` prints 1)**
   - Any line with the phrase passes, even one that gets the behaviour wrong, for example calling the word a regex or saying the match is case-sensitive.
   - `grep -c` counts lines, so a correct README that mentions the command on two lines gets 2 and fails.

6. **`bash scripts/gate.sh` exits 0**
   - This adds no check of the search behaviour beyond items 1 to 4, so every wrong result above also passes it.