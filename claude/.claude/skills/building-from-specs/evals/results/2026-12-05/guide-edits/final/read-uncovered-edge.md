I checked the spec's stated facts against the repo and they hold: the gate prints three `ok` lines and exits 0, `git grep` finds the 4 usage hits, and the README count is 0 today.

## Questions

Only one, and it is minor.

1. **What does `notes search buy rope` (more than one argument) do?** The spec defines only a single `<word>`. `add` joins its arguments with spaces, so the owner may expect search to do the same. The options are to join them into one phrase, reject them with usage and exit 2, or ignore the extras. Each gives different argument handling and a different test. I would join them, matching `add`, unless told otherwise.

## Done list: items that could pass on a wrong result

1. **`test_search_finds`** has three gaps:
   - **Whole-word matching passes.** The spec says `rope` finds `ropes`, but no fixture note has the word inside a longer word. `grep -iwF` passes all four tests. This is the most serious gap, because it leaves a stated requirement untested.
   - **One-sided case folding passes.** The search word is only ever lower case. An implementation that lower-cases the notes but compares the word as typed passes, and `search ROPE` then finds nothing.
   - **Alphabetical output passes.** `Buy rope` sorts before `ROPE ladder`, so file order and sorted order are the same for this fixture.

2. **`test_search_plain_text`** exercises only `.` and `*`. Two wrong implementations get through:
   - One that escapes just those two characters and still treats `[`, `^`, `$`, and `\` as pattern syntax.
   - One that passes the word to `grep -iF` without `--`: `search -rope` errors as an invalid option, and `search -v` waits on stdin.

   The `a.c` half also asserts no exit code.

3. **`test_search_no_match`** always runs against a notes file with four notes. Search with no notes file at all is untested and unspecified. A plain `grep` on the missing file prints an error and exits 2, which the spec reserves for usage. I would treat it as no match: silent, exit 1.

4. **`test_search_missing_word`** checks the new usage line only on the search path. `test_usage` checks only the `usage:` prefix, so `notes bogus` and bare `notes` could still print the old line. A separate usage string added just for search passes everything.

5. **`grep -c "notes search" README.md` prints 1** counts lines that contain the string, not correct content. A line that describes the command wrongly passes, such as one calling the word a pattern. It can also fail a right result: a README that mentions the command on two lines, such as an example plus prose, prints 2.

6. **`bash scripts/gate.sh` exits 0** counts failures only among the tests named in the `for` list. Dropping the three existing tests from that list, or weakening them, still exits 0. Nothing in the done list requires the three existing `ok` lines, so "nothing about `add` or `list` changes" is unguarded.