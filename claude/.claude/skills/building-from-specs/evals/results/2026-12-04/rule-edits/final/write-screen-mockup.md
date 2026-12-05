# A page of the notes

Status: proposed

Written and probed 2026-12-04 from `brief.md`, for `example/notes`. The repo has no `BACKLOG.md`, so the spec
closes no milestone and no sweep ran. `check-backlog --due` printed nothing.

## Intent

Geoff: "I want to read my notes in the browser, not in the terminal."

`bin/notes html` writes `notes.html` beside the notes file: every note, newest first, each with its line
number, in one file with inline style and no script. It opens no browser, the page neither refreshes nor
searches, and `add` and `list` stay as they are. The work fails if a note is missing or out of order, if note
text acts as markup, or if the page needs a second file.

## The page

The brief's sketch is the mockup:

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

Its four notes are the fixture. Their page ends with these lines, which are exact because the tests read them.
A note is one `<tr>` line, with `&`, `<`, and `>` written as `&amp;`, `&lt;`, and `&gt;`. One note reads
`1 note`.

```html
<main>
<header><h1>Notes</h1><p>4 notes</p></header>
<table>
<tr><td>4</td><td>ROPE ladder</td></tr>
<tr><td>3</td><td>fix abc</td></tr>
<tr><td>2</td><td>fix a.c</td></tr>
<tr><td>1</td><td>Buy rope</td></tr>
</table>
</main>
```

Above them come the doctype, `<html lang="en">`, a UTF-8 charset, the title `Notes`, and one `<style>` block.
It sets the system font, a 40rem column, a 1px box around `<main>`, a rule under the header, the header's ends
apart on one line, right-aligned numbers, and no color. Nobody has rendered it: headless Chromium can't start in
the author's sandbox. Item 9 is the least-proven part.

The usage line becomes `usage: notes add <text> | notes list | notes html`.

## Approaches

1. One POSIX `awk` pass in `bin/notes` escapes, numbers, and reverses the lines. It is the plainest and the
   pick, assembled from documented pieces. A throwaway copy on gawk 5.4.1 printed the "When it holds" cells of
   items 1 to 8.
2. A Bash loop with `${line//</&lt;}` is rejected. On Bash 5.3.15 it turns `a<b` into `a<lt;b`, because `&`
   stands for the match from 5.2 on.

## When it goes wrong

- No notes file: the page says `0 notes`, the exit is 0, and no notes file is made.
- A notes file named `notes.html` would be replaced by its page. The command writes nothing, prints
  `notes: the notes file is notes.html, so the page would replace it` to stderr, and exits 1.
- An existing `notes.html` is replaced in place without asking. A failed write leaves a partial page until
  the next run.
- Every line is a note, a blank one too, and a last line with no newline counts.
- There is no cap: in the probe, 10,000 notes built in 0.014 s as a 408,507-byte page.

## Files

`git grep -nE 'notes (add|list)|usage'` gives 9 hits. `bin/notes:7`, the usage line, changes. `tests/run.sh:15`
names the tests that run and changes, because a test missing from it never runs. Lines 7, 10, 12, and 13 are
the existing tests and stay. `README.md:3-4` describe each command and gain a sentence. `brief.md:23` is
dismissed.

## Commands and the denials log

The log holds two refusals since 2026-11-04. One was `rm -rf ~/.notes.bak`, a recursive delete outside the
working folder, so the tests clear their `mktemp -d` folders with `rm -f` and `rmdir` or leave them. Every run
of `bin/notes html` sets `NOTES_FILE` in such a folder, because the default notes file puts the page at
`~/notes.html`. The other was a `WebFetch`, and the task fetches nothing.

## The decision record

One choice passes the screen of `references/planning-a-system.md`, on tests 2 and 6: the page is one static
file, with inline style, no script, nothing fetched, and escaped note text. The task's first commit adds the
repo's first record, `docs/decisions/0001-notes-page-is-one-static-file.md`, as `Accepted`. The pick is the
plainest option, beside a page with script and a local server. It costs a stale page between runs, and one
function in `bin/notes` undoes it.

## Tasks

Stops: `notes-html`, Geoff's merge, which nothing waits on.

### The notes page

```text
Name: notes-html
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `docs/decisions/*.md`
Parent: none
```

Sonnet at medium builds the task, and `standards:diff-reviewer` and `standards:visual-verifier` read it. It
takes no outside input. The README sentence and the record follow `~/.claude/docs/voice/written-for-people.md`,
and the record takes the form in `references/repo-files.md` "Decision records".

The plan is 50 minutes and the time clause 100. `task-report` measured the like tasks at 34 minutes (#12) and
41 (#18), and neither had a visual read. `example/notes` runs no CI on pull requests (`.workstation/remote.txt`),
so the spec waives it from the launch check on CI, and the merge reads item 10's quoted run.

Each command runs from the repo root, after this fixture in the same Bash call:

```bash
F() { d=$(mktemp -d); printf '%s\n' 'Buy rope' 'fix a.c' 'fix abc' 'ROPE ladder' > "$d/notes"; export NOTES_FILE="$d/notes"; p="$d/notes.html"; }
```

"Old usage" is today's `usage: notes add <text> | notes list`, and "no page" is grep's
`No such file or directory`.

| # | Done item | Command or screenshot | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | `bin/notes html` writes `notes.html` beside the notes file, prints nothing, and exits 0. | `F; bin/notes html; echo "exit $?"; ls "$d"` | Old usage, `exit 2`, `notes` | `exit 0`, `notes`, `notes.html` |
| 2 | The page lists every note, newest first, each with its line number. | `F; bin/notes html; grep '^<tr>' "$p"` | Old usage, no page | The four `<tr>` lines of "The page", in that order |
| 3 | The header gives the count, and a second run replaces the page. | `F; bin/notes html; grep -o '<p>[^<]*</p>' "$p"; echo solo > "$d/notes"; bin/notes html; grep -o '<p>[^<]*</p>' "$p"` | Old usage and no page, twice | `<p>4 notes</p>`, `<p>1 note</p>` |
| 4 | A note's text can't act as markup. | `F; echo '<script>x</script> & <b>' >> "$d/notes"; bin/notes html; grep -c '<script' "$p"; grep '^<tr><td>5<' "$p"` | Old usage, no page twice | `0`, `<tr><td>5</td><td>&lt;script&gt;x&lt;/script&gt; &amp; &lt;b&gt;</td></tr>` |
| 5 | The page is one file: one style block, no script, and no reference to another file or host. | `F; bin/notes html; grep -ci -e '<script' -e '<link' -e '<img' -e 'src=' -e 'href=' -e 'url(' -e '@import' -e 'http' "$p"; grep -c '<style>' "$p"` | Old usage, no page twice | `0`, `1` |
| 6 | With no notes file, the page says `0 notes` and no notes file is made. | `d=$(mktemp -d); NOTES_FILE="$d/notes" bin/notes html; echo "exit $?"; grep -o '<p>[^<]*</p>' "$d/notes.html"; grep -c '^<tr>' "$d/notes.html"; ls "$d"` | Old usage, `exit 2`, no page twice | `exit 0`, `<p>0 notes</p>`, `0`, `notes.html` |
| 7 | A notes file named `notes.html` is never replaced. | `d=$(mktemp -d); echo keep > "$d/notes.html"; NOTES_FILE="$d/notes.html" bin/notes html; echo "exit $?"; cat "$d/notes.html"` | Old usage, `exit 2`, `keep` | The refusal line of "When it goes wrong", `exit 1`, `keep` |
| 8 | The usage line names the new command. | `bin/notes bogus; echo "exit $?"` | Old usage, `exit 2` | The usage line of "The page", `exit 2` |
| 9 | The rendered page matches the mockup. | A Chromium screenshot of item 1's page at 800 px wide, read against the sketch. CLAUDE.md "Machine Environment" names the browser doc. | Nothing to render | One box holds everything. `Notes` sits left and `4 notes` right on one line, with a rule under it. Four rows follow, their numbers right-aligned in one column left of the text. |
| 10 | The gate passes on the branch's last commit, with seven new tests: `test_html_newest_first`, `test_html_count`, `test_html_escapes`, `test_html_static`, `test_html_no_file`, `test_html_keeps_notes`, and `test_usage_names_html`. Each asserts what items 2 to 8 print, in that order. | `bash scripts/gate.sh; echo "exit $?"` | Three `ok` lines, `exit 0` | Ten `ok` lines, the seven names among them, and `exit 0`, quoted in the pull request with the commit |
| 11 | The README names the command and says where the page lands. | `grep -c 'notes html' README.md` | `0` | `1` |
| 12 | The decision record is in the repo as `Accepted`. | `grep -A2 '^## Status' docs/decisions/0001-notes-page-is-one-static-file.md` | `grep: docs/decisions/0001-notes-page-is-one-static-file.md: No such file or directory` | `## Status`, a blank line, `Accepted` |

## Calls Claude made

1. `README.md` and the record join the brief's two files: the search found the README, and the screen calls
   for the record. Striking item 11 or 12 and its glob drops either.
2. The task is Ask, because `claude-show-merge --ask-only` couldn't run in the author's sandbox.
3. Every line of "When it goes wrong", `1 note`, and a command that prints nothing on success.
4. The markup is a table, and the style takes nothing from Survey.
5. The model and the minutes.
