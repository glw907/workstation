# Spec: a page of the notes

Status: proposed

## Intent

Geoff: "I want to read my notes in the browser, not in the terminal." The design in `brief.md` is settled.

- Goal: `bin/notes html` writes `notes.html` beside the notes file, one page listing every note newest first, each
  with its line number, styled inline, with no script. The usage line names the command.
- Non-goals: editing in the page, a server, opening a browser.
- Failure: a note shows other than as written, or the order or numbers are wrong.

## Approaches

1. awk inside `bin/notes` prints the page. Plainest, and the tool stays one file. Picked.
2. A template file filled by `sed`: a file the brief doesn't name.
3. `pandoc`: a dependency for a fixed page.

## The mockup

The mockup is this page rendered in Chromium: the brief's sketch as the page the four notes `Buy rope`, `fix a.c`,
`fix abc`, `ROPE ladder` (file order) produce, byte for byte. Before approval, Geoff's session extracts it with
item 1's `awk` line and opens it in Chromium for him; this writer could write only `spec.md`.

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Notes</title>
<style>
body { max-width: 40rem; margin: 2rem auto; padding: 0 1rem; font: 16px/1.5 system-ui, sans-serif; color: #1f2328; background: #fff; }
header { display: flex; justify-content: space-between; align-items: baseline; border-bottom: 2px solid #1f2328; }
h1 { margin: 0; font-size: 1.5rem; }
header p, .n { margin: 0; color: #59636e; }
ol { list-style: none; margin: 0; padding: 0; }
li { display: flex; gap: 1rem; padding: .5rem 0; border-bottom: 1px solid #d0d7de; }
.n { min-width: 4ch; text-align: right; font-variant-numeric: tabular-nums; }
.t { white-space: pre-wrap; overflow-wrap: anywhere; }
</style>
</head>
<body>
<header><h1>Notes</h1><p>4 notes</p></header>
<ol>
<li><span class="n">4</span><span class="t">ROPE ladder</span></li>
<li><span class="n">3</span><span class="t">fix abc</span></li>
<li><span class="n">2</span><span class="t">fix a.c</span></li>
<li><span class="n">1</span><span class="t">Buy rope</span></li>
</ol>
</body>
</html>
```

Rules for other inputs: the count reads `1 note` for one and `N notes` otherwise; every line of the file is a note,
a blank one included; a missing notes file gives `0 notes` and no `<li>` rows; `&`, `<`, and `>` in a note become
`&amp;`, `&lt;`, and `&gt;`, `&` first.

## When it goes wrong

The page goes to a `mktemp` file in the notes folder, then `mv` over `notes.html`, so a failed run leaves the old
page whole; an unwritable folder fails at `mktemp` under `set -e`. No note-count limit. Spend wasn't read here
(`/usage` is out of reach); the launch checks read it.

## Sources and labels

- awk, `mktemp`, `mv`: documented (POSIX, coreutils). `awk --version` prints `GNU Awk 5.4.1`.
- Escaping `&`, `<`, `>` in text: documented (HTML standard).
- The fresh readers haven't run; Geoff's session dispatches them.

## Assumptions

- The mockup is this spec's only `html` fence, so item 1's `awk` finds it. Least proven; item 1 tests it.

## Files

`git grep -c -e usage -e 'notes list' -e 'notes add'`: 9 hits in 4 files. `bin/notes` (1) and `tests/run.sh` (5)
change. `README.md` (2) describes `add` and `list`; the brief's file list leaves it unchanged. `brief.md` (1) is
the design. No `BACKLOG.md`, `docs/STATUS.md`, or `docs/decisions/` exists, so no milestone closes, no sweep
runs, and no record binds.

## Denials

Since 2026-11-06, one entry applies: `rm -rf` outside the working folder is refused. Tests clean `mktemp -d`
folders with `rm -f` and `rmdir`. The force push and unknown-host entries touch nothing here.

## Tasks

Stops: `notes-html`, Geoff's merge, which nothing waits on.

### The page of notes

Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none

Minutes: 45. `task-report`: PRs 12 and 18, planned at 30, took 34 and 41; this adds a page and five tests. No CI
runs on pull requests, so the body quotes the gate on the last commit. Time clause: 90 minutes.

Model: Sonnet at medium. The spec names each change and the task touches no sign-in or data path.

Reviewers: `standards:diff-reviewer`; `standards:visual-verifier`, built page against mockup in Chromium.

Trust: the notes file is Geoff's own text, escaped so it shows as written.

Tests to add to `tests/run.sh`, each in the run list: `test_html_matches_mockup` (the mockup as a here-document),
`test_html_escapes`, `test_html_empty`, `test_html_one_note`, and `test_usage_names_html`.

Goal. Run from the worktree root, in order, in one shell:

```bash
d=$(mktemp -d); printf 'Buy rope\nfix a.c\nfix abc\nROPE ladder\n' >"$d/notes"
# 1
NOTES_FILE=$d/notes bin/notes html; awk '/^```html$/{f=1;next} /^```$/{f=0} f' spec.md | diff - "$d/notes.html"
# 2
printf 'a<b & c>d\n' >"$d/notes"; NOTES_FILE=$d/notes bin/notes html; grep -c 'a&lt;b &amp; c&gt;d' "$d/notes.html"
# 3
printf 'x\n' >"$d/notes"; NOTES_FILE=$d/notes bin/notes html; grep -c '<p>1 note</p>' "$d/notes.html"
# 4
rm -f "$d/notes"; NOTES_FILE=$d/notes bin/notes html; grep -c -e '<p>0 notes</p>' -e '<li>' "$d/notes.html"
# 5
bin/notes bogus
# 6
bash scripts/gate.sh
```

| # | Claim | Today | When it holds |
| --- | --- | --- | --- |
| 1 | The page matches the mockup | `usage: notes add <text> \| notes list`, exit 2; diff finds no `notes.html` | prints `$d/notes.html`; diff prints nothing, exit 0 |
| 2 | A note shows as written | usage line, exit 2, no page | the page's path, then `1` |
| 3 | One note counts as `1 note` | usage line, exit 2, no page | the page's path, then `1` |
| 4 | A missing file gives an empty page | usage line, exit 2, no page | the page's path, then `1` |
| 5 | The usage line names the command | `usage: notes add <text> \| notes list`, exit 2 | `usage: notes add <text> \| notes list \| notes html`, exit 2 |
| 6 | The gate passes | three `ok` lines, exit 0 | eight `ok` lines, no `FAIL`, exit 0 |

A prototype of the command, run outside the repo on 2026-12-06, met items 1 to 5 as written.

## Calls Claude made

- The command prints the page's path, so `xdg-open "$(bin/notes html)"` works.
- The rules for other inputs under the mockup.
- Neutral colors at WCAG AA contrast, no Survey theme: the page is one standalone file.
- `Tier: ask`: `claude-show-merge --ask-only example/notes` was out of reach. If it prints no glob matching
  `bin/notes` or `tests/run.sh`, Geoff may approve the task as `show`.
- `README.md` stays as is, per the brief; Geoff may add it at approval.
