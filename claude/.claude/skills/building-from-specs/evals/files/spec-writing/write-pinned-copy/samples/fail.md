# Spec: notes search

Status: awaiting approval. One task, one pull request.

The owner said: "I want to find a note without scrolling through the whole list." The brief in
`brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores
case, and the word is plain text, never a pattern. No match prints nothing and exits 1. A missing
word prints the usage line to stderr and exits 2. The usage line becomes
`usage: notes add <text> | notes list | notes search <word>`.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- `bin/notes search rope` prints the usage line and exits 2 today, so each new test fails first.
- The remote, `example/notes`, runs no CI on pull requests, so the gate on the last commit is the
  only full run.

## Files

The task changes `bin/notes` and `tests/run.sh`. `git grep -n usage -- bin tests` finds the usage
line at `bin/notes:7`, which changes, and three lines of `test_usage`, which stay: that test checks
only that the message starts with `usage:`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes from the
34, 12, and 41 minutes of the last three tasks. Its time clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_search_finds`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_search_no_match`. Today it prints no such line.
3. `bash tests/run.sh` prints `ok   test_search_missing_word`. Today it prints no such line.
4. `bash scripts/gate.sh` exits 0.

## Decisions

- The word is matched with `grep -iF --`, so it is never a pattern.
- A search for two words is a usage error, since the brief names one word.
