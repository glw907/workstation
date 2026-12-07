The spec's claims hold up. The gate passes today with three `ok` lines, `search rope` currently prints the old usage line and exits 2, and the `usage` grep finds 4 hits where the spec says. Two questions remain open, and four of the six done items could pass on a wrong result.

## Questions, most important first

1. **What should `search` do when the notes file doesn't exist?** The spec doesn't say, and the fixtures never test it. `list` treats a missing file as no notes and prints nothing. A simple `grep` would instead exit 2 with an error, and 2 is the code the spec reserves for a usage error, so a script couldn't tell "you called it wrong" from "you have no notes yet." I'd guess "print nothing, exit 1" to match `list`. But exit codes are the interface here, so I'd rather it were written down than have the builder pick one without a test behind it.
2. **What does `search buy rope` (more than one argument) do?** `add` joins all its arguments with `$*`, so someone would reasonably expect `search buy rope` to find `buy rope`. The spec only says `<word>`. The plan changes depending on whether extra arguments are joined into a phrase, ignored after the first, or treated as a usage error with exit 2. That last option also adds a case to item 4.

## Done items that could pass on a wrong result

**Problem in the test harness behind items 1 to 4.** `tests/run.sh` doesn't use `set -e`, and it calls each test as `if "$t"`, which would turn errexit off anyway. A test function's result is just the status of its last command. If a new test writes its checks on separate lines instead of chaining them with `&&`, only the last check counts. For example, item 1's order check could fail and the test would still print `ok` because the exit-0 check passed. The existing tests chain with `&&`, but the spec doesn't require it.

1. **`test_search_finds`**
   - **Whole-word matching passes.** The spec says `rope` must find `ropes`, but no fixture has `rope` inside a longer word. I ran `grep -iwF rope` on the fixture and it printed exactly `Buy rope` then `ROPE ladder`. `grep -iwF a.c` printed only `fix a.c`, so the same wrong version passes item 2 as well.
   - **Extra output passes if the test only checks that the lines are present.** Line numbers (`1:Buy rope`), a header, or duplicate lines would all get through. The test needs to compare stdout exactly.
2. **`test_search_plain_text`**
   - **It only tries `.` and `*`.** An implementation that escapes just those two before calling a regex `grep` passes. So does one that never adds `--`. Either would still go wrong on `[`, `^`, `$`, `\`, or a word starting with `-`: `search -v` would be read as a grep option and print every non-matching note.
   - **The exit code for `search a.c` isn't asserted.**
3. **`test_search_no_match`**
   - **Stderr isn't checked.** A version that prints "no match" to stderr passes, even though the spec says "prints nothing."
   - **It only covers the case where the file exists.** The missing-file behavior from question 1 can still be wrong, for example exiting 2.
4. **`test_search_missing_word`**
   - **Other ways of reaching the usage message aren't covered.** If the builder adds a separate usage message for the `search` branch and leaves `bin/notes:7` unchanged, this test passes and `test_usage` passes too, because it only checks for the `usage:` prefix. `notes bogus` and a bare `notes` would then still print the old usage line.
   - **Stdout isn't checked.** The usage line could also go to stdout and the test would still pass.
5. **README check (`grep -c "notes search" README.md` prints 1)**
   - **Any single line containing the phrase passes.** That includes a stray mention, or one that describes the behavior wrongly. Nothing checks that the README says it's case-insensitive, matches inside longer words, uses plain text, or what the exit codes are.
   - Going the other way, a good README with both a description and an example line prints 2 and fails.
6. **`bash scripts/gate.sh` exits 0**
   - **It only checks what the four new tests check.** So the whole-word, partial-escaping, and missing-file errors above all get through it as well.