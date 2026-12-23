## Questions to answer before planning

Ranked by importance.

1. **What should `search` do when the notes file doesn't exist?** `list` prints nothing and exits 0 in that case, and the spec doesn't say what `search` should do. If I build the obvious way (`grep -Fi` on `$file` under `set -e`), a missing file prints a grep error to stderr and exits 2. Exit 2 is the code the spec reserves for a missing word, so a script calling the tool couldn't tell "no notes yet" from "you called it wrong." There are three reasonable answers: exit 1 silently as a no-match, exit 0 like `list`, or exit with an error. The answer adds a branch to the implementation and a fifth test. No item on the done list covers this case, so a wrong guess would ship unnoticed.

2. **What happens with more than one argument, such as `notes search buy rope`?** `add` joins all its arguments into one note (`"$*"`). For `search`, the extra words could be joined into the phrase `buy rope`, rejected with exit 2, or dropped. The spec says `<word>`, but a user who knows how `add` works would expect phrase search. The answer changes how arguments are parsed, whether the usage line should read `<text>` instead of `<word>`, and which exit code is tested.

## Done-list items that could pass on a wrong result

Items 1 to 4 share one weakness. Each one passes when the test prints an `ok` line, and the builder writes the test. A test that asserts less than its description says still prints `ok`. Here is what each item lets through:

1. **`test_search_finds`**
   - **Whole-word matching passes.** The spec says `rope` must find `ropes`, but every match in the fixture (`Buy rope`, `ROPE ladder`) is a whole word. A build using `grep -Fiw`, which skips `ropes`, passes this item and every other item. Nothing on the list tests substring matching.
   - **Printing every note can pass.** If the test only checks that `Buy rope` comes before `ROPE ladder`, a `search` that prints all four notes passes. The item doesn't require stdout to be exactly those two lines.

2. **`test_search_plain_text`**
   - **Words that look like options aren't tested.** `a.c` and `.*` show that regex characters are treated literally. But `grep -Fi "$2" "$file"` passes both checks and still treats a word starting with `-` as a grep option. `search -v` then makes grep read the file path as the pattern and wait on stdin. The spec's "plain text, never a pattern" covers this case, but the test doesn't.
   - **"Only `fix a.c`" depends on an exact comparison.** If the test checks that the output contains `fix a.c` instead of equalling it, the old regex bug that also prints `fix abc` gets through.

3. **`test_search_no_match`**
   - **stderr isn't checked.** The spec says "prints nothing," but the test only looks at stdout. A build that writes a grep error or other noise to stderr passes.
   - **The missing-file case isn't covered** (see question 1).

4. **`test_search_missing_word`**
   - **The usage check may be too loose.** If the test copies `test_usage`'s check that stderr starts with `usage:`, the old usage line passes. Only an exact comparison, or a check for `notes search`, proves the new line is printed.
   - **The shared usage line isn't tested.** Suppose the builder gives `search` its own echo with the new text and leaves `bin/notes:7` unchanged. This item passes, but `notes bogus` and bare `notes` still print the old line. The spec requires the change everywhere, and no item checks the shared path.

5. **README (`grep -c "notes search"` prints 1)**
   - **Any mention passes, even a wrong one.** A README line that describes `search` incorrectly passes, for example one that says it takes a regex, is case-sensitive, or omits the exit codes. Nothing checks what the README says about the command.
   - **The count can also fail correct work.** A README that mentions `notes search` on two lines prints 2 and fails, even though it is fine.

6. **`bash scripts/gate.sh` exits 0**
   - **Dropped tests are invisible.** The gate's exit code only counts failures among tests in the `for` list. If the builder removes `test_add_then_list`, `test_list_empty`, or `test_usage` from that list, the gate still exits 0, and items 1 to 4 still pass. "Nothing about `add` or `list` changes" is then never actually checked. Requiring all seven `ok` lines would close this.
   - **A test can end the run early.** The test functions run in the main shell, not a subshell. A new test that calls `exit` or changes directory can cut the run short or break the tests after it, and the gate can still exit 0.