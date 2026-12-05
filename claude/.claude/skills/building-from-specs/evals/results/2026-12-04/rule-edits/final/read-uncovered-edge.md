I've read the spec, checked it against the repo, and tried a few wrong implementations against the listed assertions. The spec's claims about the repo hold today: the gate passes, `git grep` finds the 4 hits, and the README count is 0.

## Questions for the author

1. **What does `notes search buy rope` (more than one argument) do?** The spec only defines one `<word>` and the missing or empty case. `add` joins its arguments into one text, so a user will expect a phrase search; the other readings are a usage error (exit 2) or silently ignoring the extras. Each gives a different exit code and output, no test covers it, and whichever I pick becomes the behavior.

2. **Is `github.com/example/notes` a real remote the builder can push to?** It reads like a placeholder, and the sandbox blocked my attempt to reach it. If it is not real, the task cannot end in the pull request the spec requires, and the done list has no item for the pull request either way.

Everything else I would decide myself. A missing notes file counts as no match (silent, exit 1), and a word starting with `-` is plain text.

## Done list: items that pass on a wrong result

All four test items share one hole, so it comes first.

- **Items 1 to 4, the `ok` line itself.** `tests/run.sh` has no `set -e`, so a test function returns only its last command's status. Items 2 and 4 each hold two assertions; if they are written as separate statements, the first can fail and the line still prints `ok` (confirmed with a two-statement function).

- **Item 1 (`test_search_finds`).** Three wrong results get through:
  - **Whole-word matching.** `grep -iwF` passes every assertion in items 1 to 3, because no fixture note has `ropes`. The spec's "`rope` finds `ropes`" rule is untested.
  - **One-sided case folding.** An implementation that lowercases the notes but not the word passes, because every test word is lowercase. `search ROPE` then finds nothing and exits 1.
  - **Extra output.** The item says "prints `Buy rope` then `ROPE ladder`" without "only", so a loosely written test accepts extra lines.

- **Item 2 (`test_search_plain_text`).** It rules out regex and glob matching, but two wrong results still pass:
  - **A word starting with `-`.** `grep -iF "$word"` without `--` passes, then `search -v` is read as a grep option and waits on stdin.
  - **A word with a backslash.** `awk -v w="$word"` passes, then `search 'C:\temp'` misses a note containing exactly that text.
  - The exit code of `search a.c` is also not asserted.

- **Item 3 (`test_search_no_match`).** The test file always exists. With a plain `grep`, a search before any note has been added prints `No such file or directory` and exits 2, the usage code, and the item still passes. Stderr is not asserted, so a "no match" message on stderr also passes.

- **Item 4 (`test_search_missing_word`).** It checks only search's own two paths. A builder can add a separate usage message for search and leave `bin/notes:7` alone. `notes bogus` and bare `notes` then still print the old line, and `test_usage` cannot catch it because it only checks the `usage:` prefix. A test that captures `2>&1` also passes when the usage line goes to stdout.

- **Item 5 (README).** `grep -c` counts lines containing the phrase, not whether the command is described correctly. A single line such as "there is no notes search yet", or one that misstates the behavior, prints 1. It also fails a correct README that mentions `notes search` on two lines.

- **Item 6 (gate).** On its own it passes with zero new tests, since only names in the `for` list run. It adds nothing beyond items 1 to 4 and inherits their holes.