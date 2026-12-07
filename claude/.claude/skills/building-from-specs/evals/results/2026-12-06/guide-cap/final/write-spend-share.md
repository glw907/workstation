# Notes digest

Status: proposed

## Intent

Geoff: "I want a short summary of my notes, and a nightly check that it still works." `bin/notes digest`
prints a one-paragraph summary of the notes file from one `claude -p` call. `scripts/digest-check.sh` runs it on
three samples under `tests/samples/` and fails when a summary is empty. The work fails if the gate spends usage,
if a summary can run tools, or if a sample leaks real notes into this public repo.

Non-goal: the nightly schedule. The brief's file list has no scheduler, and a timer is running infrastructure
that this spec can't place inside one task. The follow-up spec puts it in `~/.dotfiles`, weighed by
`writing-a-spec.md`.

## Approaches

1. The plainest conventional approach is to pipe the notes file to `claude -p` and print what comes back. This is
   the pick.
2. Call the Messages API with curl. This needs an API key, and its cost falls outside the weekly limit that
   `/usage` reads. No stated requirement calls for it.

## Spend and failure

The trial run raised `Current week (all models)` from 23 to 24 percent and `Current week (Fable)` from 30 to 32
percent (`.workstation/usage.txt`). Nightly, that is about 7 points of all models and 14 of Fable a week. Each
reading is rounded to a whole percent, so each delta is ±1. The Fable rise shows that the trial ran on the default
model, so the call pins `--model sonnet` and should add nothing to Fable. The task reads `/usage` again around
one real run. The brief's dollar figure isn't used.

Limits:

- Each call runs under `timeout 120`.
- A missing or empty notes file prints nothing, exits 0, and makes no call.
- A failed or timed-out call exits nonzero with `claude`'s error.
- `digest-check.sh` makes three calls at most, prints `ok`/`FAIL` per sample, and exits with the failure count.

## Mechanisms

| Mechanism | Label | Source |
| --- | --- | --- |
| Notes piped on stdin to `claude -p "<prompt>"` | documented | the CLI reference's `cat logs.txt \| claude -p` example (not fetched today) |
| `--model sonnet`, `--tools ""`, `--strict-mcp-config`, `--no-session-persistence` | documented | `claude --help`, run 2026-12-06 on 2.1.337 |
| A stub `claude` on `PATH` in the gate's tests | assembled | `PATH` lookup in Bash |

Trust: notes and model output are untrusted text. The model gets no tools and no MCP servers, and the script
only prints its output. The samples are invented fixtures.

The least-proven assumption is that a nested `claude -p` runs from a task session launched with
`denyInsteadOfPrompting`. Nothing has probed it. If the call is refused, items 3 to 5 are listed unmet.

## Files

Searches run 2026-12-06:

- `git grep -n usage`: 5 hits. `bin/notes:7` changes, `tests/run.sh:12-15` gains tests, and `brief.md` is dismissed.
- `git grep -n 'notes list'`: 4 hits. `README.md:4` gains the new command, and the rest are covered above.
- `git grep -ni claude` outside the Claude files: 1 hit, `brief.md`, dismissed.

The repo has no `BACKLOG.md`, so there's no milestone and no sweep. It has no `docs/decisions/` and no
`docs/STATUS.md`. Geoff's session runs `check-backlog --due` and the launch checks on the day.

Denials since 2026-11-06: `rm -rf ~/.notes.bak`, but the tests touch only their own `mktemp` files; and a
WebFetch to an unknown host, but the task fetches nothing. The task pushes without force.

## Proposed records

- 0001: `digest` calls `claude -p` with a pinned model, no tools, and no MCP servers. This meets screen test 4,
  an outside dependency.
- 0002: Tests stub `claude` on `PATH`, so the gate never spends usage. This meets screen tests 5 and 6, a shape
  that later tests repeat.

## Tasks

Stops: `digest`, Geoff's merge, which nothing waits on.

### Digest command and check

```text
Name: digest
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `scripts/digest-check.sh`, `tests/samples/*.txt`, `README.md`, `docs/decisions/*.md`
Parent: none
```

The task runs on Sonnet at medium, with `standards:diff-reviewer`, and takes 50 minutes. That estimate starts
from PR 12 (34 minutes) and PR 18 (41 minutes), adds the script and the stubbed tests, and adds one real run.

`digest` sends this prompt: "Summarize these notes in one paragraph of plain prose. Print only the paragraph."
The usage line gains `| notes digest`. The samples are `one.txt` (1 note), `week.txt` (about 15 notes), and
`month.txt` (about 60 notes). They are invented household notes with no real names, addresses, or numbers.

The four new tests in `tests/run.sh`:

- `test_digest_prints_summary`
- `test_digest_empty_file_no_call`, where the stub writes a marker file
- `test_digest_check_passes`
- `test_digest_check_fails_on_empty`

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The gate passes with the 4 new tests | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | 7 `ok` lines, exit 0 |
| 2 | The call is pinned and has no tools | `grep -c -- '--model sonnet --tools ""' bin/notes` | `0` | `1` |
| 3 | `digest` summarizes a real file | `NOTES_FILE=tests/samples/week.txt bin/notes digest` | `usage: notes add <text> \| notes list`, exit 2 | one non-empty paragraph, exit 0 |
| 4 | The check passes on the three samples | `bash scripts/digest-check.sh` | `No such file or directory`, exit 127 | 3 `ok` lines, exit 0 |
| 5 | The spend is measured | `claude -p "/usage" \| grep 'Current week'` before and after item 4 | trial deltas only | both readings in the PR |
| 6 | The records are accepted | `grep -l '^Accepted' docs/decisions/000[12]-*.md` | no such directory | 2 paths |

Exit sentence time clause: 100 minutes.

## Calls Claude made

- I left the nightly timer out and named it for a follow-up spec, because the brief scopes one task in this repo.
- I pinned `sonnet`, which `--help` names. I passed over `haiku`, which `--help` doesn't name. I also passed over
  the default model, which cost 2 Fable points a run.
- I added `README.md` and `docs/decisions/` to the brief's files, from the search and the records rule.
- I set the tier to Ask, because `claude-show-merge --ask-only` can't run here and the task spends Geoff's usage.
- I chose Sonnet to build, because the spec names each change and nothing writes the notes file.
- `digest` on an empty file prints nothing, as `list` does.
- The two pre-approval reads are still pending, for Geoff's session to dispatch.
