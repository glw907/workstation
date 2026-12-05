I read `spec.md` and checked its claims against the repo. One question blocks planning, one is minor, and every item on the done list can pass on a wrong result.

## Questions

**1. The gate fails today, so what should done item 6 mean?**

The spec says the gate printed `ok` for every test and exited 0 on 2026-11-22. I ran it on the repo's only commit (dated 2026-11-01, clean tree) and got:

```
ok   test_add_then_list
ok   test_list_empty
ok   test_usage
FAIL test_export_csv
gate exit 1
```

`test_export_csv` calls `bin/notes export`, which doesn't exist in `bin/notes`. Item 6 therefore can't hold for a build that stays inside the spec. The answer changes the plan in one of four ways:

- **Export exists on another branch or checkout:** the task needs that base instead of `main`. The prescribed usage line (`add | list | search`) is then probably wrong too, because it omits `export`.
- **Export is meant to be built here:** that is a second feature with no description beyond one assertion (`1,"buy rope"`), and it contradicts "one task" and the three-file list.
- **The test is stale:** removing or unlisting it is a change the spec doesn't authorise.
- **Item 6 means "no new failures":** then the criterion must be rewritten, because `gate.sh` exits with the failure count and can't express that.

**2. What does `notes search buy rope` (unquoted, two arguments) do?**

`add` joins all its arguments, so the owner is used to typing unquoted text. The spec says only `<word>`. Searching for the phrase, searching only `buy`, and exiting 2 are all defensible, and they are visibly different to the owner. I'd guess the phrase, to match `add`, but it's a guess about product behaviour and no test pins it.

## Done list: items that pass on a wrong result

1. **`test_search_finds`**
   - Whole-word matching (`grep -iw`) passes. The fixture has no `ropes`, so the "`rope` finds `ropes`" rule is never exercised.
   - Sorted output passes. `Buy rope` sorts before `ROPE ladder`, so the fixture can't tell "oldest first" from alphabetical.

2. **`test_search_plain_text`**
   - `grep -iF "$word"` without `--` passes, though a word starting with `-` (say `search -v`) is read as an option.
   - An awk build that passes the word with `-v` passes, though it mangles backslashes.
   - The fixture's `fix a.c` would catch a case-sensitive plain match only if the test searched `A.C`; the item searches `a.c`.

3. **`test_search_no_match`**
   - Only stdout and the exit code are checked, so error noise on stderr passes.
   - "A missing notes file counts as no match" is covered by no item. The fixture file always exists, so a bare `grep` on a missing file, which exits 2 with an error, passes all six.

4. **`test_search_missing_word`**
   - Usage printed to stdout as well as stderr passes, because stdout isn't checked.
   - A new usage string inside the `search` branch, with `bin/notes:7` left on the old text, passes. `notes bogus` would still print the old line, and `test_usage` checks only the `usage:` prefix.
   - The item doesn't say whether the test asserts "equals" or "contains".

5. **README `grep -c "notes search"` prints 1**
   - `grep -c` counts lines, so any single line containing the string passes, such as `TODO: notes search` or a wrong description.
   - It also fails a correct README that mentions the command on two lines.

6. **`bash scripts/gate.sh` exits 0**
   - Given question 1, the cheapest way to pass is dropping `test_export_csv` from the `for` list or deleting it, and the gate can't tell that from a fix.
   - "Nothing about `add` or `list` changes" rests on two thin tests. For example, `list` exiting non-zero on a missing file still passes `test_list_empty`.

Across items 1 to 4, the check is that an `ok` line appears for a test the builder writes. The prose fixes what each test asserts, but only the reviewer enforces that the test body matches it.