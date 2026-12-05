I checked the spec's claims against the repo and they hold: the gate prints three `ok` lines and exits 0, `git grep` finds the 4 hits, and the README count is 0. The spec has a done list. Two questions are left, and five of the six done items can pass on a wrong result.

## Questions, ranked

1. **What does `notes search buy rope` do, with more than one argument?** `add` joins all its arguments, so the owner will likely type this unquoted. The spec only says `<word>`. The options are to join the arguments into one phrase, to exit 2 with usage, or to use the first and ignore the rest. Each needs a different test, and ignoring the rest silently returns notes the owner didn't ask for.

2. **What does `search rope` do when the notes file doesn't exist?** I would treat it as no match: print nothing and exit 1. The obvious grep implementation instead prints `No such file or directory` and exits 2, which is the usage exit code. No done item covers this, so that behaviour would ship unless the plan adds a test.

## Done list: items that pass on a wrong result

- **Item 1 (`test_search_finds`)** has three gaps:
  - **Whole-word matching passes.** No fixture note has `rope` inside a longer word, so an implementation like `grep -w` gets through, though the spec says `rope` finds `ropes`.
  - **One-sided case folding passes.** The query is always lowercase, so an implementation that lowercases only the notes gets through; `search ROPE` would then find nothing.
  - **Sorted output passes.** `Buy rope` then `ROPE ladder` is both file order and alphabetical order, so "oldest first" isn't checked.

- **Item 2 (`test_search_plain_text`)** has two gaps:
  - **A word starting with `-` is untested.** `grep -iF "$word" "$file"` without `--` passes, yet `search -v` treats the word as an option and hangs reading stdin.
  - **Glob characters are only caught by luck.** A bash `[[ $line == *$word* ]]` match fails on `.*` only because one fixture note contains a dot. `search 'a?c'` would wrongly print both `fix a.c` and `fix abc`, and `search '*'` would print everything.

- **Item 4 (`test_search_missing_word`)** has two gaps:
  - **The old usage line can survive.** The test checks the new line only on the `search` path. `test_usage` stays as it is and checks only the `usage:` prefix, so `notes bogus` and bare `notes` could still print the old line.
  - **Stdout isn't checked.** Usage printed to both streams, or notes printed before the usage line, passes.

- **Item 5 (README grep)** passes on any single line containing `notes search`, including a wrong description or "notes search is not supported". Because `grep -c` counts lines, it also fails a correct README that mentions the command on two lines.

- **Item 6 (gate exits 0)** exits 0 today, so it proves nothing new. The task edits `tests/run.sh`, and the gate still passes if an existing test is weakened or dropped from the `for` list. "Nothing about `add` or `list` changes" rests on two thin tests.

Item 3 (`test_search_no_match`) holds as written.