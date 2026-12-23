The spec has a done list. I checked its factual claims against the repo: the gate passes today, `search rope` prints the usage line and exits 2, and `git grep` gives the 4 hits it describes. Those claims hold. There's one open question, and five of the six done items could pass on a wrong result.

## Question to settle before planning

**1. What does `search` do with more than one word, or with a word that is only spaces?** The spec says `search <word>` but doesn't cover `notes search buy rope` or `notes search ' '`.
- With several words, the tool could join them into one phrase (as `add` does with `$*`), use only the first, or treat it as a usage error with exit 2.
- A spaces-only word could count as empty (exit 2), or match every note that has a space in it.

Each choice changes the argument handling, what `test_search_missing_word` covers, and the README text. This is a product call, so I wouldn't guess it.

Also, the spec says "Status: awaiting approval". Under this repo's process, nothing gets built until it's approved.

## Done items that could pass on a wrong result

**Items 1–4 (all four new tests).** Each item only checks that an `ok   test_…` line prints. The builder writes both the code and the test, so a test with weak assertions still prints `ok`. Only the reviewer stands in the way, and nothing here can be checked mechanically. The specific gaps for each item:

**1. `test_search_finds`**
- **Substring rule untested.** None of the fixture notes has `rope` inside a longer word. A whole-word match (`grep -wi`) passes, even though the spec says `rope` must find `ropes`.
- **Order untested.** `Buy rope` comes before `ROPE ladder` in the file and also in alphabetical order, with or without case. Output sorted alphabetically instead of oldest-first passes.
- **Extra lines allowed.** The item says "prints `Buy rope` then `ROPE ladder`", not "only". A check like "contains both, in order" lets extra lines through.

**2. `test_search_plain_text`**
- `a.c` and `.*` only test `.` and `*`. Code that escapes just those two characters passes, while `^`, `[`, `\` or `+` still act as patterns. An unbalanced `[` could even crash the search.
- The item doesn't say whether `search a.c` must exit 0.

**3. `test_search_no_match`**
- **Missing notes file untested.** The spec says a missing file counts as no match (exit 1). The obvious build, `grep -iF -- "$word" "$file"` under `set -e`, exits **2** and prints "No such file" to stderr. That's the usage error's exit code. Every test creates its file, so this bug passes.

**4. `test_search_missing_word`**
- **Weak usage check.** If the test checks the usage line the way `test_usage` does (just the `usage:` prefix), the old line passes.
- **Line 7 never checked.** If the builder prints a new usage line only in a search branch, `bin/notes:7` keeps the old line. Then `notes bogus` shows the old usage while `test_usage` still passes, because it only checks the prefix. Nothing checks that the shared usage line at `bin/notes:7` changed.
- **Stdout unchecked.** Nothing checks that stdout stays empty on exit 2.

**5. README names the new command.** This item passes today, before any change: `grep -c notes README.md` already matches the title and every `bin/notes` mention. A check that would actually catch a missing doc is `grep -c 'notes search' README.md` printing 1 or more.

**6. `bash scripts/gate.sh` exits 0.** This is the only check behind "nothing about `add` or `list` changes". The existing tests cover little: one single-word add followed by a list, and a list with no file. A change to multi-word `add`, or to `list` output when there are several notes, would pass.