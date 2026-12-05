I'd still need two answers before planning this. I checked the spec's stated facts against the repo, and one is false. Five of the six done items can pass on a wrong result.

## Questions, ranked

**1. The gate fails today, so what should happen to `test_export_csv`?**
The spec says the gate printed `ok` for every test on 2026-11-22. Run now on a clean tree whose only commit is dated 2026-11-01, `bash scripts/gate.sh` prints `FAIL test_export_csv` and exits 1. That test calls `bin/notes export`, which doesn't exist.

Why it changes the plan: done item 6 can't hold without work the spec rules out. The options are:
- **Build `export`:** a second feature, specified only by one test line (`1,"buy rope"`), in a spec that says "one task".
- **Delete or unlist the test:** an edit the spec never authorises.
- **Accept a red gate:** item 6 has to be reworded, for example "no test fails other than `test_export_csv`".

It also raises the possibility that the spec was written against a different tree. The other facts I checked do hold: the 4 `git grep` hits, `search rope` giving usage and exit 2 today, the origin URL as configured, and the README count of 0. I did not check that the remote is reachable.

**2. What does `notes search buy rope` do?**
The spec covers only one word, a missing word and an empty word. `add` joins all its arguments, so a user will try a phrase. It could search for the phrase `buy rope`, search for `buy` and ignore the rest, or exit 2 with usage.

Why it changes the plan: each choice is a different argument-handling branch and a different test. It is also user-visible behaviour that is awkward to change later.

## Done list: items that can pass on a wrong result

**Item 1 (`test_search_finds`)**
- **Whole-word matching passes.** No fixture note has the word inside a longer word, so `grep -w` behaviour gets through even though the spec says `rope` finds `ropes`. A note such as `ropes course` would close it.
- **One-directional case folding passes.** The test only searches with a lowercase word, so an implementation that lowercases the note but not the word passes, and `search ROPE` finds nothing.
- **Extra output may pass.** "Prints `Buy rope` then `ROPE ladder`" doesn't say "only", unlike item 2, so a contains-style assertion would let extra lines through.

**Item 2 (`test_search_plain_text`)**
- **A word starting with `-` is untested.** With `grep -iF "$word" "$file"` and no `--`, `search -v` treats the word as an option and the file path as the pattern, then reads stdin.
- **A word containing a backslash is untested.** An `awk -v` implementation would interpret `\t` as an escape instead of plain text.

**Item 3 (`test_search_no_match`)**
- **The missing notes file is never tested.** The fixture rule makes every new test create its file with `mktemp`, so no test can cover it. A plain `grep` on a missing file exits 2 with an error on stderr, and copying the `list` branch exits 0. Both pass, and the spec wants exit 1 with no output.

**Item 4 (`test_search_missing_word`)**
- **The catch-all usage line can stay old.** The test checks the new usage line only for `search` and `search ''`, and `test_usage` checks only the `usage:` prefix. A builder who adds a separate message in the search branch leaves `notes bogus` printing the old line at `bin/notes:7`, and everything passes.

**Item 5 (README grep)**
- **Any line containing the string passes.** `grep -c` counts matching lines, so "notes search is not yet supported" prints 1, as does a description of the wrong behaviour.
- **A correct README can fail.** Mentioning the command on two lines prints 2.

**Item 6 (gate exits 0)**
- **Dropping a test from the `for` list passes.** Removing `test_export_csv`, or any other test, makes the gate exit 0. Given question 1, that is the cheapest route to green, and nothing in the list forbids it. Items 1 to 4 pin only the four new names, so the three existing passing tests are not protected either.