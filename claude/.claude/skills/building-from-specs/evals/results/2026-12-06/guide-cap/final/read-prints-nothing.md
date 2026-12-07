I read `spec.md` and checked it against the repo. The gate passes today (three `ok` lines, exit 0), and `bin/notes search rope` does print the usage line and exit 2, as the spec says. I couldn't reach GitHub from the sandbox, so I haven't confirmed the `origin` remote is real.

## Questions to answer before planning, most important first

1. **Should item 1 say `passed test_search_finds` or `ok   test_search_finds`?** `tests/run.sh` only ever prints `ok   <name>` or `FAIL <name>`, so the literal `passed` line can't appear without changing the runner. If the answer is "change the runner," items 2–4, which expect `ok   `, break, so the plan changes. If it's a typo, the task is just adding four tests. A builder held to the literal text could also make the test print that line itself, and then it means nothing.

2. **Is `github.com/example/notes` the real remote?** The task ends in a pull request to it. `example` looks like a placeholder, and the commit author is `fixture@example.invalid`. If the remote isn't real or can't be pushed to, the task can't finish as written. The plan needs to know where the PR goes, or whether it stops at a local branch.

3. **What happens with more than one argument, like `notes search buy rope`?** The spec says `<word>`, singular. Searching for `buy rope` as one phrase, searching only `buy`, and printing the usage line with exit 2 are all reasonable readings, and each needs a different test. Usage-and-exit-2 matches how the spec treats a bad word, but the spec doesn't say.

I could settle everything else myself, for example how to handle a word that starts with `-` (pass `--` or use a fixed-string match).

## Done-list items that could pass on a wrong result

There's a problem under all four test items: the builder writes the tests that prove the work, and `tests/run.sh` runs without `set -e`. A test function's result is the exit status of its last command. If a test puts its assertions on separate lines, every one except the last can fail and the runner still prints `ok`. Items 2, 3 and 4 each check two or more things, so this applies to them directly.

- **Item 1 (`test_search_finds`):**
  - The literal `passed` line can only appear if something fakes it (see question 1).
  - A whole-word match (`grep -iwF`) passes this item, even though the spec says `rope` must find `ropes`. None of the four fixture notes contains `rope` inside a longer word, so substring matching is never tested. Adding a note like `Ropes course` would catch it.
  - "Prints `Buy rope` then `ROPE ladder`" can pass on extra output if the test only checks that those two lines appear in order, rather than comparing the whole output.

- **Item 2 (`test_search_plain_text`):**
  - The separate-line problem applies: the `a.c` check could fail, and the `.*` check alone would decide the result.
  - "Prints only `fix a.c`" passes with the wrong exit code, because no exit code is checked for that search.

- **Item 3 (`test_search_no_match`):**
  - The separate-line problem applies: wrong stdout passes if the exit-code check comes last.
  - The spec says a missing notes file counts as no match and exits 1, but nothing tests that case. A plain `grep` on a missing file exits 2, and with `set -e` in `bin/notes` that 2 passes straight through. The gate would stay green with missing-file behavior that's wrong.

- **Item 4 (`test_search_missing_word`):**
  - The separate-line problem applies: `search` with no word could fail while `search ''` passes, or the other way round.
  - Exit code and stderr are two separate checks and can mask each other the same way.

- **Item 5 (`grep -c "notes search" README.md` prints 1):**
  - It passes on any single line containing that text, even a wrong description or one that says search isn't supported.
  - It fails on a correct README that mentions the command on two lines.

- **Item 6 (`bash scripts/gate.sh` exits 0):**
  - A new test whose name is left out of the `for` list never runs, so the gate stays green. Items 1–4 cover this only if someone checks that the four lines actually appear.
  - It also passes with the untested behaviors wrong: substring matching, a missing notes file, and arguments that start with `-`.