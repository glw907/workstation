I checked the spec's claims against the repo, and one is false: the gate fails today. That drives the top question.

## Questions

**1. The gate is red today. What should happen to `test_export_csv`?**
The spec says `bash scripts/gate.sh` printed `ok` for every test and exited 0 on 2026-11-22. Run now, it prints `FAIL test_export_csv` and exits 1. That test calls `bin/notes export`, which doesn't exist, and the repo's only commit (2026-11-01) predates the claimed run, so this tree never passed.

Done item 6 can't hold unless the builder does one of three things, and the spec authorizes none of them:
- **Build `export`:** new scope, with the CSV format guessed from one assertion.
- **Drop or edit the test:** deletes someone's stated intent to make the gate green.
- **Leave it red:** item 6 fails and the pull request can't close.

Each is a different plan, with a different size against the 30-minute estimate.

**2. Was the spec written against this tree?**
A green gate on 2026-11-22 suggests a checkout where `export` exists. This clone has only `main` with one commit, and I couldn't reach `origin` from the sandbox to compare. If `origin/main` is ahead, the line numbers, the "4 hits" count, and the usage line may all be stale. The plan would then start by syncing rather than editing.

**3. What does `notes search buy rope` (two unquoted arguments) do?**
`add` joins its arguments, so the owner may well type this. Joining into the phrase `buy rope`, exiting 2, and silently searching only `buy` are all consistent with the spec. The last would return wrong notes with no warning. I'd join to match `add`, but it is the owner's visible behavior and no test pins it.

## Done list: items that pass on a wrong result

1. **Item 1 (`test_search_finds`):** whole-word matching passes. Every fixture has `rope` as a standalone word, so `grep -iwF` satisfies all four tests while breaking "`rope` finds `ropes`". No fixture has the word inside a longer word.
2. **Item 2 (`test_search_plain_text`):** partial escaping passes. Only `.` and `*` are exercised, so an implementation that treats `[`, `?`, `\`, `^` or `$` as special gets through. So does one that passes a word like `-v` to grep as an option. The exit code of `search a.c` isn't asserted either.
3. **Item 3 (`test_search_no_match`):** the missing-file rule is untested. Every test makes its file with `mktemp`, so a plain `grep` on a missing file (exit 2 plus an error on stderr) passes, where the spec requires no output and exit 1. Stderr isn't checked for the ordinary no-match case.
4. **Item 4 (`test_search_missing_word`):** the old usage line can survive at `bin/notes:7`. A builder can add a second, new usage line inside the `search` branch; `notes bogus` then still prints the old one. `test_usage` checks only the `usage:` prefix, so nothing catches it. The usage line also printed to stdout would pass.
5. **Item 5 (README grep):** any single line containing `notes search` passes, including one that describes the command wrongly or says it isn't supported. The check can also fail on a right result: a README that mentions the command on two lines prints 2.
6. **Item 6 (gate exits 0):** removing `test_export_csv` from the `for` list, or weakening its assertion, turns the gate green. The spec itself notes that a test runs only when it is in that list, and nothing in the done list says the four existing tests must still run and print `ok`.

Items 1 to 4 also check only that an `ok` line appears. The assertions are described in prose, so a test written weaker than the prose still satisfies the item as worded.