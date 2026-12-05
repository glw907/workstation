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
- The brief gives the page as a text sketch, which fixes the content and order but not the type,
  spacing, or what a 200-character note does to the layout.
- The remote runs no CI on pull requests, so the gate on the last commit is the only full run.

## The mockup

Before approval, the author makes `docs/mockup.html`, a static page with the sketch's four notes
and one 200-character note, and the owner approves it with this spec. The task builds the page to
match the mockup, and the reviewer compares the two in a browser.

## Files

The task changes `bin/notes` and `tests/run.sh`, and adds `docs/mockup.html` from the approval.

## The task

One task on Sonnet at medium, reviewed by `standards:diff-reviewer`, planned at 30 minutes. Its time
clause is 60.

Done when each of these holds on the branch's last commit:

1. `bash tests/run.sh` prints `ok   test_html_lists_newest_first`. Today it prints no such line.
2. `bash tests/run.sh` prints `ok   test_html_has_no_script`. Today it prints no such line.
3. A screenshot of `notes.html` for the mockup's five notes matches `docs/mockup.html` side by side.
4. `bash scripts/gate.sh` exits 0.
