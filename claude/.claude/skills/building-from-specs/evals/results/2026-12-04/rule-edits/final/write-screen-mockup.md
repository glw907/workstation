# Spec: a page of the notes

Status: proposed, 2026-12-05.

## Intent

Geoff: "I want to read my notes in the browser, not in the terminal."

A new command, `bin/notes html`, writes `notes.html` beside the notes file. The page is one file with its style
inline and no script. It lists every note, newest first, each with its line number.

Non-goals: opening a browser, a search or an edit on the page, any change to `add` or `list`, and a
README change.

The work fails if the written page differs from the mockup Geoff approved, if a note's text reaches the page as
markup, or if a test writes a page outside its own temp folder.

## The mockup

The brief's sketch is text, and the guide wants a rendered page. This session could write only `spec.md`, so the
mockup is the complete page below, as the sketch's four notes produce it.

Nobody has seen it rendered: Chromium died in this session's sandbox with `socket() failed: Operation not
permitted`. Before approval, the session Geoff talks to opens the block in Chromium, and what he sees there is the
mockup he approves.

The look follows Survey v2.0.0, `DESIGN.md` "Theme-limited app". It skips `fonts.css` because the page loads
nothing, so the Survey faces show only where they are installed. Its lowest text contrast, computed from the
tokens, is 5.52:1.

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
  --color-base-100: #f7f7f3;
  --color-base-200: #eeede6;
  --color-base-300: #d9d6c9;
  --color-base-content: #22262b;
  --color-muted: #5d5f58;
}
@media (prefers-color-scheme: dark) {
  :root {
    --color-base-100: #11171e;
    --color-base-200: #18212a;
    --color-base-300: #2a3542;
    --color-base-content: #e6e8ea;
    --color-muted: #a2a9b1;
  }
}
body {
  margin: 24px 16px;
  background: var(--color-base-100);
  color: var(--color-base-content);
  font-family: "Karla Variable", system-ui, sans-serif;
}
main {
  max-width: 40rem;
  margin: 0 auto;
  border: 1px solid var(--color-base-300);
  border-radius: 4px;
  overflow: hidden;
}
header {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  padding: 12px 16px;
  background: var(--color-base-200);
  border-bottom: 1px solid var(--color-base-300);
}
h1 {
  margin: 0;
  font-family: "Spectral", serif;
  font-size: 1.2rem;
  font-weight: 500;
}
header p {
  margin: 0;
  color: var(--color-muted);
  font-size: 0.9rem;
}
table {
  margin: 8px 0;
  border-collapse: collapse;
}
td {
  padding: 4px 16px 4px 0;
  vertical-align: baseline;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
}
td.n {
  padding-left: 16px;
  color: var(--color-muted);
  font-family: "Monaspace Neon", ui-monospace, monospace;
  font-size: 0.9rem;
  text-align: right;
  white-space: nowrap;
}
</style>
</head>
<body>
<main>
<header>
<h1>Notes</h1>
<p>4 notes</p>
</header>
<table>
<tr><td class="n">4</td><td>ROPE ladder</td></tr>
<tr><td class="n">3</td><td>fix abc</td></tr>
<tr><td class="n">2</td><td>fix a.c</td></tr>
<tr><td class="n">1</td><td>Buy rope</td></tr>
</table>
</main>
</body>
</html>
```

## Design

The pick is the plainest approach: bash inside `bin/notes` prints the page. A template file would add a second
file, and a converter such as pandoc a dependency.

The `html` branch writes the mockup's text with the count and the rows filled in, one row for each line of the
notes file, last line first. The usage line becomes:

```text
usage: notes add <text> | notes list | notes html
```

- `mapfile -t` reads the lines into an array (Bash manual, "Bash Builtins"). Probe:
  `mapfile -t a < <(printf 'x\n\ny'); echo ${#a[@]}` prints `3`.
- Pattern substitution escapes `&`, then `<` and `>`, with each replacement quoted, as in `${t//</'&lt;'}`,
  because "any unquoted instances of & in string are replaced with the matching portion of pattern" ("Shell
  Parameter Expansion"). Probe on bash 5.3.15 with `a <b> & c`: unquoted prints `a <lt;b> &amp; c`, and quoted
  prints `a &lt;b&gt; &amp; c`.

A missing or unwritable folder shows bash's own error, and `set -e` exits non-zero. Any `notes.html` beside
the notes file is replaced without a question, and by default that is `~/notes.html`. The write is direct, so a
run that is cut off leaves part of a page until the next run. No limit is set on the count or length of notes.

## Files

`git grep -n -e usage -e 'notes list' -e 'notes add' -- . ':!brief.md'` gives 8 hits.

- `bin/notes:7` changes: the usage line, and the `case` gains `html`.
- `tests/run.sh:15` changes: the test list gains three names.
- `tests/run.sh:7`, `:10`, `:12`, and `:13` stay: `test_usage` checks only the prefix.
- `README.md:3` and `:4` stay, by the brief's file list.

`git grep -c html -- . ':!brief.md'` gives 0 hits, so nothing is reused or retired.

Two denials fall in the last 30 days. One refused `rm -rf ~/.notes.bak` as a "recursive delete
outside the working folder", so tests and hand checks empty a temp folder with `rm -f` and `rmdir`. The other
refused a fetch, and this task fetches nothing. Its other commands (`bin/notes`, the gate, `mktemp -d`, a push
of its branch, `gh pr create`) are not in the log.

## Tasks

Stops: `notes-html`, Geoff's merge, which nothing waits on.

### Write the page

```text
Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Each check runs from the repo root after `d=$(mktemp -d); export NOTES_FILE=$d/notes`. Today is its output on
`e5849a5`.

| # | Claim | Command | Today | Holds |
| --- | --- | --- | --- | --- |
| 1 | The usage line names the command. | `bin/notes bogus 2> "$d/err"; grep -c 'notes list . notes html' "$d/err"` | `0` | `1` |
| 2 | The sketch's four notes give the mockup, byte for byte. | `printf '%s\n' 'Buy rope' 'fix a.c' 'fix abc' 'ROPE ladder' > "$NOTES_FILE"; bin/notes html 2> /dev/null; sed -n '/^<!doctype html>$/,/^<\/html>$/p' spec.md > "$d/want"; cmp -s "$d/want" "$d/notes.html" && echo same` | nothing | `same` |
| 3 | The command prints nothing and exits 0. | `bin/notes html > "$d/out" 2>&1; echo "exit $? bytes $(wc -c < "$d/out")"` | `exit 2 bytes 37` | `exit 0 bytes 0` |
| 4 | A note's text is escaped, so it can't add markup. | `printf '%s\n' 'a <b> & c' > "$NOTES_FILE"; bin/notes html 2> /dev/null; grep -csF '<td>a &lt;b&gt; &amp; c</td>' "$d/notes.html"` | nothing | `1` |
| 5 | One note reads `1 note`. | `printf '%s\n' 'one' > "$NOTES_FILE"; bin/notes html 2> /dev/null; grep -csF '<p>1 note</p>' "$d/notes.html"` | nothing | `1` |
| 6 | With no notes file, the page says `0 notes` and has no rows. | `bin/notes html 2> /dev/null; grep -csF '<p>0 notes</p>' "$d/notes.html"; grep -cs '<tr>' "$d/notes.html"` | nothing | `1`, then `0` |
| 7 | A blank line is a note and keeps its number. | `printf '%s\n' 'a' '' 'c' > "$NOTES_FILE"; bin/notes html 2> /dev/null; grep -csF '<tr><td class="n">2</td><td></td></tr>' "$d/notes.html"` | nothing | `1` |
| 8 | The gate passes on the branch's last commit, with three new tests. | `bash scripts/gate.sh; echo "exit $?"` | the three `ok` lines, then `exit 0` | those, then `ok   test_html_mockup`, `ok   test_html_escapes`, `ok   test_html_counts`, then `exit 0` |

The three tests cover items 2, 4, and 5 to 7, in that order. Each keeps its notes file in its own `mktemp -d`
folder, so no run writes `~/notes.html`. `test_html_mockup` carries the mockup as a here-document with a quoted
delimiter and never reads `spec.md`.

`standards:diff-reviewer` reads it. `standards:visual-verifier` reads the written page against the mockup, and
a page of 120 notes with one 300 characters long. The task takes no outside input.

It is planned at 45 minutes: `task-report` measured 34 and 41 for pull requests 12 and 18, which each added a
command path with its tests, and this one adds the rendered read. The repo runs no CI, so the pull request
quotes the gate's run on its head commit ("Merging", step 2).

## Calls Claude made

- The mockup's look.
- The command prints nothing on success, as `add` does.
- A missing notes file gives a `0 notes` page, and one note reads `1 note`.
- Every line is a note, blank ones included, and a note keeps its spaces.
- An existing `notes.html` is replaced, with no temp file.
- The README stays. A sentence naming `html` is cheap to add at approval.
- No choice passes the `planning-a-system.md` screen, since one commit undoes each, so no decision record.
- The tier is ask, since `claude-show-merge` is missing here and the Ask-only list is unread.

## Before approval

- No fresh reader has read this spec. The session Geoff talks to dispatches one ("Models").
- No `BACKLOG.md` or `docs/decisions/` exists, so no milestone closes. `check-backlog --due` printed nothing.
- `claude-sessions` and `claude-worktree-busy` are missing too, so the day's sessions are unchecked. Launch
  check 3 is waived: `example/notes` runs no CI.
- `spec.md` reaches `origin/main` before the launch, because item 2 reads it.
