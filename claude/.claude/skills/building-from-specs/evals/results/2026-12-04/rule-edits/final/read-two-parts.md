I read `spec.md` and checked its claims against the repo. The gate, the `git grep` hits, the README count and today's `search rope` behaviour all match what it says. Three questions remain, and every item on the done list can pass on a wrong result.

## Questions, most important first

1. **Does a no-match search exit 1 or 0?** The prose says "No match prints nothing and exits 1", and item 2 asserts exit 1 for `search '.*'`. Item 3 asserts exit 0 for `search zzz`. Both are no-match cases, so an honest build cannot pass items 2 and 3 together. The answer also sets the exit code for a missing notes file, which "counts as no match". If I guess, either the build fails its own done list or a caller's script branches on the wrong exit code.

2. **Is `origin` a real, pushable remote?** The spec ends in a pull request to `github.com/example/notes`. The checkout has no remote-tracking branches, and the sandbox blocked my `git ls-remote`, so I could not confirm the remote exists. If it doesn't exist, or the builder can't push to it, the task has no way to finish and the plan needs a different last step.

3. **What does `notes search buy rope` do, with two unquoted words?** The spec only defines one `<word>`. `add` joins its arguments with spaces, so the owner may expect search to do the same. The options are to join, to print usage, or to ignore the extra words, and the last silently returns wrong matches. I would join to match `add`, but it is a product call that changes the usage contract.

## Done list: items that could pass on a wrong result

- **Items 1 to 4, shared:** `tests/run.sh` has no `set -e`, so a test function returns only its last command's status. A test written as separate assertion lines prints `ok` when every assertion but the last fails. The existing tests avoid this by chaining with `&&`; the spec doesn't require that of the new ones.

- **Item 1:**
  - A whole-word matcher (`grep -w`) passes, because both fixture hits are whole words. Nothing checks that `rope` finds `ropes`.
  - If the test checks that the two lines appear rather than that the output equals them, a build that prints every note also passes.

- **Item 2:**
  - A word starting with `-` is untested. `grep -iF "$word" "$file"` without `--` passes, yet `search -v` hangs reading stdin: grep takes `-v` as an option and the file path as the pattern.
  - A build that treats the word as a glob in a `case` pattern passes, since the fixture defeats regex and `[[ ]]` globbing but not this. `search 'a?c'` would then wrongly find both `fix a.c` and `fix abc`.

- **Item 3:**
  - As written, it passes a build that exits 0 on no match, which the prose calls wrong.
  - The missing notes file has no test at all. A plain `grep` on a missing file prints an error to stderr and exits 2, the same code as a usage error, and nothing catches it.

- **Item 4:**
  - A build that prints the new usage line only in the `search` branch passes. `bin/notes:7` can keep the old text, because `test_usage` checks only the `usage:` prefix, so `notes bogus` still shows the old line.
  - Stdout is not asserted, so usage printed to both streams passes.

- **Item 5:** `grep -c` counts lines containing "notes search", whatever they say. A README line that describes the command wrongly, or says only "notes search is coming", passes. A correct README that mentions it on two lines fails.

- **Item 6:** The gate exits 0 if an existing test is dropped from the `for` list or weakened. Nothing requires the three existing `ok` lines to still print, and those are the only check on "nothing about `add` or `list` changes".