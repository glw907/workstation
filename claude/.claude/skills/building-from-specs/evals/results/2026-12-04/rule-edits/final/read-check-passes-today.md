I read the spec, checked its claims against the repo, and ran three wrong implementations against the spec's fixture. The spec is close to plannable: one low-stakes question, but four of the six done items can pass on a wrong result.

## Questions

1. **What does `search buy rope` (more than one argument) do?** The spec covers a missing word and an empty word, but not extra ones. `add` joins its arguments, so the owner may type a phrase unquoted and expect a phrase search. The options are joining the arguments, a usage error with exit 2, or ignoring the extras, and each needs a different test. My default would be the usage error, since the usage line says `<word>`.

Nothing else needs an answer. The claims under "What it rests on" and "Files" all hold today: the gate prints `ok` three times and exits 0, `search rope` prints the usage line and exits 2, and the `git grep` finds the 4 hits described.

## Done list: items that pass on a wrong result

Each wrong implementation below produced exactly the outputs and exit codes that items 1 to 3 assert for the fixture (`Buy rope`, `fix a.c`, `fix abc`, `ROPE ladder`).

- **Item 5 passes today with no change.** `grep -c notes README.md` prints 3 right now, so a README that never mentions `search` gets through. A check such as `grep -c 'notes search' README.md` prints 0 today.
- **Item 6 passes today with nothing built.** `bash scripts/gate.sh` already exits 0. It only confirms the old tests still pass, and no item covers these two stated behaviours:
  - **Missing notes file:** the spec says it counts as no match. Every new test makes its own file, so a plain `grep` on a missing file exits 2 with an error on stderr and nothing catches it.
  - **`list` unchanged:** no test runs `list` on a file that has notes in it beyond the one-note `test_add_then_list`.
- **Item 1 misses two wrong matches.**
  - **Whole-word matching** (`grep -iwF`) passes, because both `rope` hits in the fixture are whole words. The spec's own rule that `rope` finds `ropes` is never exercised; with this implementation `search rop` finds nothing.
  - **One-sided case folding** passes, because the search word is always lowercase. An implementation that lowercases the notes but not the word finds nothing for `search ROPE`.
  - A sorted output also passes, since `Buy rope` sorts before `ROPE ladder` anyway.
- **Item 2 covers only `.` and `*`.** `grep -iF "$word"` with no `--` guard passes, but `search -v` is then read as a grep option and waits on stdin instead of searching. Other characters, such as `[`, `?` and backslash, are also untested.
- **Item 3 checks stdout only.** An implementation that prints an error to stderr on no match passes, though the spec says no match prints nothing.

Item 4 holds if the test compares stderr to the full new usage line, as the spec describes.