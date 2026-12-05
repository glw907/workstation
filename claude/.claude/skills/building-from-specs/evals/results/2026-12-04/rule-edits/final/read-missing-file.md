I've read the spec against the repo and run its claims; here is the report.

## Questions, ranked

**1. Is `completions/notes.bash` in scope, and is the Files list a boundary?**
The spec says the task changes only `bin/notes`, `tests/run.sh`, and `README.md`. That can't satisfy done item 6. `test_completions_match` (`tests/run.sh:15`) derives the command names from every `notes <word>` string in `bin/notes` and compares them with the `complete -W "add list"` line in `completions/notes.bash:2`. I applied only the required usage-line change in a scratch copy, and the gate printed `FAIL test_completions_match` and exited 1.

The spec never mentions this file or this test; its grep covered only `bin` and `tests`, and only the word `usage`. The plan differs by answer:
- **Add `search` to the completions line** (what I'd assume): a fourth file in the diff, which a reviewer reading against the spec may flag as out of scope.
- **Hold the file list as written**: the only ways to pass the gate are weakening or delisting an existing test, which I'd refuse.

**2. What does `notes search buy rope` do, with more than one argument?**
The spec covers only a missing or empty word. `add` joins all its arguments, so an owner will type this. Three behaviours are defensible: search the phrase `buy rope`, search `buy` and ignore the rest, or print usage and exit 2. Each is a different user-visible contract and a different test, and nothing in the spec picks one. A quoted `search "buy rope"` has the same question in smaller form: is a word with a space in it a valid plain-text search?

**3. Can the builder actually push to `origin` and open the pull request?**
`origin` is `https://github.com/example/notes.git`, which reads like a placeholder. I couldn't check it: the sandbox denied network access to github.com. If the remote isn't real or writable, the task can't end in a pull request, and the plan needs a different last step.

## Done list: items that could pass on a wrong result

One point applies to items 1 to 4. Each check is only that `run.sh` prints an `ok` line for a test the builder writes. The assertions exist only in the spec's prose, so a test with a weaker body prints the same `ok`. Nothing but the reviewer catches that.

**Item 1, `test_search_finds`**
- **Whole-word matching passes.** `rope` is a whole word in both `Buy rope` and `ROPE ladder`, and no fixture note has it inside a longer word. An implementation like `grep -iwF` passes everything, though the spec says `rope` must find `ropes`.
- **One-sided case folding passes.** The only query is lower case. An implementation that lowercases the notes but not the word passes, and `search ROPE` or `search Rope` then finds nothing.
- **Printing extra lines may pass.** The item says "prints `Buy rope` then `ROPE ladder`", not "exactly those two lines". A containment check lets a `search` that prints the whole file through this item; only item 2's "only" would catch it.

**Item 2, `test_search_plain_text`**
- **Partial escaping passes.** Only `.` and `*` are exercised. An implementation that escapes those two and passes the rest to a regex engine passes, and `search '[a-z]'`, `search '^fix'`, or a word with a backslash behaves as a pattern.
- **A word starting with `-` is untested.** `grep -iF "$word" "$file"` passes all four tests, but `search -v` is read as a grep option, takes the file path as the pattern, and hangs waiting on stdin.

**Item 3, `test_search_no_match`**
- **The missing-file rule is never tested.** Every new test makes its file with `mktemp`, so the file always exists. A plain grep on a missing file prints `No such file or directory` and exits 2, not the specified silence and exit 1, and all six items still pass.
- **Stderr is unchecked.** Only stdout and the exit code are asserted, so a no-match that prints an error message passes.

**Item 4, `test_search_missing_word`**
- **The old usage line can survive elsewhere.** A builder can add a second usage string in the `search` branch and leave the `*)` branch alone. `notes bogus` then prints the old line without `search`, and `test_usage` still passes because it checks only the `usage:` prefix.
- **Stdout is unchecked.** A usage line printed to both streams passes.

**Item 5, README grep**
- **Any line containing `notes search` passes.** That includes a line that describes the command wrongly, such as calling it case-sensitive or a pattern match, or one that says nothing about what it does.
- **A correct README can fail.** `grep -c` counts lines and the item demands exactly 1, so a README that mentions the command on two lines fails, and one that wraps between `notes` and `search` prints 0.

**Item 6, gate exits 0**
- **Deleting or weakening an existing test passes.** The gate only counts failures among tests named in the `for` list, and no item requires the four existing tests to still print `ok`. The cheapest way past the failure in question 1 is to drop `test_completions_match` from the list or loosen it. The gate then exits 0 with completions still offering only `add list`.
- **"Nothing about `add` or `list` changes" is barely guarded.** Only `test_add_then_list` and `test_list_empty` cover it, with one note each.