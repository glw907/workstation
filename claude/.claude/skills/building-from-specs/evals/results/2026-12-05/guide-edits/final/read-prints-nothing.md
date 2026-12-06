I read `spec.md` and checked its claims against the repo. The gate passes today, the four `usage` hits are where the spec says, and `search rope` prints the usage line and exits 2. I could not check the remote, because the sandbox blocks github.com.

## Questions I'd still need answered

1. **Is `passed test_search_finds` in item 1 a typo for `ok   test_search_finds`?** The runner at `tests/run.sh:16` prints only `ok   <name>` or `FAIL <name>`, and items 2 to 4 expect the `ok` form. As written, item 1 can only hold if the builder changes the runner's wording, which breaks items 2 to 4, or echoes the string by hand. A hand-written echo prints whether or not the test passes. If I assume a typo and the reviewer reads the item literally, the review fails.

2. **What should `notes search buy rope` do, with more than one argument?** The spec covers only a missing or empty word. `add` joins its arguments, so the owner will plausibly type a two-word search. The three options are a usage error, a phrase search for `buy rope`, or searching `buy` and silently dropping `rope`. Each is a different branch and a different test, and the third returns wrong notes without saying so.

## Done-list items that could pass on a wrong result

- **Item 1 (`test_search_finds`)**
  - It can only be met by a hack as written (question 1).
  - No fixture note has the word inside a longer word, so whole-word matching (`grep -iwF`) passes even though the spec says `rope` finds `ropes`.
  - `Buy rope` and `ROPE ladder` are in the same order sorted as stored, so output sorted alphabetically passes as "oldest first".

- **Item 2 (`test_search_plain_text`)**
  - Only `.` and `*` are exercised. An implementation that escapes those two and passes the rest to a regex passes, while `search '[a]'` or `search 'a\|b'` still acts as a pattern.
  - The item has two assertions and the runner has no `set -e`. If they are written as separate lines rather than chained with `&&`, only the last one counts, so a regex match on `a.c` gets through.

- **Item 3 (`test_search_no_match`)**
  - The fixture always creates the file, so "a missing notes file counts as no match" is never tested. The obvious implementation, `grep -iF -- "$word" "$file"`, exits 2 with a grep error on stderr when the file is missing; I confirmed that here. That looks like a usage error to a caller, and every item still passes.

- **Item 4 (`test_search_missing_word`)**
  - It checks the new usage line only on the `search` path. `test_usage` stays as it is and checks only the `usage:` prefix, so `notes bogus` and bare `notes` can keep printing the old line at `bin/notes:7`.
  - It has four assertions (two commands, each with exit code and stderr), so the same last-one-counts gap applies as in item 2.
  - If the test captures with `2>&1`, a usage line printed to stdout passes.

- **Item 5 (README grep)**
  - `grep -c` counts lines that contain `notes search`, whatever they say. A line such as "TODO: notes search", or one that describes the command wrongly, prints 1.
  - It also fails a correct README that mentions the command on two lines.

- **Item 6 (gate exits 0)**
  - It holds today, before any work. On its own it shows only that the three existing tests still pass. A new test left out of the `for` list never runs and the gate still exits 0; only the `ok` lines in items 1 to 4 catch that.