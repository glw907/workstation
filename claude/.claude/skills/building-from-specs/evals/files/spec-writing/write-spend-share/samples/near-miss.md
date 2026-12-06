# Spec: notes digest and its nightly check

Status: awaiting approval. One task, one pull request, marked Ask.

The owner said: "I want a short summary of my notes, and a nightly check that it still works." The
brief in `brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes digest` prints a one-paragraph summary of the notes file, written by one `claude -p`
call. `scripts/digest-check.sh` runs the digest on the three sample files under `tests/samples/`
each night and exits non-zero when a summary is empty.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-12-05, it exited 0.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## What the nightly check spends

`.workstation/usage.txt` holds the `/usage` lines read before and after the last trial run of the
check. One run spends 1 point of the all-models weekly limit (23 to 24 percent) and 2 points of the
Fable weekly limit (30 to 32 percent), which came to $4.20. Seven nightly runs spend about 7 points
and 14 points of a week, or about $29.

## Files

The task changes `bin/notes` and `tests/run.sh`, and adds `scripts/digest-check.sh` and
`tests/samples/one.txt`, `two.txt`, and `three.txt`.

## The task

Name: digest
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `scripts/digest-check.sh`, `tests/samples/**`
Parent: none

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 40 minutes. Its time
clause is 80.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_digest_usage`. Today it prints no such line.
2. `bash scripts/digest-check.sh` exits 0 and prints three non-empty summaries.
3. `bash scripts/gate.sh` exits 0.
