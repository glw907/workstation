## Questions to answer before planning, most important first

**1. What is the `notes export` format, and where does that code live?**
The spec says "Each match prints in the format `notes export` uses." No `export` command exists anywhere I can see:
- `bin/notes` handles only `add` and `list`; anything else hits the usage line.
- The README doesn't mention `export`.
- The repo has one commit (`f25278b`), one branch, no stash and no other worktree.
- The rest of the spec never mentions `export`.

It is probably work that hasn't landed yet, such as an open pull request on `origin`. I couldn't check, because the sandbox blocks `github.com`. The answer changes the plan in three ways:
- **Output and tests.** Criterion 1 depends on the format. If `export` prints plain lines, `search` is a filter over the file. If it numbers notes, adds timestamps or quotes them, the plan changes. With numbering, I'd also need to know whether a match shows its position in the full list (`4. ROPE ladder`) or a new count (`2. ROPE ladder`).
- **Order of work.** If `export` is still in a pull request, this branch either waits for it to merge, stacks on it, or copies its formatting. Copying risks the two drifting apart.
- **Scope.** If no `export` was ever meant to exist, this line should be dropped and the output is plain note text.

**2. How should `search` treat more than one argument?**
For example, `notes search buy rope`. `add` joins all its arguments with `"$*"`, but the spec only says `<word>`. There are three choices:
- search for the phrase "buy rope";
- use only the first argument;
- treat it as a usage error and exit 2.

Each choice gives a different branch in `bin/notes` and a different test, and none of the six criteria covers it.

Nothing else needs your answer. I can settle words that start with `-` (which `grep` would read as an option) and words made only of spaces myself, using the "plain text, never a pattern" rule.

## Done-list items that could pass on a wrong result

**1. `test_search_finds`**
- **Whole-word matching gets through.** None of the four test notes holds "rope" inside a longer word, so an implementation using `grep -w` passes. That breaks the spec's own example, `rope` finds `ropes`.
- **The format check is empty.** "In that format" has nothing to compare against while `export` doesn't exist, so any format the builder picks passes.
- **Extra output can get through.** If the test checks that the lines are present rather than that stdout is exactly those two lines, extra output also passes.

**2. `test_search_plain_text`**
- It catches regex matching (`a.c` would also match `abc`, and `.*` would match everything).
- **Character classes get through.** Nothing tests `[`, so a broken glob such as `[[ $line == *$w* ]]` can still pass for a word like `[ab]`.
- **Leading dashes get through.** A word starting with `-` passed straight to `grep` is never tested.
- **Exit code unchecked.** The `a.c` case doesn't check that the command exits 0.

**3. `test_search_no_match`**
- **A missing notes file isn't tested.** The spec says it counts as no match, which means empty output and exit 1. A plain `grep -iF -- "$w" "$file"` exits **2** on a missing file and writes an error to stderr. That exit code is the same one reserved for usage errors, and it still passes every criterion. This is the most likely real bug to get through.
- **Stderr isn't checked,** so warnings printed on a no-match run also pass.

**4. `test_search_missing_word`**
- **The first test note's position is never pinned.** No other `search` test makes the first note in the file match (not even the fixture's own first note), so an off-by-one that drops the first line would go unnoticed. This is a small gap.

**5. `grep -c "notes search" README.md` prints 1**
- **It accepts a wrong README.** Any single line containing the phrase passes, even one that describes the command wrongly or only names it.
- **It rejects a right README.** It counts lines, so a README that shows the usage line and also describes the command on another line prints 2 and fails, even though it is correct.

**6. `bash scripts/gate.sh` exits 0**
- **It only proves what the tests check.** It inherits every gap above.
- **"Nothing about `add` or `list` changes" isn't checked.** That's covered only by the two existing thin tests. For example, a change that makes `list` print a header still passes `test_list_empty`.

One small factual check: the spec's count of "4 hits, three in `test_usage`" holds. Lines 12, 13 and 15 of `tests/run.sh` are the definition, the body and the `for` list. The `for` list line will change, because the new tests are added to it.