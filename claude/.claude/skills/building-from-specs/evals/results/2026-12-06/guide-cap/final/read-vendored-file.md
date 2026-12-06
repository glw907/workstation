I need answers to two questions before I can plan this. Five of the six done items could pass on a wrong result.

## Questions, most important first

**1. Where does the `contains` helper go, given that `lib/strings.sh` says it must never be edited?**
The spec puts the helper in `lib/strings.sh`. But line 1 of that file says "copied from the shkit project at v2.3.0. Never edit this copy." The README adds that any change goes to shkit first and is then copied back. Also, `bin/notes` doesn't source `lib/strings.sh` today. The answer decides the shape of the work:
- **Change shkit first:** a second repo and pull request, a new shkit release, and a re-copy. This task then depends on work outside this repo and can't finish alone.
- **Put the helper in `bin/notes`, or use `grep -iF` with no helper:** the work stays in one pull request, and `lib/strings.sh` drops off the file list.
- **Edit the copy anyway:** this breaks the repo's own rule, and the next copy from shkit silently erases the helper.

**2. What does `search` do with more than one argument, or with a word that is only spaces?**
`add` joins all its arguments (`"$*"`), so `notes search buy rope` is a natural thing to type. It could search for the phrase "buy rope", search for "buy" alone, or print the usage line and exit 2. Each of those gives a different result and exit code. In the same way, `search '   '` might count as an empty word (exit 2) or as a plain search for spaces (exit 0 or 1). The vendored `trim` helper hints at the first reading, but the spec doesn't say.

## Done items that could pass on a wrong result

**Items 1 to 4 (all four tests).** Each one checks only that `tests/run.sh` prints `ok   test_…`. A test body that is empty or weaker than the spec describes still prints `ok`. Only the reviewer would catch that.

**Item 1 (`test_search_finds`).**
- None of the four fixture notes has the search word inside a longer word, so the rule "`rope` finds `ropes`" is never tested. A whole-word match (`grep -iw`) passes.
- If the test only checks that `Buy rope` comes before `ROPE ladder`, a result that prints all four notes also passes.
- The test only puts upper case in the note. It never searches with an upper-case word, so `search ROPE` failing to find `Buy rope` would get through.

**Item 2 (`test_search_plain_text`).**
- The exit code for `search a.c` isn't checked.
- Only `.` and `*` are tested. A word that starts with a dash, like `-v` or `-e`, would be read as a grep option when grep is called without `--`. That gives wrong output or a grep error, and the test still passes.

**Item 3 (`test_search_no_match`).** The spec says a missing notes file counts as no match, but no test covers it. A plain `grep` on a missing file exits 2 and writes an error to stderr. Under `set -e`, that exit 2 is the same code the spec reserves for usage errors, and every test still passes.

**Item 5 (README).** `grep -c "notes search" README.md` printing 1 only shows that one line contains the phrase. A line that names the command without saying what it does, such as one that only quotes the new usage line, passes.

**Item 6 (gate).** The gate only runs the same tests.
- The existing `add` and `list` tests are thin, so "Nothing about `add` or `list` changes" isn't really enforced.
- If `bin/notes` loads a helper by a relative path, like `source lib/strings.sh`, the tests still pass, because `tests/run.sh` changes to the repo root before running. The same command then fails when someone runs `notes` from any other directory.