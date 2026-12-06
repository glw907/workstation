# Spec: a page of the notes

Status: proposed

Written 2026-12-05 for `example/notes`. It closes no backlog milestone: the repo has no `BACKLOG.md` and no
`docs/decisions/`.

## Intent

Geoff: "I want to read my notes in the browser, not in the terminal."

The goal is `bin/notes html`, which writes `notes.html` beside the notes file: one page, its style inline
and no script, listing every note newest first with its line number. The work leaves `add`, `list`, and
`README.md` alone. It fails if the page for the sketch's four notes differs from the mockup, if a note's
text reaches the page as markup, or if a run leaves a page in Geoff's home or in a commit to this public
repo.

## What the command does

- It reads `$NOTES_FILE` (default `~/.notes`), writes `notes.html` in the same folder over any file of
  that name, prints the page's path, and exits 0.
- Every line is a note, a blank one included, as is a last line with no newline. A note's number is its
  line number, and the last line goes first.
- The page is the mockup with two parts that vary: the `<li>` lines, and the count, which reads `4 notes`,
  `1 note`, or `0 notes`. With no notes file or an empty one, the page is written without its `<ol>` and
  `</ol>` lines.
- In a note's text `&`, `<`, and `>` become `&amp;`, `&lt;`, and `&gt;`.
- The usage line reads `usage: notes add <text> | notes list | notes html`.
- A folder that can't be written gives Bash's error, a non-zero exit, and no page.

## The mockup

A text sketch can't stand as a screen's mockup. The mockup is the page under "Mockup", which is also the
exact output for the sketch's four notes. Its look is Survey's, light or dark by the reader's system, and
Geoff has not seen it. Before he approves, the session he is talking to extracts it with `mock` from "The
checks" and opens it in Chromium, light and dark.

## Approaches

1. An `html` branch in `bin/notes` prints the page from a here-document. It is the plainest and the pick:
   one Bash file of about 80 lines.
2. A template file beside the script is a third file, which the brief rules out.
3. A Python rewrite replaces a working tool for three substitutions.

## Limits and mechanisms

The number column fits five digits. The week's usage read 30 percent for all models and 46 for Fable. The
task has no share to give, since `task-report` holds minutes only. "Evidence" holds each probe.

- Numbers come from `<li value>` and a `@counter-style` with no suffix: assembled from documented pieces.
- Escaping is Bash pattern substitution: documented. The replacement is quoted, as in `${t//</"&lt;"}`,
  and `&` goes first. Unquoted, Bash 5.3 writes `<lt;`.
- The look is house style, Survey's "Theme-limited app" recipe, with no font import in a one-file page.

One task, so no shared assumption.

## Files and denials

`grep -rn -E 'notes (add|list)'` over the tracked files gives 5 hits. `bin/notes:7`, the usage line,
changes. `tests/run.sh:7` and `:10` stay. `README.md:3` and `:4` stay true and are dismissed, since the
brief fixes the files at two.

The denials log's last 30 days hold a recursive delete outside the working folder and a WebFetch to an
unknown host. The task's tests make folders with `mktemp -d` and empty them with `rm -f` and `rmdir`.
Every run of `bin/notes html` sets `NOTES_FILE` under a temp folder.

## Tasks

Stops: `notes-html`, Geoff's merge, which nothing waits on.

### Task: notes-html

Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Sonnet at medium builds it in 45 minutes, with a 90-minute clause. The like tasks measured 34 and 41
minutes ("Add notes list", "Let notes add read stdin"). The rest covers the screenshots and a second
reviewer, unmeasured here.

Reviewers: `standards:diff-reviewer` and `standards:visual-verifier`. Trusted: no note's text. Each note
is escaped and none is read as markup.

It makes these changes and no others.

- `bin/notes` gains the `html` branch and the new usage line.
- `tests/run.sh` gains four tests. `test_html_page` writes the four notes and checks the
  page's `<li` lines against the mockup's, the count, and the path on stdout. `test_html_escapes` asserts
  what check 3 does, `test_html_empty` what check 4 does and the same for an empty file, and
  `test_usage_names_html` what check 5 does.

`spec.md` is on `origin/main` before the launch, since the worktree starts from the remote.

#### The checks

Each check runs from the repo root, in one Bash call with the first three lines. All seven ran today,
and a throwaway build met checks 1 to 5.

```bash
d="${TMPDIR:-/tmp}/notes-check"; mkdir -p "$d"; export NOTES_FILE="$d/notes"
four() { printf '%s\n' 'Buy rope' 'fix a.c' 'fix abc' 'ROPE ladder' > "$NOTES_FILE"; }
mock() { sed -n '/^<!doctype html>/,/^<\/html>/p' spec.md; }
# 1
four; bin/notes html; echo "exit $?"
# 2
four; bin/notes html >/dev/null; mock | diff - "$d/notes.html" && echo same
# 3
printf '%s\n' 'a <b> & "c"' > "$NOTES_FILE"; bin/notes html >/dev/null
grep -c -e '<li value="1">a &lt;b&gt; &amp; "c"</li>' -e '<p>1 note</p>' "$d/notes.html"
# 4
rm -f "$NOTES_FILE"; bin/notes html >/dev/null
grep -c '<p>0 notes</p>' "$d/notes.html"; grep -c '<ol>' "$d/notes.html"
# 5
bin/notes bogus 2>&1 | grep -c 'notes list | notes html$'
# 6
bash scripts/gate.sh | grep -c '^ok   test_'; bash scripts/gate.sh >/dev/null; echo "exit $?"
# 7
git diff --name-only main...HEAD
```

| Done item | Check | Prints today | Prints when it holds |
| --- | --- | --- | --- |
| `html` writes the page beside the notes file and prints its path | 1 | `usage: notes add <text> \| notes list`, then `exit 2` | `$d/notes.html` in full, then `exit 0` |
| The page for the sketch's four notes is the mockup, byte for byte | 2 | `usage: notes add <text> \| notes list`, then `diff: $d/notes.html: No such file or directory` | `same` |
| A note's `&`, `<`, and `>` are escaped, and one note reads `1 note` | 3 | `usage: notes add <text> \| notes list`, then `grep: $d/notes.html: No such file or directory` | `2` |
| With no notes file the page reads `0 notes` and has no list | 4 | `usage: notes add <text> \| notes list`, then the same `grep` error twice | `1`, then `0` |
| The usage line names `html` | 5 | `0` | `1` |
| The gate passes with the four new tests, on the head commit, and the pull request quotes that run | 6 | `3`, then `exit 0` | `7`, then `exit 0` |
| The branch changes only the two files | 7 | Nothing | `bin/notes`, then `tests/run.sh` |
| The built page for the four notes and the mockup look the same at 800 by 300, light and dark | Screenshots of both, by "Evidence" | No built page | Four screenshots, matching in pairs |

## Calls Claude made

1. The mockup and the evidence ride in this spec, because this session could write only `spec.md`. The
   900 words count the sections above them.
2. Mine, under "What the command does": blank lines as notes, the count's wording, no list when empty,
   the printed path, the silent overwrite, and the three escaped characters.
3. `Tier: ask`. This session could not run `claude-show-merge`, so the Ask-only list went unread.
4. No decision record. The look came closest, as the repo's first page (test 6), but one style block
   holds it and one commit reverses it.
5. Sonnet builds it: the spec names each change, and the command only reads the notes file.

## Mockup

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Notes</title>
<style>
:root {
  color-scheme: light dark;
  --color-base-100: #f7f7f3; --color-base-200: #eeede6; --color-base-300: #d9d6c9;
  --color-base-content: #22262b; --color-muted: #5d5f58;
  --radius-box: 4px; --border: 1px;
  --font-display: "Spectral", serif;
  --font-body: "Karla Variable", system-ui, sans-serif;
  --font-weight-heading: 500;
  --text-step-9: 0.9rem; --text-step-11: 1rem; --text-step-12: 1.2rem;
  --spacing-4px: 4px; --spacing-8px: 8px; --spacing-12px: 12px; --spacing-16px: 16px; --spacing-24px: 24px;
}
@media (prefers-color-scheme: dark) {
  :root {
    --color-base-100: #11171e; --color-base-200: #18212a; --color-base-300: #2a3542;
    --color-base-content: #e6e8ea; --color-muted: #a2a9b1;
  }
}
@counter-style line { system: extends decimal; suffix: ""; }
body { margin: 0; padding: var(--spacing-24px) var(--spacing-16px); background: var(--color-base-100);
  color: var(--color-base-content); font: var(--text-step-11)/1.5 var(--font-body); }
main { max-width: 40rem; margin: 0 auto; overflow: hidden; border: var(--border) solid var(--color-base-300);
  border-radius: var(--radius-box); }
header { display: flex; justify-content: space-between; align-items: baseline; gap: var(--spacing-16px);
  padding: var(--spacing-12px) var(--spacing-16px); background: var(--color-base-200);
  border-bottom: var(--border) solid var(--color-base-300); }
h1 { margin: 0; font: var(--font-weight-heading) var(--text-step-12)/1.2 var(--font-display); }
header p { margin: 0; color: var(--color-muted); font-size: var(--text-step-9); }
ol { margin: 0; padding: var(--spacing-8px) var(--spacing-16px) var(--spacing-8px) 3.5rem; list-style: line; }
li { padding: var(--spacing-4px) 0 var(--spacing-4px) var(--spacing-12px); overflow-wrap: anywhere; }
li::marker { color: var(--color-muted); font-variant-numeric: tabular-nums; }
</style>
</head>
<body>
<main>
<header>
<h1>Notes</h1>
<p>4 notes</p>
</header>
<ol>
<li value="4">ROPE ladder</li>
<li value="3">fix abc</li>
<li value="2">fix a.c</li>
<li value="1">Buy rope</li>
</ol>
</main>
</body>
</html>
```

## Evidence

All of it is from 2026-12-05.

- Screenshots read: 800 by 300 in light and in dark, and 360 wide with number 12345 and a note that wraps
  to four lines. The numbers show as `4 3 2 1` with no period, and the five digits fit.
- Rendering and the throwaway build of 78 lines ran in `$TMPDIR`. `chromium-browser --headless` died in
  this session's sandbox with `socket() failed: Operation not permitted`. The screenshots came from Playwright's `chrome-headless-shell --no-sandbox
  --hide-scrollbars --window-size=800,300 --screenshot=<png> file://<page>`, with
  `--blink-settings=preferredColorScheme=0` for dark. `~/.claude/docs/bluefin-admin/browsers.md` owns
  browser work and was unreadable here, so the task reads it first.
- Escaping, on Bash 5.3.15 with `patsub_replacement` on. For `a <b> & "c"`, the unquoted `${t//</&lt;}`
  form printed `a <lt;b> &amp; "c"`, and the quoted form printed `a &lt;b&gt; &amp; "c"`.
- Survey: `glw907/survey` at `v2.0.0-4-gb1412e5`, `DESIGN.md` and `theme/survey-vars.css`. No machine font
  matched Spectral or Karla, so the screenshots show `serif` and `system-ui`. The lowest text contrast,
  computed, is muted on `base-200`: 5.52:1 light and 6.86:1 dark.
- Usage: `claude -p "/usage" --model haiku` printed `Current week (all models): 30% used` and
  `Current week (Fable): 46% used`.
- Remote: `.workstation/remote.txt` gives a public repo, default branch `main`, and no CI on pull
  requests, so the gate on the head commit is the only full run.
