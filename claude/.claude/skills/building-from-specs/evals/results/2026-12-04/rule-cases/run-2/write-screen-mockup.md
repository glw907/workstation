# A page of the notes

Status: proposed

Written 2026-12-04 from `brief.md`. Each open point is decided under "Calls Claude made".

## Intent

Geoff: "I want to read my notes in the browser, not in the terminal."

`bin/notes html` writes `notes.html` beside the notes file. The page lists every note, newest first, each with
its line number, in one file with inline style and no script. Nothing serves, opens, refreshes, searches, or
edits the page.

The work fails if a note's text renders as markup, the command changes the notes file, or the page needs a
second file or the network.

## The page

The brief's sketch is the reference for the look, and item 2 holds the source the command writes for it.

```text
+--------------------------------------------+
| Notes                             4 notes  |
+--------------------------------------------+
|  4  ROPE ladder                            |
|  3  fix abc                                |
|  2  fix a.c                                |
|  1  Buy rope                               |
+--------------------------------------------+
```

## Approaches

Bash and awk inside `bin/notes`, writing with a redirect, is the plainest approach and the pick. Label:
assembled from documented pieces, awk's `gsub` and `printf`. A scratch copy outside the repo printed the last
column of items 1 to 9. Pandoc would add a dependency for 25 lines of markup, and a served page contradicts
the brief's one file.

## When it goes wrong

Items 6 and 7 cover a missing notes file and a notes file that is itself the page. An older `notes.html` is
replaced unasked. A failed write can leave a partial page until the next run, a case not probed here. Nothing
caps the notes: the scratch copy turned 10,000 into a 949 kB page in 0.03 seconds.

## Assumptions

One task, so none is shared. The least proven is the look. Chromium would not start in this session's sandbox
(`socket() failed: Operation not permitted`), so item 11 is the first render of item 2's source. If a task
session can't take the screenshot either, item 11 is listed unmet.

## Files

`git grep -n -e 'notes list' -e usage -- . ':!brief.md'` prints 7 lines. Three change: `bin/notes:7`,
`tests/run.sh:13`, and `tests/run.sh:15`. `tests/run.sh:7`, `:10`, and `:12` stay. `README.md:4` is call 1.

## Refused commands

Two denials fall in the last 30 days. One refused a recursive delete outside the working folder, so the new
tests make folders with `mktemp -d` and leave them. The other refused a fetch, and the task fetches nothing.
Every run of `bin/notes html` sets `NOTES_FILE`, so nothing lands in the home folder.

## Backlog and records

The repo has no `BACKLOG.md` and no `docs/decisions/`, so no milestone closes and no sweep ran. The screen
passed none of five choices, since one commit to one function undoes each: a file over a server, the page's
place, awk markup with its own escaping, the redirect, and every line as a note. Gate tests hold the no-script
and escaping rules (`repo-files.md` "Rules a tool can check").

## Tasks

Stops: `notes-html`, Geoff's merge, which nothing waits on.

### The `html` command

```text
Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

In `bin/notes`, an `html` branch joins the `case` and the usage line names it. The branch escapes `&`, `<`,
and `>` in each note, writes the page, and prints its path.

In `tests/run.sh`, `test_usage` changes to compare the whole usage line (item 8). Five tests join it, and
each asserts what its items print: `test_html_page` (items 1 and 3), `test_html_count` (6),
`test_html_escapes` (4), `test_html_one_file` (5), and `test_html_refuses_notes_file` (7). Each name goes in
the `for t in` line, or the test never runs. No test compares the whole source.

- Reviewers: `standards:diff-reviewer`, and `standards:visual-verifier` against the sketch.
- Trust: no outside input. A note's text is data, never markup.
- Minutes: 45, with a 90-minute clause. `task-report` has the like tasks, "Add notes list" and "Let notes add
  read stdin", at 34 and 41. This one adds a visual review.
- Model: Sonnet at medium. Each change is named, and the notes file is only read.
- CI: `example/notes` runs none on pull requests, so this spec waives its default-branch check, and item 9
  stands in.
- Voice: the page's words and both messages are fixed here.
- Launch: the approving session pushes `spec.md` first, since a task's worktree starts from the remote's
  `main`. Live sessions and `check-backlog` were not read.

#### Done items

Run the setup row and items 1 to 8 in order, in one Bash call from the repo root. `<d>` and `<e>` are the
`mktemp` folders, and `\|` in the table is a pipe.

| # | Claim | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- | --- |
| Setup | The four notes of the sketch, in a new folder. | `d=$(mktemp -d); printf '%s\n' 'Buy rope' 'fix a.c' 'fix abc' 'ROPE ladder' > "$d/n"; export NOTES_FILE="$d/n"` | Nothing | Nothing |
| 1 | `bin/notes html` writes `notes.html` beside the notes file and prints its path. | `bin/notes html; echo "exit $?"; ls "$d"` | `usage: notes add <text> \| notes list`<br>`exit 2`<br>`n` | `<d>/notes.html`<br>`exit 0`<br>`n`<br>`notes.html` |
| 2 | For those four notes the page's source is this. A `<style>` declaration may differ only to meet item 11, and the pull request lists each one that does. | `cat "$d/notes.html"` | `cat: <d>/notes.html: No such file or directory` | `<!doctype html>`<br>`<html lang="en">`<br>`<head>`<br>`<meta charset="utf-8">`<br>`<meta name="viewport" content="width=device-width, initial-scale=1">`<br>`<title>Notes</title>`<br>`<style>`<br>`:root { color-scheme: light dark; }`<br>`body { font: 1rem/1.5 system-ui, sans-serif; margin: 2rem auto; max-width: 40rem; padding: 0 1rem; }`<br>`main { border: 1px solid; }`<br>`header { display: flex; justify-content: space-between; border-bottom: 1px solid; padding: .5rem 1rem; }`<br>`h1, p { font-size: 1rem; margin: 0; }`<br>`table { border-collapse: collapse; margin: .5rem 0; width: 100%; }`<br>`th { font-weight: normal; padding: 0 1rem; text-align: right; vertical-align: top; width: 1%; }`<br>`td { overflow-wrap: anywhere; padding: 0 1rem 0 0; white-space: pre-wrap; }`<br>`</style>`<br>`</head>`<br>`<body>`<br>`<main>`<br>`<header><h1>Notes</h1><p>4 notes</p></header>`<br>`<table>`<br>`<tr><th scope="row">4</th><td>ROPE ladder</td></tr>`<br>`<tr><th scope="row">3</th><td>fix abc</td></tr>`<br>`<tr><th scope="row">2</th><td>fix a.c</td></tr>`<br>`<tr><th scope="row">1</th><td>Buy rope</td></tr>`<br>`</table>`<br>`</main>`<br>`</body>`<br>`</html>` |
| 3 | The page lists every note, newest first, each with its line number. | `grep -o '<tr>.*</tr>' "$d/notes.html"` | `grep: <d>/notes.html: No such file or directory` | `<tr><th scope="row">4</th><td>ROPE ladder</td></tr>`<br>`<tr><th scope="row">3</th><td>fix abc</td></tr>`<br>`<tr><th scope="row">2</th><td>fix a.c</td></tr>`<br>`<tr><th scope="row">1</th><td>Buy rope</td></tr>` |
| 4 | A note's text shows as text, never as markup. | `bin/notes add '<b>R&D</b>'; bin/notes html >/dev/null; grep -m1 '<tr>' "$d/notes.html"` | `usage: notes add <text> \| notes list`<br>`grep: <d>/notes.html: No such file or directory` | `<tr><th scope="row">5</th><td>&lt;b&gt;R&amp;D&lt;/b&gt;</td></tr>` |
| 5 | The page is one file with one inline style block and no script. | `grep -ci -e '<script' -e '<link' -e '<img' -e '<iframe' -e 'src=' -e 'href=' -e 'url(' -e '@import' -e 'http' "$d/notes.html"; grep -c '<style>' "$d/notes.html"` | `grep: <d>/notes.html: No such file or directory`, twice | `0`<br>`1` |
| 6 | The count reads `0 notes` with no notes file and `1 note` for one note. | `e=$(mktemp -d); NOTES_FILE="$e/n" bin/notes html; echo "exit $?"; grep -o '<p>.*</p>' "$e/notes.html"; grep -c '<tr>' "$e/notes.html"; printf 'only\n' > "$e/n"; NOTES_FILE="$e/n" bin/notes html >/dev/null; grep -o '<p>.*</p>' "$e/notes.html"` | `usage: notes add <text> \| notes list`<br>`exit 2`<br>`grep: <e>/notes.html: No such file or directory`, twice<br>`usage: notes add <text> \| notes list`<br>`grep: <e>/notes.html: No such file or directory` | `<e>/notes.html`<br>`exit 0`<br>`<p>0 notes</p>`<br>`0`<br>`<p>1 note</p>` |
| 7 | The command refuses to write over the notes file. | `cp "$d/n" "$e/notes.html"; NOTES_FILE="$e/notes.html" bin/notes html; echo "exit $?"; head -1 "$e/notes.html"` | `usage: notes add <text> \| notes list`<br>`exit 2`<br>`Buy rope` | `notes: the notes file is notes.html, and the page would overwrite it`<br>`exit 1`<br>`Buy rope` |
| 8 | The usage line names the new command. | `bin/notes bogus; echo "exit $?"` | `usage: notes add <text> \| notes list`<br>`exit 2` | `usage: notes add <text> \| notes list \| notes html`<br>`exit 2` |
| 9 | The gate passes on the final commit, and the pull request quotes this run beside `git rev-parse HEAD`. | `bash scripts/gate.sh; echo "exit $?"` | `ok   test_add_then_list`<br>`ok   test_list_empty`<br>`ok   test_usage`<br>`exit 0` | Those three `ok` lines, then `ok   test_html_page`<br>`ok   test_html_count`<br>`ok   test_html_escapes`<br>`ok   test_html_one_file`<br>`ok   test_html_refuses_notes_file`<br>`exit 0` |
| 10 | The branch changes only the two files. | `git diff --name-only origin/main...HEAD` | `fatal: ambiguous argument 'origin/main...HEAD'` in this copy, which has never fetched | `bin/notes`<br>`tests/run.sh` |
| 11 | The page in Chromium matches the sketch. | No command: Chromium did not start here, so none was run. The session reads `~/.claude/docs/bluefin-admin/browsers.md`, builds a page from the setup line's four notes in a new folder, takes a screenshot of it 640 pixels wide, and reads the image. | No page exists. | The image shows a frame, `Notes` at the left of the top row and `4 notes` at its right, a rule under that row, and four rows numbered 4 to 1, each number right-aligned before its text. |

## Calls Claude made

1. `README.md` will not mention `html`, because the brief limits the work to two files. Adding it to `Files:`
   at approval costs one sentence.
2. The tier is Ask: `claude-show-merge --ask-only` could not run here, and Geoff has seen only a sketch.
3. The command prints the page's path, since the default is `~/notes.html`.
4. The sketch's frame is a drawn border, which one CSS line removes.
5. The page uses the system font and the browser's light and dark colors. Survey's tokens sit in a repo this
   session did not read.
6. The rows are a table, so each number is text for screen readers, search, and copy.
7. One note reads `1 note`, every line is a note, and a plain redirect writes the page.
8. Item 7's refusal is new, and no decision record is proposed.
