I read `spec.md`, `bin/notes`, `tests/run.sh`, `scripts/gate.sh` and `README.md`, and checked the spec's claims about today's state. They hold: the gate prints `ok` for all three tests and exits 0, `search rope` prints the old usage line and exits 2, the README grep prints 0, and `git grep` finds 4 usage hits.

## Questions, most important first

1. **Should a search with no match exit 1 or exit 0?** The spec says "No match prints nothing and exits 1", and done item 2 agrees (`search '.*'` exits 1). Done item 3 says `search zzz` exits 0. One test can't pass both ways, so the builder has to pick one and break the other. This is the only question that blocks the plan. If 1 is right, item 3 needs fixing. If 0 is right, the spec text and item 2 do. I'd guess 1, since that's how `grep` behaves and the spec says it twice, but the owner has to confirm.

2. **What happens when the search gets more than one word, as in `notes search buy rope`?** Smaller than question 1. The spec only covers one word, a missing word, and an empty word. The choices are: search for the phrase `buy rope` (the way `add` joins its words with `$*`), use the first word and ignore the rest, or treat it as a usage error and exit 2. The owner wants to "find a note", which makes typing a phrase likely. Each choice gives a different exit code and output, so a guess changes how the command behaves for the owner.

## Done items that could pass on a wrong result

1. **`test_search_finds`.** Nothing in the fixture tests the "a word inside a longer word counts" rule. `Buy rope` and `ROPE ladder` both contain `rope` as a whole word. An implementation that matches whole words only (`grep -w`) passes, and `rope` then fails to find `ropes`. The item also says "prints `Buy rope` then `ROPE ladder`" without saying "and nothing else". A test that only checks both lines appear in order passes an implementation that prints extra lines.

2. **`test_search_plain_text`.** `a.c` and `.*` catch regex matching, but not a word that starts with a dash. An implementation like `grep -iF "$word" "$file"` without `--` passes this item. It then fails on `notes search -v` or `notes search -e`, where grep reads the word as an option, even though the spec says the word is plain text.

3. **`test_search_no_match`.** As written, it accepts exit 0, which is the wrong result under the spec's own rule, and a correct implementation that exits 1 fails it. It also never tests the rule that a missing notes file counts as no match, and no other item does either. An implementation that runs `grep` on a missing file (exit 2, "No such file" on stderr) passes every item.

4. **`test_search_missing_word`.** It checks the new usage line only on the `search` paths. An implementation can add a second usage string for `search` and leave line 7 printing the old one. `notes bogus` then still shows the stale usage line, and `test_usage` passes because it only checks that the message starts with `usage:`. Nothing checks that stdout is empty in this case either.

5. **README `grep -c "notes search"` prints 1.** Any line containing that phrase passes. That includes a wrong description ("searches by regex", "exact match") or a mention that never says what the command does. The check proves the phrase is there, not that the description is right.

6. **`bash scripts/gate.sh` exits 0.** The gate only runs `tests/run.sh`, so it passes whenever the tests pass. It lets through everything listed under items 1 to 5. With item 3 as written, a passing gate actually requires exit 0 on no match, which goes against the spec. It also confirms that "nothing about `add` or `list` changes" only as far as the two existing tests reach: one add-then-list round trip and an empty list.