I checked the spec's stated facts against the repo and they hold: the gate passes, the `usage` grep gives 4 hits, `search rope` exits 2 today, and the README count is 0. Two questions remain, and every item in the done list can pass on a wrong result.

## Questions, ranked

1. **Does a search with no match exit 1 or 0?** "What gets built" says exit 1, and item 2 asserts exit 1 for `search '.*'`. Item 3 asserts exit 0 for `search zzz`. No consistent implementation satisfies both, so the builder must either special-case one or weaken a test. The answer also sets the exit code for a missing notes file, which "counts as no match", and anything scripted around `notes search` depends on it.

2. **Can the builder push to `github.com/example/notes` and open a pull request there?** The spec makes the pull request the way work ends. The checkout has no remote-tracking branch for `origin`, and the sandbox denied my `git ls-remote`, so I could not confirm the repo exists or accepts pushes. If it does not, the plan needs a different final step.

## Done list: items that could pass on a wrong result

One gap applies to items 1 to 4: each is checked by an `ok` line, which proves only that a function of that name returned 0. Whether it asserts what the item says has to be read from the test itself.

1. **`test_search_finds`**
   - A whole-word matcher (`grep -w`) passes. Both fixture hits for `rope` are whole words, so the rule that `rope` finds `ropes` is never exercised.
   - The item says "prints `Buy rope` then `ROPE ladder`", not "only". A test written as "contains, in order" also passes output with extra lines.

2. **`test_search_plain_text`**
   - A word that starts with a dash is untested. `grep -iF "$word"` without `--` passes, yet `search -v` would be read as an option.
   - If the answer to question 1 is exit 0, the second assertion demands the wrong exit code.

3. **`test_search_no_match`**
   - As written it requires exit 0, which the prose calls wrong. An implementation that always exits 0 passes this item.
   - The missing notes file is never tested, because every fixture creates the file with `mktemp`. With `set -e`, a bare `grep` on a missing file prints an error and exits 2, and still passes all six items.

4. **`test_search_missing_word`**
   - It checks the usage line only on the `search` path. An implementation that adds a second, new usage line for `search` and leaves `bin/notes:7` unchanged passes: `notes bogus` still prints the old line, and `test_usage` checks only the `usage:` prefix.
   - Stdout is not checked, so printing notes to stdout before the usage error also passes.

5. **`grep -c "notes search" README.md` prints 1**
   - Any single line containing the string passes, including one that describes the command wrongly (as case-sensitive, or as a pattern) or does not describe it at all.
   - It also fails a right result: a README that mentions the command on two lines prints 2.

6. **`bash scripts/gate.sh` exits 0**
   - The gate runs only the names in the `for` list. It still exits 0 if the three existing tests are dropped from the list or weakened, and no item requires their `ok` lines to still print.
   - "Nothing about `add` or `list` changes" rests on those three tests alone, and they do not cover multi-word `add`, for example.