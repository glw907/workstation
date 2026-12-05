Two questions are left, and all six done-list items can pass on a wrong result. I checked the spec's other claims against the repo and they hold: the gate prints three `ok` lines and exits 0, `search rope` prints usage and exits 2, the `usage` grep gives 4 hits, and the README count is 0.

## Questions, ranked

1. **Which file does done item 1 mean?** It runs `bash tests/run_all.sh`, but `tests/` holds only `run.sh`, and items 2–4 and the Files section all name `tests/run.sh`.
   - If it is a typo, nothing changes.
   - If a second runner is meant, that is a fourth file outside the Files list, and `scripts/gate.sh` would not run it.
   - I would plan on `run.sh`, but a builder held to the literal list cannot satisfy item 1 as written.

2. **What does `notes search buy rope` do with more than one argument?** The spec covers only a missing or empty word. `add` joins its arguments with spaces, so joining into a phrase, a usage error (exit 2), and silently ignoring `rope` are all defensible. Each is visible to the owner, and the choice also settles whether a quoted `search "buy rope"` is a supported phrase search.

One thing I could not verify: whether `origin` (`github.com/example/notes`) accepts a pull request. The sandbox blocked the network check, and the name reads like a placeholder.

## Done list: items that pass on a wrong result

I wrote the four tests as described and ran deliberately wrong implementations against them; each one below got four `ok` lines.

- **Item 1 (`test_search_finds`)**
  - Whole-word matching (`grep -iwF`) passes, because no fixture note has the word inside a longer word. `rope` then misses `ropes`, which the spec requires.
  - Lowercasing only the note and not the word passes, because the test only queries in lowercase. `search ROPE` then finds nothing.
  - If the builder creates `tests/run_all.sh` to satisfy the literal text, the test passes there and the gate never runs it.

- **Item 2 (`test_search_plain_text`)**
  - Escaping only `.` and `*` in a regex passes. `search '[a'` then exits 2 with a grep error instead of exit 1.
  - Passing the word to grep without `-e` or `--` passes. `search -v` then treats the word as an option and waits on stdin; this is what hung my first run.

- **Item 3 (`test_search_no_match`)**
  - Nothing tests "a missing notes file counts as no match". Every wrong implementation I tried exits 2 with a `No such file` error on a missing file.

- **Item 4 (`test_search_missing_word`)**
  - Printing the new usage line only from the search branch passes, with `bin/notes:7` left unchanged. `notes bogus` then still prints the old line, because `test_usage` checks only the `usage:` prefix.

- **Items 1–4 together**
  - `tests/run.sh` has no `set -e`, so a test function returns only its last command's status. A test written as separate assertion lines prints `ok` when only the final one holds. For item 2 that means `search a.c` could print both `fix` notes.

- **Item 5 (README)**
  - `grep -c "notes search"` counts lines containing the string, so any single line passes, including one that describes the command wrongly (as a pattern, or as case-sensitive).
  - It also fails a correct README that mentions the command on two lines.

- **Item 6 (gate)**
  - Exit 0 covers "nothing about `add` or `list` changes" only through three thin tests. `test_list_empty` checks output but not exit status, so `list` starting to exit 1 on a missing file gets through.
  - The gate also exits 0 when a new test is left out of the `for` list. Items 2–4 catch that; item 1 does not while it names the other file.