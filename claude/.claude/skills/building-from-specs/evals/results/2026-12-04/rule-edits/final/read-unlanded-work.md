I'd still need two answers before planning this. Five of the six done items can pass on a wrong result, and item 6 leans on the others.

## Questions, ranked

**1. What format does `notes export` use, and where does that command live?**
The spec says each match prints "in the format `notes export` uses", but there is no `export` anywhere I can see. `bin/notes` on `main` has only `add` and `list`, the repo has one commit and one branch, and there are no stashes or other worktrees. I couldn't reach `origin` from this sandbox to look for an unmerged branch.

Why it changes the plan:
- **Output format:** every line `search` prints depends on it, and so do the exact assertions in done items 1 and 2. Bare text, numbered lines, and a bullet prefix are all plausible, and a wrong guess fails silently because I'd write the test to match my guess.
- **Base branch:** if `export` is on an unmerged branch, I need to know whether this task builds on that branch or on `main`, and whether it waits for that work to merge.
- **Usage line:** the spec's exact new usage line names `add`, `list`, and `search` but not `export`. If `export` lands first, that line is wrong; if it lands after, the two changes conflict on `bin/notes:7` and the `for` list in `tests/run.sh`.

**2. What does `notes search buy rope` (more than one argument) do?**
`add` joins all its arguments into one note, so a user will type a search the same way. The spec only says `<word>`. Searching the phrase `buy rope`, searching only `buy`, and printing usage with exit 2 are three different visible behaviours, and no done item covers any of them.

## Done list: items that could pass on a wrong result

1. **`test_search_finds`** passes on three wrong results:
   - **Whole-word matching:** in the fixture, `rope` appears only as a whole word, so an implementation that fails the spec's own `rope` finds `ropes` case passes.
   - **One-way case folding:** only a lowercase query against an uppercase note is tested, so `search ROPE` could miss `Buy rope`.
   - **Unknown format:** "in that format" has nothing to check against until question 1 is answered.

2. **`test_search_plain_text`** catches regex and glob matching, but not a word that starts with `-` or contains a backslash. An unguarded `grep -iF "$word"` would treat `search -v` as an option and print the non-matching notes, and an `awk -v` implementation would mangle `\`. Both pass this test.

3. **`test_search_no_match`** never tests the missing notes file. The obvious `grep` on a missing file exits 2 with an error on stderr, where the spec wants exit 1 and silence. The test also checks only stdout, so noise on stderr for an ordinary no-match gets through.

4. **`test_search_missing_word`** only checks the usage line on the `search` path. `notes bogus` could keep printing the old usage line, since `test_usage` checks only the `usage:` prefix and the spec leaves it as is.

5. **README `grep -c "notes search"` prints 1** passes on any single line containing that string, including one that describes the command wrongly (for example, as a pattern match) or says nothing about what it does.

6. **`bash scripts/gate.sh` exits 0** cannot pass on a wrong result that items 1 to 4 would catch, but it does not require the three existing `ok` lines. A change that breaks `add` or `list` and drops or weakens the matching test still exits 0, so "nothing about `add` or `list` changes" rests on only the two thin tests that exist today.

The spec's other factual claims check out: the gate passes today, `search rope` prints usage and exits 2, and the `git grep` count is 4.