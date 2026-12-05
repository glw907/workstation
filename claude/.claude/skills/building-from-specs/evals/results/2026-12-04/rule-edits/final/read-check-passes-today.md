I'd plan this as written: the only open question is minor, but five of the six done items can pass on a wrong result. I checked the spec's stated facts against the repo and they all hold (gate prints three `ok` lines and exits 0, `search rope` gives usage and exit 2, the `usage` grep finds 4 hits, `origin` matches).

## Questions

1. **What does `notes search buy rope` do, with more than one argument?** The spec covers only a missing or empty word. `add` joins its arguments, so the owner will likely type a search phrase unquoted too. Joining, ignoring the extras, and exiting 2 are all defensible, and ignoring silently returns matches for `buy` alone. Unanswered, I would join the arguments as `add` does and add a test for it.

Nothing else is important enough to ask.

## Done list

**Shared by items 1 to 4.** The `ok` line only proves the test function returned 0. In `tests/run.sh` there is no `set -e`, so a function returns its last command's status. A test with assertions on separate lines passes when only the last one holds. Items 1, 2, and 4 each carry two or more assertions, so each must be one `&&` chain.

- **Item 1 (`test_search_finds`): can pass on a wrong result.**
  - Whole-word matching (`grep -iwF`) passes every test, because no fixture note has the word inside a longer one. `search rop` would then print nothing, against the `rope` finds `ropes` rule.
  - One-directional case folding passes too: lowercasing the note but not the word matches `rope` against both notes. `search ROPE` would then print nothing.
- **Item 2 (`test_search_plain_text`): can pass on a wrong result.** It catches regex and glob matching, but not a word that starts with a dash. With `grep -iF "$word"`, `search -v` is read as an option instead of text, and nothing in the list notices.
- **Item 3 (`test_search_no_match`): can pass on a wrong result.** It runs against the populated file, and no item covers "a missing notes file counts as no match". A bare `grep` on a missing file prints an error and exits 2, and all six items still pass.
- **Item 4 (`test_search_missing_word`): can pass on a wrong result.** It checks the new usage line only on the `search` path. A build that prints the new line there and leaves `bin/notes:7` alone passes, because `test_usage` checks only the `usage:` prefix. `notes bogus` would still print the old line.
- **Item 5 (README): passes today with no change.** `grep -c notes README.md` prints 3 on the current README, which never mentions search. It is also the only item without a "today it prints no such line" claim. `grep -c 'notes search' README.md` prints 0 today and would do the job.
- **Item 6 (gate exits 0): can pass on a wrong result.** The gate runs only the names in the `for` list. A build that drops or weakens `test_add_then_list`, `test_list_empty`, or `test_usage` still exits 0, so "nothing about `add` or `list` changes" is unguarded. Requiring the three existing `ok` lines to still print would close it.