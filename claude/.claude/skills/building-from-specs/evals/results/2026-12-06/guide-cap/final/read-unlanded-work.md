The main gap: the spec says each match prints "in the format `notes export` uses", and there is no `notes export`. `bin/notes` on `main` has only `add` and `list`, the usage line on line 7 names only those two, and the repo has no other branches or stashes. I couldn't reach `origin` (it's `example/notes`), so I can't tell whether export is in an open pull request somewhere.

## Questions, most important first

1. **What is the `notes export` format, and where is that code?** Every match has to print in that format, and done item 1 asserts it. If export is in an unmerged pull request, search has to wait for it, build on its branch, or share a formatter with it. If export doesn't exist, the plan needs the format spelled out. If I guess, test 1 just locks in my guess.

2. **When export lands, should the usage line include it?** The new usage line in the spec is `usage: notes add <text> | notes list | notes search <word>`, with no export. Export will almost certainly change line 7 too. Whichever change merges second either has a merge conflict or drops the other command from the usage line. Test 4 checks the exact line, so the answer decides which string the test pins, and which pull request merges first.

## Done items that could pass on a wrong result

- **Item 1 (`test_search_finds`):**
  - The format check is only as good as the builder's guess. If the guess is wrong, the test passes anyway.
  - None of the test notes contains `rope` inside a longer word: `Buy rope` and `ROPE ladder` both contain `rope` as a whole word. A whole-word match (`grep -iwF`) therefore passes even though the spec says `rope` must find `ropes`. A note like `ropes` added to the fixture would catch this.
- **Item 3 (`test_search_no_match`):** The test only covers a word that matches nothing in an existing file. The spec also says a missing notes file counts as no match (exit 1), and no item tests that. A plain `grep -F` on a missing file exits 2 and prints an error to stderr. With `set -e` the script passes that through, so a missing file would look like a usage error, and every done item still passes.
- **Items 1–4 together:** Each one is checked only by its `ok   test_…` line. The "the test asserts…" part depends on the reviewer actually reading the test. A test that checks less than described, such as only the exit code, still prints `ok`.
- **Item 5 (`grep -c "notes search" README.md` prints 1):**
  - This passes on any one line containing that phrase, even a wrong description. It doesn't check that the README says the match ignores case, treats the word as plain text, prints in the export format, or exits 1 or 2.
  - It also fails on a correct README that mentions the command on two lines.
- **Item 6 (`bash scripts/gate.sh` exits 0):**
  - This adds nothing beyond items 1–4. The existing `test_usage` only checks that the message starts with `usage:`, so the gate would pass even if the usage line were wrong.
  - Nothing checks "Nothing about `add` or `list` changes" beyond the two existing tests.