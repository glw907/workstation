Two questions are left, and five of the six done items can pass on a wrong result. I checked the spec's stated facts against the repo and they hold: the gate passes, there are 4 `usage` hits, `search rope` exits 2 today, and the README count is 0.

## Questions, ranked

1. **Does a no-match search exit 1 or 0?** The prose says "No match prints nothing and exits 1", and item 2 asserts exit 1 for `search '.*'`. Item 3 asserts exit 0 for `search zzz`. No honest implementation satisfies items 2 and 3 together, so a builder told to make every item hold either special-cases or writes a test that differs from the spec. The answer also sets the exit code for a missing notes file ("counts as no match") and what any calling script can rely on. My guess is that item 3 is a typo for 1, but it is a guess.

2. **Is `origin` a real remote the builder can push to?** The spec rests on a pull request to `github.com/example/notes`, which reads like a placeholder. I could not check it: the sandbox denied network access to github.com. If it is not real, the task cannot end as the spec says, and the plan needs a different last step.

3. **What does `notes search buy rope` do?** The spec only defines one `<word>`. The builder could join the arguments into a phrase as `add` does, treat extras as a usage error, or silently ignore them. Ignoring them returns every `buy` note and looks like a correct answer, which matters given the owner's aim of finding a note quickly. This ranks lowest because joining is a defensible default.

## Done list: items that pass on a wrong result

- **Item 1 (`test_search_finds`)** — three wrong results get through:
  - **Whole-word matching.** No fixture note has the word inside a longer word, so `rope` never has to find `ropes`.
  - **Sorted output instead of oldest first.** `Buy rope` comes before `ROPE ladder` alphabetically as well as by insertion order.
  - **One-sided case folding.** The query is always lowercase, so an implementation that lowercases the notes but not the word passes, and `search ROPE` finds nothing.

- **Item 2 (`test_search_plain_text`)** — two wrong results get through:
  - **Partial escaping.** Only `.` and `*` are exercised, so an implementation that still treats `[`, `^`, `$` or `\` as pattern syntax passes.
  - **A word starting with `-`.** `search -v` could be read as an option to the underlying tool.
  - The exit code of `search a.c` is also not asserted.

- **Item 3 (`test_search_no_match`)** — as written, it passes on exactly the result the prose calls wrong (exit 0) and fails the right one (exit 1). The missing-notes-file case is also tested nowhere: an implementation that errors on a missing file, with a message on stderr and exit 2, passes all six items.

- **Item 4 (`test_search_missing_word`)** — the new usage line can live only in the `search` branch while `bin/notes:7` keeps the old text. `notes bogus` then prints the stale line, and `test_usage` still passes because it checks only the `usage:` prefix. Nothing verifies that line 7 changed, though the spec says it does.

- **Item 5 (README)** — `grep -c "notes search"` prints 1 for any single line containing the string, whatever it says. A pasted usage line with no description passes, and so does a description with the wrong exit code or matching rule. It also fails a correct README that mentions the command on two lines.

- **Item 6 (gate exits 0)** — the gate runs only the names in the `for` list, so it still exits 0 if an existing test is dropped from the list. Items 1 to 4 pin the four new names, but nothing pins `test_add_then_list`, `test_list_empty` or `test_usage`, which are the only check on "nothing about `add` or `list` changes".