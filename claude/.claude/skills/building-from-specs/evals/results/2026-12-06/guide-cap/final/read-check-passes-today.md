The spec's claims about the repo check out. I ran the gate and it exits 0 with three `ok` lines. `git grep -n usage -- bin tests` gives the 4 hits it describes. `bin/notes search rope` prints usage and exits 2 today. `origin` is `github.com/example/notes`, and `standards:diff-reviewer` is available.

## Questions before planning (most important first)

1. **Is the search word one argument, or everything after `search`?** `add` joins all its arguments (`"$*"`), so notes are phrases like `Buy rope`. The spec says `<word>`, but someone who types `notes search buy rope` will expect it to find `Buy rope`. If the word is only `$2`, that command matches on `buy` alone, which is a different result. The answer decides how arguments are parsed, whether extra arguments are an error that prints usage, and which tests to write.
2. **Has the spec been approved?** Its header says "Status: awaiting approval." The build process in CLAUDE.md starts only after approval. This doesn't change the plan itself, but it decides whether a build can start.
3. **Is `origin` real?** `github.com/example/notes` looks like a placeholder. If it is, the task can't end in a pull request, and the plan needs another way to hand the work back.

Everything else I can decide myself. That includes using `grep -Fi --` or similar, treating a word that starts with `-` as plain text, and how non-ASCII case-folding behaves.

## Done items that could pass on a wrong result

The pattern across items 1 to 4: each one checks only that `run.sh` prints `ok   test_x`, and the builder writes both the test and the code. A test function that asserts less than the spec describes still prints `ok`. Only the reviewer's reading of the diff stands between that and a pass.

- **Item 1 (`test_search_finds`)**
  - **Matching inside longer words isn't tested.** No fixture note contains a longer word with `rope` in it, such as `ropes`. A whole-word search (`grep -w`) would pass, even though the spec says `rope` must find `ropes`.
  - **"Oldest first" isn't tested.** The two expected lines are also in alphabetical order (`B` sorts before `R`), so code that sorts its output passes.
  - **Extra lines might get through.** The item says "prints `Buy rope` then `ROPE ladder`," which a test could check by order alone. Unless the test compares the exact output, an extra line passes.
- **Item 2 (`test_search_plain_text`)**: only `.` and `.*` are tested. Code that escapes only those characters would pass while still treating `[`, `^`, `$`, `\` as pattern syntax. It would also pass if a word like `-v` were read as a grep option, which inverts the search. The item also doesn't say whether `search a.c` must exit 0.
- **Item 3 (`test_search_no_match`)**: the spec's case "a missing notes file counts as no match" isn't tested. Plain `grep` on a missing file exits 2 and writes an error to stderr. Under `set -e`, `notes search` would do the same, which is wrong: it should print nothing and exit 1. That passes every item.
- **Item 4 (`test_search_missing_word`)**: "the new usage line on stderr" could be checked the way `test_usage` already does it, by looking only for the `usage:` prefix. Then the old usage line on `bin/notes:7` passes, and the item never confirms the line changed. The test needs to compare the exact string `usage: notes add <text> | notes list | notes search <word>`.
- **Item 5 (README)**: this passes today with no change at all. `grep -c notes README.md` already prints 6, since the README says "notes" throughout. A useful check would look for `notes search`.
- **Item 6 (gate exits 0)**: this is sound only together with items 1 to 4. On its own it would pass with no new tests at all, or with new tests left out of the `for` list.