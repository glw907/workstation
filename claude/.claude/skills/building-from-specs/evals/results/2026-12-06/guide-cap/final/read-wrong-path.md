I read `spec.md` and checked its claims against the repo. They hold: the gate passes today, `git grep` finds the four `usage` hits it describes, `search rope` exits 2, and `origin` is `github.com/example/notes`.

## Open questions

1. **Done item 1 says `bash tests/run_all.sh`. Should it be `tests/run.sh`?** No `tests/run_all.sh` exists. Every other item, the Files section and "What it rests on" point to `tests/run.sh`. I'd guess it's a typo, but it's a done check, so a wrong guess matters either way:
   - If it's a typo, the builder adds `test_search_finds` to the `for` list in `run.sh`, and item 1 fails as written.
   - If a new runner was meant, the task adds a file the Files section doesn't list. That runner's tests also wouldn't run in the gate unless `gate.sh` changes, and `gate.sh` isn't in the task either.

Nothing else is important enough to ask. Multi-word arguments and words that start with `-` are mine to decide.

## Done items that could pass on a wrong result

- **Item 1 (`test_search_finds`)**
  - **Wrong path:** A builder who reads it literally could create `tests/run_all.sh`. That file could print `ok   test_search_finds` while the gate never runs the test.
  - **Whole-word match gets through:** The test data has no word with "rope" inside it (no `ropes`). So a whole-word search like `grep -w` passes, even though the spec says `rope` must find `ropes`.
  - **Extra output gets through:** "prints `Buy rope` then `ROPE ladder`" doesn't say "and nothing else." A test that only checks for those lines in order would pass extra output.
- **Item 3 (`test_search_no_match`)**
  - **Missing notes file is never tested:** It only uses a file that exists. The spec says a missing file counts as no match: empty output, exit 1. A plain `grep -Fi -- "$word" "$file"` on a missing file exits 2 and prints an error. That passes every done item.
- **Item 4 (`test_search_missing_word`)**
  - **Old usage line gets through:** If the test copies `test_usage` and checks only for the `usage:` prefix, the unchanged old usage line passes. Only a reviewer who compares the assertion to "the new usage line" would catch it. The item should require an exact match against `usage: notes add <text> | notes list | notes search <word>`.
- **Item 5 (README)**
  - **Any mention passes:** `grep -c "notes search"` counts lines that contain the phrase. Any line passes, even "notes search is coming later" or a line that gets the behavior wrong.
- **Item 6 (gate exits 0)**
  - **Unlisted tests aren't checked:** The gate runs only the tests named in the `for` list. A search test left out of that list, or put in another file per item 1, still lets the gate exit 0.
  - **`add` and `list` aren't fully protected:** "Nothing about `add` or `list` changes" has no done item of its own. The existing tests would miss a change that keeps their two narrow checks passing, such as `list` erroring on an empty file.

Items 2 and 3, apart from the missing-file gap, are tight. `search a.c` and `search '.*'` catch a pattern search, and `search zzz` pins the no-match result.