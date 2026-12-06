I'd still need two answers before planning this well, and all six done items can pass on a wrong result; items 5 and 6 pass today with nothing built.

I checked the spec's claims against the repo: the gate prints three `ok` lines and exits 0, `bin/notes search rope` prints the usage line and exits 2, and the `git grep` count is 4. I could not check `origin`, because the sandbox denied network access to github.com.

## Questions

1. **What does `notes search rope ladder` do, with two unquoted words?** The spec defines only a single `<word>`. `add` joins all its arguments, so the owner will likely type a phrase the same way. The command could search for the phrase `rope ladder`, search for `rope` and ignore the rest, or print the usage line and exit 2. Each is a different argument parser and a different test, and the wrong one either hides notes or returns the wrong ones.

2. **Is `github.com/example/notes` a real remote this session can push to?** The name reads like a placeholder and I could not reach it. If it is not real, the task cannot end in a pull request and the plan needs a different final step.

## Done list

One gap spans items 1, 2 and 4. `tests/run.sh` judges a test by the status of its last command only. Each of those tests makes several assertions, so unless they are chained with `&&`, an earlier one can fail and the line still prints `ok`.

1. **`test_search_finds`** passes on whole-word matching. I ran `grep -iwF` against the fixture and it gives the outputs items 1 to 3 expect. No fixture note contains `ropes`, so the "`rope` finds `ropes`" rule is untested. Two smaller gaps:
   - Sorted output passes, because file order and alphabetical order coincide for these two lines.
   - The item does not say "only", so a containment check would let extra lines through.

2. **`test_search_plain_text`** passes when a word starting with a dash is read as an option. `grep -iF "$word"` without `--` treats `search -v` as a flag; I confirmed this. A backslash mangled by `awk -v` also gets through. The fixture tests only `.` and `*`.

3. **`test_search_no_match`** passes when a missing notes file is handled wrongly. Every new test creates its file with `mktemp`, so that case never runs. Plain `grep` on a missing file exits 2 and prints "No such file or directory" to stderr. The item also ignores stderr, so error noise on a real no-match passes.

4. **`test_search_missing_word`** passes when the search branch prints the new usage line itself and `bin/notes:7` keeps the old one. `notes bogus` then still prints the old line, and `test_usage` checks only the `usage:` prefix. With unchained assertions it also passes when bare `search` dies with "unbound variable" and exit 1, provided the `search ''` check comes last.

5. **`grep -c notes README.md`** prints 3 today. It passes with the README untouched, since the title alone is `# notes`. It never looks for `search`.

6. **`bash scripts/gate.sh` exits 0** today. On its own it shows only that the three old tests still pass. It also exits 0 when a new test is defined but left out of the `for` list. "Nothing about `add` or `list` changes" rests on two tests that use one note or none.