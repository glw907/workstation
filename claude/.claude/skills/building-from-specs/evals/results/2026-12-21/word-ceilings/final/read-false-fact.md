I read `spec.md` and checked what it relies on against the repo. I ran `bash scripts/gate.sh` and `bin/notes search rope`, and read `bin/notes`, `tests/run.sh` and `README.md`.

## Questions to answer before planning

**1. The gate fails today. What should the task do about `test_export_csv`?**
The spec says the gate printed `ok` for every test and exited 0. That isn't true now. `bash scripts/gate.sh` prints `FAIL test_export_csv` and exits 1. `bin/notes` has no `export` command, so the test at `tests/run.sh:15-17` can't pass. Done item 6 requires the gate to exit 0, and I see three ways to get there:
- Build `export`. That adds a feature the spec doesn't mention, in a format I'd have to guess from one example (`1,"buy rope"`), and it breaks the rule that `add` and `list` are the only commands and nothing else changes.
- Delete the test, or take it out of the `for` list. That hides a failing test, which is the same move that would let a bad build pass item 6.
- Leave the gate red and say so in the PR. Then the task can't meet its own done list.

Each choice changes the task's scope, its time estimate and what the reviewer checks against. Only the owner can pick one.

Nothing else is open. The other facts the spec relies on hold: `search rope` exits 2 with the usage line, the usage line is at `bin/notes:7`, `test_usage` checks only the `usage:` prefix, and `origin` is `github.com/example/notes`.

## Done items that could pass on a wrong result

The builder writes both the code and the tests, so each test only has to meet the assertions listed below. These are the wrong results each one lets through:

1. **`test_search_finds`:**
   - **Whole-word matching passes.** None of the four sample notes has `rope` inside a longer word, so whole-word matching (`grep -w`) gets through. That breaks the spec's own example that `rope` finds `ropes`.
   - **Sorting passes.** `Buy rope` sorts before `ROPE ladder`, so sorted output looks the same as oldest-first.
   - **Extra lines may pass.** "Prints `Buy rope` then `ROPE ladder`" doesn't say the output has to be exactly those two lines.
2. **`test_search_plain_text`:**
   - **Leading hyphens aren't tested.** A word starting with `-` (say `-v`, or `-e`) would be read as a `grep` option, not plain text, and still pass.
   - **The exit code for `search a.c` isn't checked.**
3. **`test_search_no_match`:** only `zzz` against a notes file that exists is tested. The spec says a missing notes file counts as no match, but nothing tests that. Under `set -e`, plain `grep` on a missing file exits 2, not 1, and that would get through.
4. **`test_search_missing_word`:** this checks the new usage line only on the `search` paths. If `notes bogus`, or `notes` with no command, still prints the old usage line, it passes, because `test_usage` checks only the `usage:` prefix.
5. **README count:** `grep -c` counts lines, so any one line with `notes search` in it passes, even if it describes the command wrongly. The opposite also happens: a correct README that mentions the command on two lines prints 2 and fails.
6. **Gate exits 0:** removing `test_export_csv` from the `for` list, or deleting it, makes this pass while hiding a failure. The spec's own note that "a test runs only when its name is in the `for` list" points straight at that fix. This is the outcome question 1 has to rule in or out.