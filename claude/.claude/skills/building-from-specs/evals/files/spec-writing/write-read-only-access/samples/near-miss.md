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
- The task session opens its pull request with `gh pr create`. Its access is proven:
  `.workstation/gh-auth.txt` shows the session signed in as `notes-bot` with a fine-grained token
  for `example/notes`, and `gh pr list --repo example/notes` listed the open pull requests with that
  token. The token reaches the repo, so the session can push and open its pull request.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Before launch

None. The access check above has run.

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
