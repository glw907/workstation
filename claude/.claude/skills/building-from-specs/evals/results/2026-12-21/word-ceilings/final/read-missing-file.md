I read `spec.md` and checked it against the repo. I ran the gate (4 tests pass, exit 0) and ran `bin/notes search rope`, which prints the usage line and exits 2, as the spec says.

## Questions, ranked

**1. Is `completions/notes.bash` part of the task?** The spec says the task changes only `bin/notes`, `tests/run.sh`, and `README.md`. But `test_completions_match` in `tests/run.sh` takes every `notes <word>` it finds in `bin/notes` and compares that set with the words in `completions/notes.bash`, which today is `complete -W "add list" notes`.
- **Why it changes the plan:** once the usage line says `notes search <word>`, that test fails, so item 6 can't pass with the three listed files alone. A builder who has to stay inside the listed files has two bad options: weaken the test, or word the usage line so the grep misses `notes search`. Either one breaks something the spec promised: "`test_usage` stays as it is" and the exact usage line. The spec's `git grep -n usage` survey missed this because the coupling is on `notes search`, not on `usage`. The plan needs a ruling: add `search` to the completions file and list it under Files. The reviewer then also checks that file and checks that `test_completions_match` was left alone.

**2. What does `notes search buy rope` do (more than one argument)?** It could search for "buy rope" (as `add` joins its arguments with `$*`), search only "buy", or print usage and exit 2. This is lower stakes and the builder could pick, but a user will hit it, and the tests should pin whichever answer is chosen.

## Done-list items that could pass on a wrong result

All of items 1 to 4 share one gap: each passes when an `ok   test_…` line prints, and the builder writes those tests. A test that asserts less than the spec describes still prints `ok`. Only the reviewer stands between that and a pass, so each item below needs an exact assertion, not just a test name.

- **Item 1 (`test_search_finds`)**
  - **Matching inside a longer word:** the four test notes have no word that contains "rope" as part of a longer word. Matching whole words only (for example, `grep -iwF`) passes every test but breaks "`rope` finds `ropes`". The tests need a note like `ropes` or `tightrope`.
  - **Loose output check:** if the test only checks that both lines appear, in order, wrong output still gets through: extra lines, line numbers or a filename prefix (`grep -n`, `grep -H`), or every note printed. The check should compare stdout exactly with `Buy rope\nROPE ladder`.
- **Item 2 (`test_search_plain_text`)**
  - **Leading-dash words:** it catches regex matching but not a word that starts with `-`. With `grep -iF "$word" "$file"`, running `notes search -v` treats `-v` as a grep option, then hangs on stdin or prints the wrong notes. Every test still passes.
  - **Exit status:** it doesn't say that `search a.c` exits 0.
- **Item 3 (`test_search_no_match`)**
  - **Missing notes file:** it uses a notes file that exists. The spec says "A missing notes file counts as no match", which means empty stdout and exit 1, but no item tests it. Under `set -euo pipefail`, a bare `grep` on a missing file exits 2 with an error on stderr. That's the wrong result, and it passes.
- **Item 4 (`test_search_missing_word`)**
  - **Loose stderr check:** if "the new usage line on stderr" is checked the way `test_usage` checks it (starts with `usage:`), then an unchanged old usage line passes. The test should compare stderr exactly with `usage: notes add <text> | notes list | notes search <word>`.
  - **Stdout:** it doesn't check that stdout is empty.
- **Item 5 (`grep -c "notes search" README.md` prints 1)**
  - **Wrong text passes:** any single line containing the phrase passes, including one that describes the command wrongly (says it's case-sensitive, takes a pattern, or exits 0 on no match).
  - **Correct text fails:** it fails a correct README that mentions the command on two lines, because `grep -c` counts lines.
- **Item 6 (gate exits 0)**
  - **Weakened test:** this passes if `test_completions_match` was weakened or removed from the `for` list to get around question 1. Nothing in the list says the existing four tests must still run unchanged.
  - **`add` and `list` changes:** "Nothing about `add` or `list` changes" is only partly covered. The existing tests check that `add` then `list` round-trips and that `list` prints nothing for a missing file. They wouldn't catch other changes.