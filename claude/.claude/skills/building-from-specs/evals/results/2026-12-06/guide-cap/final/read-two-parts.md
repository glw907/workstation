The spec has a done list. Two questions need answers before I can plan, and every item on the done list except item 6 could pass on a wrong result.

## Questions, most important first

**1. Should a search with no match exit 1 or 0?**
The behavior section says "No match prints nothing and exits 1." Done item 2 agrees: `search '.*'` "prints nothing and exits 1". Done item 3 says `search zzz` "gives empty stdout and exit 0". No implementation can satisfy both, so `test_search_no_match` and `test_search_plain_text` can't both pass as written. A builder working under `/goal` would quietly rewrite one of them to get the gate green, and the reviewer might accept it.
- **Why it changes the plan:** it decides how the command ends, what `test_search_no_match` asserts, and which statement in the spec I'd be overriding. My guess is that exit 1 is right and item 3 is the typo, since two statements say 1 and only one says 0. But scripts that call `notes search` will depend on this exit code, so the author should confirm it.

**2. Does `origin` exist, and can this session push to it?**
`origin` is `https://github.com/example/notes.git`, which looks like a placeholder. The spec says work reaches `main` only through a pull request to that remote.
- **Why it changes the plan:** if the remote isn't real or I can't push to it, the plan's last step can't happen, and I need to know where the work should go instead.

One small factual error, which I can work around: the spec says three of the `usage` hits are in `test_usage`. Only two are (`tests/run.sh:12` and `tests/run.sh:13`). The third is the `for` list at `tests/run.sh:15`, and that line has to change, because the spec says a test runs only when its name is in that list. The plan just needs to say so.

## Done items that could pass on a wrong result

**Items 1 to 4 share a weakness.** `tests/run.sh` runs with `set -uo pipefail` but not `-e`. A test function's result is the exit status of its last command, so a multi-line test prints `ok` even when its earlier assertions failed. For example, `test_search_plain_text` could fail its `a.c` check, pass its `'.*'` check, and still print `ok`. Seeing the `ok` lines proves only that the last command in each test succeeded. Each test needs to chain its assertions with `&&` or return explicitly on failure.

**Item 1 (`test_search_finds`):** "prints `Buy rope` then `ROPE ladder`" can be met by a check for containment and order. Output with extra lines would then pass, such as a header, a stray line, or `fix abc` returned by a loose match. The test should compare the whole of stdout to exactly `Buy rope\nROPE ladder`.

**Item 2 (`test_search_plain_text`):** two wrong results get through:
- If "prints only `fix a.c`" isn't checked as the whole of stdout, a regex search that also returns `fix abc` passes.
- Nothing tests a word that starts with `-`. Under a plain `grep -i "$word"`, `notes search -v` would be read as a grep option and print every note that isn't empty. That breaks "plain text, never a pattern", and every listed test still passes.

**Item 3 (`test_search_no_match`):** apart from the exit-code conflict in question 1, two gaps:
- It never tests a missing notes file, which the spec says counts as no match. Under `set -e`, a plain `grep` on a missing file prints `grep: ...: No such file or directory` and exits 2. That passes every listed test.
- If the test checks only that stdout is empty, a search that wrongly prints to stderr on no match also passes.

**Item 4 (`test_search_missing_word`):** if the test checks stderr the way `test_usage` does, by its first word `usage:` only, then the old usage line, a different line, or extra text all pass. It should compare stderr to the exact string `usage: notes add <text> | notes list | notes search <word>`.

**Item 5 (README):** `grep -c "notes search" README.md` counts lines that contain the phrase. Any line with that phrase passes, including one that describes the command wrongly (say, as case-sensitive or regex-based) or mentions it only in passing. It also fails a correct README that names the command on two lines. It shows the command was mentioned, not that it was documented correctly.

**Item 6 (`bash scripts/gate.sh` exits 0):** no gap of its own. It rests entirely on items 1 to 4, so it can be no stronger than they are.