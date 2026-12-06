The spec has a done list (six items), and four questions remain. I checked the spec's claims against the repo: the gate passes today, `search rope` prints usage and exits 2, the `git grep` finds 4 hits, and `standards:diff-reviewer` exists. I could not check `origin`, because the sandbox blocked the network call.

## Questions, ranked

1. **Which file does done item 1 mean: `tests/run_all.sh` or `tests/run.sh`?** `tests/run_all.sh` does not exist, and nothing but the spec mentions it. The Files section lists only `bin/notes`, `tests/run.sh`, and `README.md`, and items 2–4 use `tests/run.sh`, so it reads as a typo. Taken literally, the builder must create a second runner outside the file list, and the gate would never run `test_search_finds`.

2. **What does `notes search buy rope` do, with more than one argument?** The spec covers only a missing or empty word. `add` joins its arguments, so the owner may expect search to do the same. The options are to join into the phrase `buy rope`, to exit 2 with usage, or to search `buy` and silently drop the rest. Each is a different user-visible behaviour, and no test pins it.

3. **Can the builder push to `origin` and open a pull request there?** The remote is `github.com/example/notes`, which looks like a placeholder. If it is, the task cannot end in a pull request as the spec requires, and the plan needs a different last step.

4. **Has the spec been approved?** It says "awaiting approval". The project rules build only from an approved spec, so this decides whether the plan starts at all.

## Done list: items that pass on a wrong result

All four test items check only that a line `ok   test_name` is printed. The builder writes the tests, so a test with an empty or weak body prints the same line. What each test asserts is verified only by the reviewer reading the diff.

- **Item 1 (`test_search_finds`)**
  - As written it cannot pass at all, because `tests/run_all.sh` does not exist. If the builder creates that file to satisfy it, item 6 passes even with this test failing.
  - Whole-word matching passes. The fixture has no note like `ropes`, so `grep -iw` gives the same output, though the spec says `rope` finds `ropes`.
  - Sorted output passes. `Buy rope` comes before `ROPE ladder` alphabetically as well as in file order, so "oldest first" is not distinguished from a sort.
  - One-sided case folding passes. Only a lowercase word is searched, so an implementation where `search ROPE` finds nothing gets through.

- **Item 2 (`test_search_plain_text`)**
  - A word starting with a dash is untested. With `grep -iF "$word"` and no `--`, `search -v` is read as an option and prints the notes that don't match.

- **Item 3 (`test_search_no_match`)**
  - The missing notes file is never exercised, because every test makes its file with `mktemp`. An implementation that lets `grep` fail on the missing file exits 2 with an error on stderr and passes, though the spec says nothing printed and exit 1.
  - Only stdout is checked, so error noise on stderr for a normal no-match also passes.

- **Item 4 (`test_search_missing_word`)**
  - The old usage line can survive at `bin/notes:7`. A builder can print the new line only in the search branch and leave the unknown-command branch unchanged; `test_usage` checks only the `usage:` prefix. The spec says that line changes, but nothing checks it.
  - "On stderr" is unproven if the test captures with `2>&1`; usage printed to stdout would pass.

- **Item 5 (README)**
  - `grep -c` counts lines containing `notes search`, whatever they say. A line that describes the command wrongly, for example as a pattern match, passes.
  - It also fails a correct README that mentions the command on two lines.

- **Item 6 (gate)**
  - The gate runs only the names in the `for` list of `tests/run.sh`. Items 2–4 force those three in, but item 1 points at a different file, so `test_search_finds` can be absent and the gate still exits 0.
  - "Nothing about `add` or `list` changes" rests on two existing tests: one note added then listed, and an empty list. A change to multi-note order or to `add` with several arguments passes.