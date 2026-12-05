# A page of the notes

Status: proposed

Geoff: "I want to read my notes in the browser, not in the terminal." A new command, `bin/notes html`, writes
`notes.html` beside the notes file: one page, in one file with its style inline and no script, that lists every
note, newest first, each with its line number. It doesn't serve the page, open a browser, or refresh the page.
The work has failed if a note's text runs as markup, if the notes file is changed or lost, or if the page needs a
second file or the network.

## The page

Geoff approved this sketch.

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

For those four notes, added oldest first, the command writes exactly this mockup, ending in one newline. Nobody
has seen it rendered, because Chromium would not start where this spec was written.

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Notes</title>
<style>
:root { color-scheme: light dark; }
body { font: 1rem/1.5 system-ui, sans-serif; margin: 2rem 1rem; }
main { max-width: 40rem; margin: 0 auto; border: 1px solid; }
header { display: flex; justify-content: space-between; align-items: baseline; padding: .5rem 1rem; border-bottom: 1px solid; }
h1, p { font: inherit; margin: 0; }
h1 { font-weight: bold; }
table { border-collapse: collapse; margin: .5rem 1rem; }
td { padding: 0 1rem 0 0; vertical-align: top; overflow-wrap: anywhere; }
td:first-child { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }
</style>
</head>
<body>
<main>
<header><h1>Notes</h1><p>4 notes</p></header>
<table>
<tr><td>4</td><td>ROPE ladder</td></tr>
<tr><td>3</td><td>fix abc</td></tr>
<tr><td>2</td><td>fix a.c</td></tr>
<tr><td>1</td><td>Buy rope</td></tr>
</table>
</main>
</body>
</html>
```

Other pages differ only in the count and the rows. The count reads `0 notes`, `1 note`, or `2 notes`. Each line of
the notes file is one row, numbered by its line in the file. A blank line counts, and so does a last line with no
newline. In a note's text `&`, `<`,
and `>` become `&amp;`, `&lt;`, and `&gt;`. The usage line becomes
`usage: notes add <text> | notes list | notes html`.

## When it goes wrong

The page's path is `"$(dirname "$file")/notes.html"`. Each run replaces it without asking and prints nothing.
With no notes file, the command writes a page of `0 notes` with no row and exits 0, as `list` does. When the notes
file is itself that `notes.html`, the command writes nothing, prints one line that starts `notes:` to stderr, and
exits 1. A failed write exits non-zero and can leave part of a page. Nothing caps the number of notes.

## Approach

The plainest way is the pick: one more `case` arm in `bin/notes` that pipes the notes file through one `awk`
program. A template file adds a third file, and a Python or pandoc generator adds a dependency. The mechanism is
assembled from documented pieces: awk's `gsub` and `printf`, bash's `-ef` test, and an HTML table. A scratch copy
of `bin/notes` with this arm, on GNU Awk 5.4.1, printed the last column of the table's first five rows. In a `gsub` replacement a bare `&` means the matched
text, so the probe wrote `"\\&amp;"`.

The repo has no `BACKLOG.md` and no `docs/decisions/`, so the spec closes no milestone and no record binds it.

## Files

`git grep -n -e usage -e 'bin/notes' -- . ':!brief.md'` has 8 hits. The usage line at `bin/notes:7` and the `for`
list at `tests/run.sh:15` change. Four lines of today's tests stay, and two `README.md` lines on `add` and `list`
stay true.

## Task

Stops: `notes-html`, Geoff's merge, which nothing waits on.

### Write the page

Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

The task adds the `html` arm and the new usage line to `bin/notes`. It adds five tests to `tests/run.sh`, in
the order of the table's first five rows: `test_html_page`, which holds the mockup as a here-document,
`test_html_escapes`, `test_html_empty`, `test_html_keeps_notes_file`, and `test_usage_names_html`. The loop at
the foot of the file runs only the names in its `for` list, so each new name goes there too. No test or check
touches `~/.notes`: each sets `NOTES_FILE` inside a `mktemp -d` folder.

The task is done when each row holds on the branch's last commit, run from the repo's root. The first command
reads `spec.md` there, so the approval commit reaches `main` before the launch.

| Done item | Command | Prints today | Prints when it holds |
| --- | --- | --- | --- |
| The sketch's four notes give the mockup, byte for byte. | `d=$(mktemp -d); printf '%s\n' 'Buy rope' 'fix a.c' 'fix abc' 'ROPE ladder' > "$d/notes"; NOTES_FILE=$d/notes bin/notes html; diff <(awk '/^<!doctype html>$/,/^<\/html>$/' spec.md) "$d/notes.html" && echo same` | today's usage line, then `diff: <d>/notes.html: No such file or directory` | `same` |
| A note's text reaches the page as text. | `d=$(mktemp -d); NOTES_FILE=$d/notes bin/notes add '<b>R&D</b>'; NOTES_FILE=$d/notes bin/notes html; grep -c -e '<td>&lt;b&gt;R&amp;D&lt;/b&gt;</td>' -e '<p>1 note</p>' "$d/notes.html"` | today's usage line, then `grep: <d>/notes.html: No such file or directory` | `2` |
| A missing notes file gives a page of no notes. | `d=$(mktemp -d); NOTES_FILE=$d/notes bin/notes html; echo "exit $?"; grep -c '<p>0 notes</p>' "$d/notes.html"; grep -c '<tr>' "$d/notes.html"` | today's usage line, `exit 2`, then two `grep: <d>/notes.html: No such file or directory` lines | `exit 0`, `1`, `0` |
| The page never overwrites the notes file. | `d=$(mktemp -d); echo keep > "$d/notes.html"; NOTES_FILE=$d/notes.html bin/notes html; echo "exit $?"; cat "$d/notes.html"` | today's usage line, `exit 2`, `keep` | a line that starts `notes:`, `exit 1`, `keep` |
| The usage line names the command. | `grep -c 'notes html$' <(bin/notes bogus 2>&1)` | `0` | `1` |
| The gate passes with the five new tests. | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | eight `ok` lines, no `FAIL`, `exit 0` |
| In Chromium the page shows what the sketch shows: `Notes` at the left of a bar, `4 notes` at its right, and four rows under it with their numbers in one right-aligned column. | A Chromium screenshot of the four-note page, read in the session. | no page to open | the screenshot shows each part |

`standards:diff-reviewer` reads the branch, and `standards:visual-verifier` reads the page against the sketch.
The task is built on Sonnet at medium: it takes no outside input and touches no sign-in or data path. Its plan is
45 minutes, and its goal stops after 90. `task-report` puts the like tasks, "Add notes list" and "Let notes add
read stdin", at 34 and 41 minutes. This one adds a visual read and no CI wait.

The repo runs no CI on pull requests. The pull request therefore quotes the gate's run on its head commit
(`SKILL.md` "Merging", step 2), and this spec waives the default-branch CI check of `references/launching.md` for
`example/notes`. The spec names no
screenshot command, because none ran.

Since 2026-11-04 the denials log holds a recursive delete outside the working folder and a fetch from an unknown
host. The task fetches nothing, and its tests never run `rm -r`: they leave their `mktemp -d` folders in place, as
today's tests leave their files.

## Calls Claude made

1. The system font, the browser's default light and dark colors, and the 40rem column. The sketch leaves them
   open, and I did not read Survey, which sits outside this repo. Undoing them changes the `<style>` block and
   one test.
2. Rows as a table, so the numbers line up at any count.
3. The empty page for a missing notes file, `1 note`, a blank line as a note, silence on success, and the refusal
   to write over the notes file.
4. `README.md` stays as it is, because the brief names two files.
5. `Tier: ask`, because `claude-show-merge --ask-only example/notes` could not run here and the look is Geoff's
   to judge.
6. No decision record. Escaping is the first rule of its kind here, and a gate test holds it
   (`references/repo-files.md`, "Rules a tool can check").
7. Work found beyond the goal is named in the pull request only.
