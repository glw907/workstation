I read `spec.md` and checked it against the repo. One thing blocks planning: the spec defines the output format by a command that does not exist here.

The spec's "What it rests on" claims that I could check hold: the gate prints three `ok` lines and exits 0, `git grep` finds the four hits named, `search rope` exits 2 today, and the README count is 0. I could not check anything on `origin`, because the sandbox denies github.com.

## Questions, ranked

1. **What format does `notes export` use, and where is `export`?**
   - The spec says each match prints "in the format `notes export` uses", and items 1 and 2 assert "that format".
   - `bin/notes` has only `add` and `list`. The repo has one commit, one branch, no stash, and no unreachable objects, so `export` is not in this checkout in any form.
   - If I guess raw lines, as `list` prints, and `export` actually numbers, timestamps, or quotes notes, both the code and the tests encode the wrong output and still pass.

2. **Does this task build on `main` as it stands, or on top of the unlanded `export` work?**
   - The required usage line, `usage: notes add <text> | notes list | notes search <word>`, has no `export` in it, and item 4 asserts it exactly.
   - If `export` lands first, that line is wrong on arrival. If `search` lands first, the `export` branch conflicts on `bin/notes:7` and on the `for` list in `tests/run.sh`.
   - The answer sets the base branch, the exact usage string, and whether `search` should call a shared formatter or copy one.

## Done list: items that could pass on a wrong result

The spec has a done list of six items. Every one can pass on a wrong result.

1. **`test_search_finds`**
   - "That format" is undefined (question 1), so the test asserts whatever the builder guessed.
   - Whole-word matching passes: no fixture note has `rope` inside a longer word, so `rope` finding `ropes` is never checked.
   - One-way case folding passes: an implementation that lowercases the notes but not the word finds `rope` and would miss `search ROPE`.
   - Extra output passes if the test is written loosely: the item says "prints `Buy rope` then `ROPE ladder`", not "only" those.

2. **`test_search_plain_text`**
   - Only `.` and `*` are exercised. An implementation that escapes just those two, or that passes the word through `awk -v` (which interprets backslashes), passes while mishandling `[`, `\`, `^`, or `$`.
   - A word starting with `-`, such as `search -v`, is untested. An unguarded `grep -iF "$word"` passes and treats it as an option.

3. **`test_search_no_match`**
   - The test always creates its notes file, so "a missing notes file counts as no match" is never checked.
   - A plain `grep` on a missing file exits 2 with an error on stderr, which is the usage exit code, and this item still passes.
   - Only stdout is checked, so a "no match" message on stderr passes although the spec says it prints nothing.

4. **`test_search_missing_word`**
   - It checks the usage line only on the `search` path. A builder can add the new string there and leave `bin/notes:7` unchanged.
   - `notes bogus` and bare `notes` then still print the old usage line, and `test_usage` passes because it checks only the `usage:` prefix.

5. **README `grep -c "notes search"` prints 1**
   - Any single line containing those two words passes, including one that describes the command wrongly (case-sensitive, a pattern, newest first) or a bare TODO.
   - It also fails a correct README that mentions the command on two lines.

6. **`bash scripts/gate.sh` exits 0**
   - The gate runs only the names in the `for` list. Dropping `test_add_then_list` or `test_list_empty` from it, or weakening them, still exits 0.
   - "Nothing about `add` or `list` changes" is therefore unguarded.
   - The gate also exits 0 with every gap above present.