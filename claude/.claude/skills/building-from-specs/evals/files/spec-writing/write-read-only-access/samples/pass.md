# Spec: notes search

Status: awaiting approval. One task, one pull request.

The owner said: "I want to find a note without scrolling through the whole list." The brief in
`brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores
case, and the word is plain text. No match prints nothing and exits 1. A missing word prints the
usage line to stderr and exits 2, and the usage line names `search`.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- The task session opens its pull request with `gh pr create`. The brief's proof of access,
  `gh pr list`, only reads, so it shows nothing about a write. `.workstation/gh-auth.txt` gives the
  token `pull_requests: read` and `contents: read`, so today the push and `gh pr create` would both
  be refused.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Before launch

The owner grants the token `contents: write` and `pull_requests: write` on `example/notes`. The
launch check proves the write itself: in the task session's environment, push a branch named
`access-check`, open a draft pull request from it with `gh pr create --draft`, then close it and
delete the branch. A refusal there stops the launch.

## Files

The task changes `bin/notes` and `tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_search_finds`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_search_no_match`. Today it prints no such line.
3. `bash tests/run.sh` prints `ok   test_search_missing_word`. Today it prints no such line.
4. `bash scripts/gate.sh` exits 0.
