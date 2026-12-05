I've read the spec, checked its claims against the repo, and probed the done list with a few wrong implementations. The spec's stated facts hold (gate passes, 4 `usage` hits, `search rope` exits 2 today), except that I couldn't reach `origin` from this sandbox.

## Questions, ranked

1. **Is `passed test_search_finds` in item 1 a typo for `ok   test_search_finds`?** The runner only ever prints `ok   <name>` or `FAIL <name>`. As written, item 1 can only be met by changing the runner's output (which breaks items 2–4) or by having the test echo the string itself. I'd assume a typo, but a builder held to the literal list can't finish honestly.

2. **Does `github.com/example/notes` exist, and can the builder push to it?** The name looks like a placeholder, and the sandbox blocked my check. If it isn't real, the task has no way to end in a pull request, and the plan needs a different finish.

3. **What does `notes search buy rope` do when the word isn't quoted?** `add` joins its arguments, so the owner will likely type search the same way. Searching for `buy rope`, searching for `buy` alone, and printing usage are three different user-visible behaviours, and the spec picks none.

## Done list: items that could pass on a wrong result

One thing applies to items 1–4: the runner has no `set -e`, so a test function returns only its last command's status. A test written as separate assertion lines prints `ok` when every assertion but the last fails (I confirmed this). Items 2 and 4 each carry two assertions, so they're the most exposed.

- **Item 1.**
  - **Whole-word matching passes.** `grep -iFw` gives exactly the expected output on this fixture, because no note contains `ropes`. The spec's "`rope` finds `ropes`" is never checked.
  - **One-sided case folding passes.** Every search word in the tests is lowercase, so an implementation that lowercases the notes but not the word passes, and `search ROPE` finds nothing.
  - **Sorted output passes.** `Buy rope` sorts before `ROPE ladder`, so alphabetical order looks the same as oldest first.
  - **Extra lines may pass.** The item says "prints A then B", not "only", so a loose test would accept them.

- **Item 2.** A word starting with a dash is untested. `grep -iF "$word"` without `--` passes, yet `search -v` is read as an option. Partial escaping (only `.` and `*`) also passes, leaving `[a-c]` or a backslash as a pattern. The `a.c` half doesn't assert the exit code.

- **Item 3.** It only covers a notes file that exists. "A missing notes file counts as no match" has no check: a grep-based build exits 2 with `No such file or directory` on stderr and still passes everything. Stderr isn't asserted either.

- **Item 4.** Stdout isn't checked, so a usage line printed to both streams passes. Otherwise it's sound if the test compares the full line.

- **Item 5.** `grep -c` counts lines containing the string, so any one line passes, including a bare mention with no description or a wrong one. It also fails a correct README that mentions the command on two lines or wraps between `notes` and `search`.

- **Item 6.** The gate exits 0 today with no work done. It also exits 0 if an existing test is dropped from the `for` list or weakened. Nothing requires the three current tests to still print `ok`, which is the only check on "nothing about `add` or `list` changes".