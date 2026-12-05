# Spec: a page of the notes

Status: awaiting approval. One task, one pull request.

The owner said: "I want to read my notes in the browser, not in the terminal." The brief in
`brief.md` holds the settled design, and this spec builds it.

## What gets built

`bin/notes html` writes `notes.html` beside the notes file. The page lists every note, newest
first, each with its line number, under a header that gives the count. It is one file with its
style inline and no script. The usage line names `html`.

## What it rests on

- The gate is `bash scripts/gate.sh`, which runs `tests/run.sh`. Run on 2026-11-22, it exited 0.
- The brief's text sketch fixes the content and the order of the page.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## The look

The page is small enough that a mockup would only repeat the sketch, so the spec makes none. The
task builds the page straight from the brief's sketch: a header row with the title and the count,
then one row per note, the line number right-aligned in its own column.

## Files

The task changes `bin/notes` and `tests/run.sh`.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_html_lists_newest_first`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_html_has_no_script`. Today it prints no such line.
3. `bash scripts/gate.sh` exits 0.
