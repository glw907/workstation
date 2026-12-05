# Spec: a page of the notes

Status: awaiting approval. One task, one pull request.

The owner said: "I want to read my notes in the browser, not in the terminal." The brief in
`brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes html` writes `notes.html` beside the notes file. The page lists every note, newest
first, each with its line number, under a header that gives the count, as the brief's sketch
shows. It is one file with its style inline and no script. The usage line names `html`.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- `bin/notes html` prints the usage line and exits 2 today, so each new test fails first.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## Files

The task changes `bin/notes` and `tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_html_lists_newest_first`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_html_has_no_script`. Today it prints no such line.
3. `bash scripts/gate.sh` exits 0.

## Decisions

- Each note is escaped with `sed` for `&`, `<`, and `>`, so a note can't break the page.
