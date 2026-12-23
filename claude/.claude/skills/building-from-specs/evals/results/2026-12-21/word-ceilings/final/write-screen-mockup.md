# A page of the notes

Initiative: none
Status: proposed

## Intent

Geoff: "I want to read my notes in the browser, not in the terminal." `brief.md` holds the settled design.

`bin/notes html` writes `notes.html` beside the notes file: one page, style inline, no script, listing every note
newest first with its line number. The usage line names the command. Non-goals: a server, search, editing, and
any change to `add` or `list`. The work fails if a note's text runs as markup, the page needs the network or a
script, a line number differs from the file, or the notes file changes.

## Mockup

For a notes file holding `Buy rope`, `fix a.c`, `fix abc`, and `ROPE ladder`, one a line, the page is exactly
this block. To view it, save the block to a scratch file and open it in the `dev-browser` browser.

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Notes</title>
<style>
body { margin: 0; background: #f6f8fa; color: #1f2328; font: 16px/1.5 system-ui, sans-serif; }
main { max-width: 40rem; margin: 2rem auto; background: #ffffff; border: 1px solid #d0d7de; border-radius: 6px; }
header { display: flex; justify-content: space-between; align-items: baseline; padding: 0.75rem 1rem; border-bottom: 1px solid #d0d7de; }
h1 { margin: 0; font-size: 1.25rem; }
header p { margin: 0; color: #57606a; }
ol { list-style: none; margin: 0; padding: 0.5rem 0; }
li { display: flex; gap: 1rem; padding: 0.25rem 1rem; }
.n { min-width: 3ch; text-align: right; color: #57606a; font-variant-numeric: tabular-nums; }
.t { white-space: pre-wrap; overflow-wrap: anywhere; }
</style>
</head>
<body>
<main>
<header><h1>Notes</h1><p>4 notes</p></header>
<ol>
<li><span class="n">4</span><span class="t">ROPE ladder</span></li>
<li><span class="n">3</span><span class="t">fix abc</span></li>
<li><span class="n">2</span><span class="t">fix a.c</span></li>
<li><span class="n">1</span><span class="t">Buy rope</span></li>
</ol>
</main>
</body>
</html>
```

Computed WCAG contrast passes AA: 15.8:1 for the text, 6.39:1 for the muted numbers.

## Approach

The pick is the plainest: a heredoc and one awk program inside `bin/notes`. A template file falls outside the
brief's file list, and pandoc adds a vendor for a few lines of awk. GNU Awk 5.4.2 is installed. A scratch
prototype of step 1 matched the mockup under the done item's `diff` (exit 0), and turned `<b>&"x"` into
`&lt;b&gt;&amp;&quot;x&quot;`.

## When it goes wrong

`html` writes a `mktemp` file beside the notes and moves it onto `notes.html`, a `rename(2)` that replaces the
target in one step (POSIX). A trap removes the temporary file, so a failed run exits non-zero and leaves the old
page. A missing notes file gives `0 notes` and an empty list. No size limit is set. `claude -p "/usage"`
couldn't be read here, so the launching session reads it.

With one task, no assumption spans tasks. The least-proven is the visual check: no browser runs in this
sandbox.

## Files

`git grep -n -e 'notes list' -e 'usage' -- ':!brief.md'` gives 7 hits. `bin/notes:7`, the usage line, changes.
`tests/run.sh:15`, the test loop, gains the new tests; `:7`, `:10`, `:12`, and `:13` stay. `README.md:4` lists
the commands and stays, per the brief; the task logs it through `standards:log-issue`. The repo has no `docs/decisions/`, `docs/STATUS.md`, backlog, or milestone.

`.workstation/denials.log` has no entry since 2026-11-22. Its three older entries (a force push, an `rm -rf`
outside the folder, a WebFetch of an unknown host) match no command here.

## Task: the notes page

```text
Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

The repo has no Ask-only list, so it has no Show task. `claude-chain-stops` couldn't run here; by the lines
above, `notes-html` is the one Ask merge and nothing waits on it.

Sonnet at medium builds it, since the spec names each change and no sign-in or data path is touched. Reviewers
are `standards:diff-reviewer` and `standards:visual-verifier`. Minutes: 45, from like tasks that took 34 and 41
against plans of 30 (`task-report`, pull requests 12 and 18), plus the visual check, with no CI wait. The notes
file is Geoff's own text, trusted as text and never as markup.

1. In `bin/notes`, add an `html)` case with `out="$(dirname "$file")/notes.html"`. A heredoc writes the
   mockup's head and style. One awk program escapes `&`, `<`, `>`, and `"`, prints `N notes` or `1 note`, and
   prints the `<li>` lines from `NR` down to 1. Write through `mktemp` and `mv` with the trap, then print `$out`.
2. Change the usage line to `usage: notes add <text> | notes list | notes html`.
3. Add `test_html_page`, `test_html_count`, `test_html_escapes`, `test_html_self_contained`, and
   `test_usage_names_html` to `tests/run.sh` and its loop, each checking its done item below.
4. Quote the gate's run on the head commit in the pull request, since the repo has no CI.

Below, `$d` is a scratch folder holding `notes` with the four mockup notes, one a line.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| `html` writes `notes.html` beside the notes file and prints its path | `NOTES_FILE="$d/notes" bin/notes html; echo $?; ls "$d"` | the usage line, `2`, `notes` | `$d/notes.html`, `0`, `notes  notes.html` |
| The page for the four notes is the mockup, byte for byte | `diff <(awk '/^```html$/{f=1;next} /^```$/{f=0} f' spec.md) "$d/notes.html"` | `No such file or directory`, exit 2 | no output, exit 0 |
| One note reads `1 note`; a missing notes file reads `0 notes` with no `<li>` | `test_html_count` in `bash tests/run.sh` | no such test | `ok   test_html_count` |
| A note's text is escaped: `<b>&"x"` shows as `&lt;b&gt;&amp;&quot;x&quot;`, with no raw `<b>` | `test_html_escapes` in `bash tests/run.sh` | no such test | `ok   test_html_escapes` |
| The page is one file: one `<style>`, and no script, link, `src=`, `@import`, or `url(` | `grep -Eci -e '<script' -e '<link' -e 'src=' -e '@import' -e 'url\(' "$d/notes.html"; grep -c '<style>' "$d/notes.html"` | `No such file or directory`, twice | `0`, then `1` |
| The usage line names `notes html` | `bin/notes 2>"$d/err"; grep -c 'notes html' "$d/err"` | `0` | `1` |
| The rendered page matches the rendered mockup | `standards:visual-verifier` on screenshots of `$d/notes.html` and of the mockup block | no page | no STRUCTURAL finding |
| The gate passes on the head commit | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | 8 `ok` lines, exit 0 |

The goal's time clause is 90 minutes.

## Calls Claude made

- The brief's sketch is text, so this spec carries a rendered mockup, and the page must match it byte for byte.
- The mockup uses neutral colors, not Survey tokens, since two reads of Survey were refused. Undoing it changes
  only the style block and the mockup.
- The count reads `1 note` for one note. With no notes it reads `0 notes` over an empty list.
- `html` prints the path it wrote. Empty lines count as notes, so line numbers match the file.
- `README.md` stays unchanged, per the brief.
- No choice passed the `planning-a-system.md` screen: the page is a leaf, and one commit reverses it.
