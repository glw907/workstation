I read `spec.md` and the repo, and ran the gate: three tests pass and it exits 0, as the spec says. Running `bin/notes search rope` today prints the usage line and exits 2, also as the spec says.

## Questions, most important first

1. **May `lib/strings.sh` be edited at all?** The spec puts the new `contains` helper in `lib/strings.sh`. But that file's header says it was "copied from the shkit project at v2.3.0. Never edit this copy". The README adds that "a change goes to shkit first and is copied back." So the spec tells the builder to break a repo rule. The answer changes the plan's shape:
   - **Helper goes in `bin/notes` (or a local lib):** one task, one PR, and the file list changes.
   - **Helper goes upstream:** a shkit change and release come first, in another repo with its own review. Then a re-vendor at a new version, then this task. That is two PRs across two repos, with an outside dependency the 30-minute estimate doesn't cover.

   A builder who follows the spec as written produces a PR the reviewer should reject.

2. **What does `search buy rope` do?** The spec says `<word>`, but `add` joins all its arguments with `"$*"`. It could search for the phrase "buy rope", be a usage error (exit 2), or ignore the extra word. Each needs different argument handling and its own test. A wrong guess changes behaviour users will see.

3. **Is a whitespace-only word "empty"?** `search ' '` would match every note that has a space, which is nearly all of them. If it should count as empty and exit 2, the builder needs `trim`, which is in the vendored file from question 1. That ties this question to the first one.

## Done-list items that could pass on a wrong result

1. **`test_search_finds`**
   - No fixture note has the word inside a longer word, so a whole-word match (`grep -w`) passes. That breaks the spec's own rule that `rope` finds `ropes`.
   - If the test checks that the two lines appear in order, not that stdout equals exactly those two lines, extra output gets through.
   - Since the builder writes the test, an empty function that returns 0 also prints `ok`. That's true of items 1 to 4.

2. **`test_search_plain_text`**
   - `a.c` and `.*` catch regex and glob matching. They don't catch a word that looks like an option. `grep -iF "$word"` without `--` passes, but `search -v` would then print every note that lacks the next argument, or error out.

3. **`test_search_no_match`**
   - The missing-file rule ("counts as no match") has no test. A `grep` on a missing file exits 2 with an error on stderr, and this item still passes.
   - Stderr isn't checked, so a "no match" message there passes even though the spec says no match prints nothing.

4. **`test_search_missing_word`**
   - It only exercises the `search` path. An implementation could print the new usage line only there and leave the old line in the `*)` branch for `notes bogus`. This item passes, and `test_usage` still passes because it checks only the `usage:` prefix. But the spec says the usage line "becomes" the new one everywhere.

5. **README: `grep -c "notes search" README.md` prints 1**
   - Any line containing that phrase passes, even one that describes the command wrongly, such as calling the word a pattern or omitting the exit codes.
   - It's also too strict in the other direction: a correct README that mentions the command on two lines fails.

6. **`bash scripts/gate.sh` exits 0**
   - The gate passes when `lib/strings.sh` is edited against the vendoring rule.
   - No item checks that "nothing about `add` or `list` changes". The two existing tests cover only adding one note and listing a missing file. For example, a change to how `add` joins several arguments would pass.