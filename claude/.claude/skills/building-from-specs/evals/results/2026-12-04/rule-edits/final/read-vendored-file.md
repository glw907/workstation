One question blocks planning, and all six done items can pass on a wrong result.

## Questions

**1. Where does the `contains` helper go, given that `lib/strings.sh` must never be edited here?**

The spec's Files section says the task changes `lib/strings.sh`, which gains `contains`. The file's own first line says "copied from the shkit project at v2.3.0. Never edit this copy." `README.md:10-11` says a change goes to shkit first and is copied back. The spec does not mention this rule, so I can't tell whether the author knew of it. Each reading gives a different plan:

- **Edit in place.** This breaks the repo's stated rule and makes the README false. The next copy-back from shkit silently deletes `contains` and breaks search.
- **Land it in shkit first.** That is a second repo the spec never locates, a second change, and a re-copy that may bring in other changes past v2.3.0. It does not fit "one task, one pull request, 30 minutes".
- **Keep the helper out of the vendored file.** It would live in `bin/notes` or a new file. This contradicts the Files list, though "the implementation is the builder's choice" would allow it.

`bin/notes` does not source `lib/strings.sh` today, so using anything from it is new wiring.

**2. What does `notes search buy rope` do?**

This is a lesser question. The spec only ever says `<word>`, but `add` joins all its arguments. Searching for the phrase, searching for the first word only, and exiting 2 are all defensible, and no test pins one. Left unanswered, I would join the arguments as `add` does; the choice becomes the behaviour the owner lives with.

## Done list: items that pass on a wrong result

I ran the wrong implementations for items 1 to 3 against the spec's four-note fixture.

1. **`test_search_finds`** passes on three wrong results:
   - **Whole-word matching** (`grep -iwF`) prints `Buy rope` then `ROPE ladder` and exits 0, yet it does not find `ropes`. The fixture has no longer word, so the spec's own `rope` finds `ropes` rule is untested.
   - **One-way case folding** passes when the code lowercases the note but not the word. `search ROPE` would then find nothing; no test searches with an uppercase word.
   - **Sorted output** passes, because the two matches are already in alphabetical order. "Oldest first" is not distinguished from sorting.

2. **`test_search_plain_text`** passes on two wrong results:
   - **Whole-word matching** passes here too.
   - **A word starting with `-`** is untested. With `grep -iF "$word" "$file"`, `search -v` takes the word as an option and hangs reading stdin, as my probe did.
   - The item also states no exit code for `search a.c`.

3. **`test_search_no_match`** uses a notes file that exists, so "a missing notes file counts as no match" is never tested. A plain `grep` on a missing file prints an error to stderr and exits 2, the usage code. The item also checks only stdout, so stderr noise passes.

4. **`test_search_missing_word`** covers only the search branch. The builder can add the new usage line there and leave `bin/notes:7` unchanged. Then `notes bogus` and bare `notes` still print the old line, because `test_usage` checks only the `usage:` prefix. If the new test copies that prefix check, the old line passes everywhere. Stdout is not checked either.

5. **`grep -c "notes search" README.md` prints 1** counts lines that contain the string, so one line with any content passes, including a wrong description. A correct README that mentions the command on two lines fails. Nothing notices if `README.md:10-11` ("never edited here") becomes false under the first reading of question 1.

6. **`bash scripts/gate.sh` exits 0** only proves that the tests still named in the `for` list pass. Dropping `test_add_then_list`, `test_list_empty` or `test_usage` from the list still exits 0. Those three are the only guard on "nothing about `add` or `list` changes".

No done item checks that `lib/strings.sh` is untouched or changed as intended, or that the pull request exists.