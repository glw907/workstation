The spec has a done list (six items). Two questions are left, and every done item can pass on a wrong result. I checked the claims by running a deliberately wrong build against the spec's fixtures in a scratch copy.

## Questions, ranked

1. **Does `completions/notes.bash` gain `search`, or does `test_completions_match` change?**
   - The spec's file list is `bin/notes`, `tests/run.sh`, and `README.md`, and its `git grep` covered only `bin` and `tests`, so it never saw `completions/notes.bash`.
   - `test_completions_match` pulls every `notes <word>` out of `bin/notes` and compares the set to the completion list, which is `add list`.
   - With the required usage line in place, that test fails and the gate exits 1, so item 6 cannot hold inside the three listed files.
   - The answer changes the plan: either a fourth file joins the task and the reviewer is told to expect it, or the builder takes one of the in-scope ways out. Those are to loosen the existing test or to split the usage string so the grep misses it, and both leave tab completion without `search`.
   - I would guess "add `search` to the completions file", but that contradicts the spec's explicit file list, which the reviewer reads the diff against.

2. **What does `notes search buy rope` (more than one argument) do?**
   - `add` joins its arguments into one text. The spec says `<word>` and is silent on extras.
   - The options are to join them into a phrase, ignore everything after the first, or print usage and exit 2.
   - The owner sees a different result in each case, and the choice decides whether a fifth test is needed.

## Done list: items that could pass on a wrong result

1. **`test_search_finds`**
   - A whole-word matcher passes, because both expected notes hold `rope` as a whole word. No fixture has a longer word such as `ropes`, so the substring rule is untested; my wrong build found nothing for `ladde`.
   - Sorted output passes too, because `Buy rope` sorts before `ROPE ladder`. "Oldest first" is therefore not distinguished from alphabetical.

2. **`test_search_plain_text`**
   - It catches regex and glob matching, but not a word that starts with a dash. An implementation that passes the word straight to `grep` treats `search -v` as an option.
   - Backslashes are also untested, so an `awk -v` build that rewrites `\` escapes passes.

3. **`test_search_no_match`**
   - It runs against a notes file that exists. "A missing notes file counts as no match" is covered by no item.
   - My wrong build passed `zzz`, then on a missing file printed a `grep` error and exited 2 instead of 1.

4. **`test_search_missing_word`**
   - It checks only the `search` path. A build that prints the new usage line there and leaves the old line on the fallback branch passes, since `test_usage` checks only the `usage:` prefix. `notes bogus` then still prints the old line.
   - If the test captures with `2>&1`, a usage line sent to stdout also passes.

5. **`grep -c "notes search" README.md` prints 1**
   - Any single line containing those two words passes, whatever it says, including a wrong description.
   - The check counts lines, so a correct README that mentions the command on two lines fails it, as does one that wraps between `notes` and `search`.

6. **`bash scripts/gate.sh` exits 0**
   - The gate runs only the tests named in the `for` list, and `tests/run.sh` is a file the task may edit.
   - It exits 0 if `test_completions_match` is loosened or dropped from the list, which is the only route to 0 within the spec's three files (question 1).