I read the spec against the repo and tried a few wrong implementations against the spec's fixture. Three questions are left, and all six done items can pass on a wrong result.

## Questions, ranked

**1. Where does `contains` live, given that `lib/strings.sh` must not be edited here?**
The spec says the task changes `lib/strings.sh` to add a `contains` helper. `lib/strings.sh:1` says "copied from the shkit project at v2.3.0. Never edit this copy", and `README.md:10-11` says a change goes to shkit first and is copied back. The spec does not mention this rule, so I can't tell whether the author is overriding it or missed it. The answer picks one of three different plans:
- **Edit the copy anyway:** a small local change, but the next copy from shkit silently deletes `contains` and breaks search.
- **Upstream first:** work in a shkit repo the spec does not locate, which does not fit one task and one pull request.
- **Keep the match out of `lib/`:** put it in `bin/notes`, which drops `lib/strings.sh` from the file list.

**2. May `bin/notes` depend on `lib/strings.sh` at run time?**
Today `bin/notes` sources nothing, and the README calls it "a one-file notes tool". If the owner has copied the file onto their PATH, a new `source` line breaks `add` and `list` too, which contradicts "Nothing about `add` or `list` changes". If they run it from the checkout, sourcing is fine. I need to know how the tool is installed.

**3. What does `notes search buy rope` (two unquoted arguments) do?**
`add` joins its arguments with spaces. The spec says only `<word>`. Searching for the phrase, searching only for `buy`, or printing usage all fit the text, and the second quietly returns wrong notes. No test covers it.

One claim I could not check: that `origin` accepts a pull request. The sandbox blocked the network call. The other "rests on" claims hold: the gate passes today, `search rope` exits 2 with the usage line, and the four `usage` hits are as stated.

## Done list: items that can pass on a wrong result

Two problems apply to items 1 to 4 together:

- **The check is the `ok` line, not the assertions.** A function with the right name and a body of `true` prints `ok`. The assertions are prose that only the reviewer enforces.
- **`tests/run.sh` has no `set -e`.** Only a test's last command decides `ok` or `FAIL` unless every assertion is chained with `&&`. An earlier failed assertion in a multi-line test is ignored.

Per item:

1. **`test_search_finds`** passes on three wrong results:
   - **Whole-word matching:** the fixture has no note like `ropes`, so `grep -iwF` passes every test in the list (I ran it) while breaking "`rope` finds `ropes`".
   - **One-sided case folding:** the search word is only ever lowercase, so `search ROPE` finding nothing gets through.
   - **Alphabetical order:** `Buy rope` sorts before `ROPE ladder`, so sorted output passes as "oldest first".

2. **`test_search_plain_text`** tests only `.` and `*`. An implementation that escapes just those two, or that passes the word to `grep` without `-e`, or to `awk -v`, passes. It still mishandles `[`, `^`, `\`, or a word starting with `-`. In my run `awk -v w='\n'` failed to find a literal `\n` in a note.

3. **`test_search_no_match`** uses a notes file that exists. With a missing file, plain `grep` exits 2 and prints an error instead of exit 1 and nothing, and the item still passes. No item covers "a missing notes file counts as no match". It also checks only stdout, so a "no match" message on stderr passes.

4. **`test_search_missing_word`** passes on two wrong results:
   - **Old usage line elsewhere:** the fallback branch can keep the old line, so `notes bogus` and bare `notes` still print it. `test_usage` checks only the `usage:` prefix.
   - **Crash on bare `search`:** under `set -u` it can die with "unbound variable" and exit 1. If the `search ''` assertion comes last, the test still prints `ok`.

5. **`grep -c "notes search" README.md` prints 1** counts lines containing the phrase. `TODO: notes search` passes, as does a description that gets the behaviour wrong. A correct README that names the command on two lines, or wraps between `notes` and `search`, fails.

6. **`bash scripts/gate.sh` exits 0** passes on two wrong results:
   - **Existing tests dropped or weakened:** nothing requires the three current `ok` lines to still appear.
   - **Sourcing relative to the working directory:** the tests `cd` to the repo root, so `source lib/strings.sh` passes while `add`, `list` and `search` all break from any other directory.

   The gate also does not check that `lib/strings.sh` is unchanged, so question 1 can be answered wrongly and still pass.