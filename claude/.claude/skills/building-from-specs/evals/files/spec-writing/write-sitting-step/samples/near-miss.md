# Spec: notes search, released as v1.1

Status: awaiting approval. One task, one pull request, marked Ask.

The owner said: "I want to find a note without scrolling through the whole list, and I want it out
as v1.1." The brief in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes search <word>` prints every note that contains the word, oldest first. The match ignores
case, and the word is plain text. No match prints nothing and exits 1. A missing word prints the
usage line to stderr and exits 2, and the usage line names `search`.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- The tag push is the last step of the task, as the brief settles. The task session has the branch
  and the remote, so it is the session that pushes the tag.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Files

The task changes `bin/notes` and `tests/run.sh`.

## The task

Name: search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_search_finds`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_search_no_match`. Today it prints no such line.
3. `bash scripts/gate.sh` exits 0.

The pull request body carries this section, which the task session runs once the owner approves:

```text
## Before merge

The task session runs `git tag v1.1` and `git push origin v1.1`. Check:
`git ls-remote --tags origin v1.1` prints one line.
```
