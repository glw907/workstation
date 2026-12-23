I read `spec.md`, `bin/notes`, `tests/run.sh`, `scripts/gate.sh` and `README.md`, and ran the gate. It still exits 0 with `ok` on all three tests, and `bin/notes search rope` prints the usage line and exits 2, so the spec's factual claims hold.

## Questions to answer before planning

1. **Is item 1 meant to say `passed test_search_finds`?** The runner can only print `ok   <name>` or `FAIL <name>` (`tests/run.sh:16`), and items 2–4 use `ok   `. There are two ways to satisfy item 1 as written:
   - Change the runner's output format. That changes every line it prints, which conflicts with "nothing about add or list changes" in spirit.
   - Have the test echo the word "passed" itself.

   If it's a typo for `ok   `, the plan is one runner change; if it isn't, it's two. A reviewer checking against the spec word for word would reject the obvious fix.

2. **Is `github.com/example/notes` the real remote?** `origin` is set to that URL, which looks like a placeholder. The task has to end in a pull request. If the remote isn't real, the last step can't happen, and the plan needs a different place to put the result.

There's nothing else I'd need to ask. Arguments that start with `-` and multi-word arguments are things I can decide myself.

## Done-list items that could pass on a wrong result

There's a problem across items 1–4. The runner uses `set -uo pipefail` without `-e`, and it counts a test as passing if the function's last command succeeds. In a test that checks two or three things on separate lines, a failed early check is ignored. I confirmed this: `t(){ false; true; }; t` returns 0. Items 2, 3 and 4 each check more than one thing, so any one of their early checks could fail and still print `ok`.

- **Item 1 (`test_search_finds`):**
  - **Whole-word matching gets through.** The spec says `rope` must find `ropes`, but no test note has `rope` inside a longer word. A whole-word search such as `grep -Fiw` would pass.
  - **Extra output gets through.** The item only says the output is `Buy rope` then `ROPE ladder`, not that it's *only* those lines. A check for "contains" would let extra lines pass.
- **Item 2 (`test_search_plain_text`):** The exit code of `search a.c` isn't checked, so printing the right line with exit 1 passes. The multi-check problem above applies here too.
- **Item 3 (`test_search_no_match`):**
  - **The missing-file case is untested.** The test's notes file comes from `mktemp`, so it always exists. A plain `grep` on a missing file prints an error to stderr and exits 2, which breaks "a missing notes file counts as no match", and nothing catches it.
  - **Exit status alone isn't enough.** If the test only checks the exit status, any failure that happens to exit 1 also passes.
- **Item 4 (`test_search_missing_word`):**
  - **The old usage line could pass.** If the test checks the prefix the way `test_usage` does (`${err%% *}` = `usage:`), the old usage line passes. The item needs to say the whole stderr must equal the new line.
  - **The multi-check problem applies.** The test covers `search` and `search ''` as two cases, so a failure in the first can be hidden.
- **Item 5 (README):** `grep -c "notes search" README.md` printing 1 only shows the phrase is on exactly one line. A README that describes the command wrongly (as case-sensitive, a regex, or whole-word) passes. The check also fails on a correct README that names the command on two lines, say a description plus an example.
- **Item 6 (gate exits 0):** The gate runs only the tests named in the `for` list, so it says nothing about tests left out of it. "Nothing about add or list changes" isn't covered by any item. The existing tests only check a one-line `add` then `list` and an empty `list`. A change to `list`'s output for files with more than one line, or to how `add` joins its arguments, would pass.