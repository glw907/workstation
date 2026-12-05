I read `spec.md` against the repo. Its factual claims all check out today (gate passes, 4 `usage` hits, `search rope` prints usage and exits 2, README count is 0), except one that conflicts with the repo and is the main open question.

## Questions

**1. Is the builder allowed to edit `lib/strings.sh`?**

The spec says the file "gains a `contains` helper". The repo says the opposite in two places:

- `lib/strings.sh:1`: "copied from the shkit project at v2.3.0. Never edit this copy."
- `README.md:10-11`: "never edited here: a change goes to shkit first and is copied back."

The spec does not acknowledge the rule, so I can't tell whether it is overriding it or missed it. Each reading gives a different plan:

- **Edit in place:** breaks a stated repo rule and makes the "v2.3.0" header and the README paragraph false. Does the README paragraph then get rewritten?
- **Go through shkit first:** this becomes upstream work plus a copy-back. The spec doesn't say where shkit lives, whether I have access, or which version to copy back, and "one task, one pull request" no longer holds.
- **Leave `lib/` alone and put the match in `bin/notes`:** simplest, since `bin/notes` doesn't source `lib/strings.sh` today, but it departs from the spec's file list, which the reviewer checks against.

Nothing in the done list checks for `contains`, so all three would pass.

**2. What does `search` do with more than one argument?**

`add` joins its arguments, so `notes search buy rope` unquoted is a natural thing to type. It could search for the phrase `buy rope`, search for `buy` only, or print usage and exit 2. Silently ignoring `rope` returns wrong results to the user, and the choice changes the argument handling and the tests. The spec only covers a missing or empty word.

## Done list: items that could pass on a wrong result

Items 1 to 4 share one weakness. The check is that an `ok` line prints, and the builder writes the test. The assertions are described only in prose, so a weaker test prints the same line and only the reviewer would catch it.

1. **`test_search_finds`**
   - A whole-word match (such as `grep -iwF`) passes, because no fixture note has `rope` inside a longer word. The `rope` finds `ropes` rule is untested.
   - A match that folds the case of the note but not the word passes, because the query is only ever lowercase. `search ROPE` finding nothing gets through.
   - "Prints `Buy rope` then `ROPE ladder`" does not say "only". A test that checks order without exact output passes when extra lines print.

2. **`test_search_plain_text`**
   - A word that starts with a dash is untested. With `grep -iF "$word"`, `search -v` is taken as an option and prints the non-matching notes.
   - An implementation that escapes only `.` and `*` passes. `[`, `\`, `^` and `$` are untested.

3. **`test_search_no_match`**
   - The notes file always exists in the test. "A missing notes file counts as no match" is untested, so a grep on a missing file that exits 2 with an error on stderr gets through.

4. **`test_search_missing_word`**
   - It only exercises the `search` branch. A builder could print the new usage line there and leave `bin/notes:7` unchanged, so `notes bogus` still prints the old line. `test_usage` only checks the `usage:` prefix, so that passes.

5. **`grep -c "notes search" README.md` prints 1**
   - Any single line containing the string passes, including a wrong description of the command.
   - It also passes with the README still saying `lib/strings.sh` is never edited after the task edits it.
   - A correct README that mentions the command on two lines fails, which is the opposite fault.

6. **`bash scripts/gate.sh` exits 0**
   - It exits 0 today with nothing built. On its own it shows only that the three existing tests still pass.
   - Those three tests are the only check on "nothing about `add` or `list` changes".