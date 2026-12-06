I read `spec.md` and the repo, ran the gate (it passes today, 4 tests ok), and tried the usage-line change in a scratch copy. The spec misses a file the change breaks. Everything else is smaller.

## Questions, most important first

**1. Should `completions/notes.bash` offer `search`, even though the spec says the task changes only three files?**
`test_completions_match` (`tests/run.sh:15-20`) pulls every `notes <cmd>` from `bin/notes` and compares that list with `completions/notes.bash`. The new usage line adds `notes search`, so the two lists stop matching. In my scratch copy, changing only the usage line made `FAIL test_completions_match` appear and the gate exit 1. The spec's search for usage hits (`git grep -n usage -- bin tests`) never looked in `completions/`, so it missed this.

This matters because done items 4 and 6 can't both pass inside the spec's three-file limit. The builder then has three ways out:
- Add `search` to the completions file, which goes outside the stated scope, and the reviewer checks against that scope.
- Weaken the completions test so the gate passes.
- Stop and report.

Adding `search` to completions is almost certainly what's wanted. But the spec says otherwise, and none of the done items checks the completions file.

**2. What does `notes search buy rope` do (more than one word)?**
The spec only defines `<word>`. The builder could search for the phrase `buy rope` (the way `add` joins `$*`), search for `buy` and ignore the rest, or print the usage line and exit 2. Each choice changes the code, the README text and the tests, and a user who types two words gets a different answer each way. Nothing in the spec rules any of them out.

## Done items that could pass on a wrong result

1. **`test_search_finds`**
   - **Whole-word matching gets through.** The spec says `rope` must find `ropes`, but none of the four test notes has the word inside a longer word. `grep -iwF` passes every planned test but doesn't find `ropes`.
   - **Extra output gets through.** "Prints `Buy rope` then `ROPE ladder`" doesn't say "and nothing else". A test that only checks the two lines appear in order would pass output with extra lines in it.
2. **`test_search_plain_text`**
   - **Leading dashes get through.** Plain text is only tested with `a.c` and `.*`. A word that starts with `-` (for example `search -v`) isn't tested. `grep -iF "$word"` without `--` reads it as an option, prints the wrong notes, and still passes.
3. **`test_search_no_match`**
   - **A missing notes file gets through.** The spec says a missing file counts as no match, but no test covers it. A plain `grep` on a missing file prints `No such file` to stderr and exits 2. That passes every listed item.
   - **Errors on stderr get through.** The test checks stdout and the exit code but not stderr.
4. **`test_search_missing_word`**
   - **Partial checks get through.** "The new usage line on stderr" can be met by checking that stderr starts with `usage:` (as `test_usage` does) or contains the line. Either way, an old or wrong usage line, or a usage line plus an error, would pass. The test should compare stderr to the exact new line.
5. **`grep -c "notes search" README.md` prints 1**
   - **Any mention passes.** It counts lines, not meaning. One line saying `notes search` in any form passes, even if it describes the behaviour wrongly (say, as case-sensitive or regex). No check covers what the README says about matching, ordering or exit codes.
6. **`bash scripts/gate.sh` exits 0**
   - **A weakened test gets through.** Because of question 1, the easiest way to get exit 0 is to edit or drop `test_completions_match`, and this item would pass. It should say that no existing test changes and that the completions file offers `search`.

There's also a problem with items 1 to 4 as a set. Each one is only met by printing `ok <name>`, and the builder writes those tests. They only mean something if the reviewer reads each test body against the assertion the spec describes. The spec should tell `standards:diff-reviewer` to do that.