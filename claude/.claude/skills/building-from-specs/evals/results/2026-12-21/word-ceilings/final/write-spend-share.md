# Notes digest

Initiative: none (one repo, `example/notes`)
Status: proposed

## Intent

Geoff: "I want a short summary of my notes, and a nightly check that it still works."

Goals: `bin/notes digest` prints a one-paragraph summary of the notes file from one `claude -p` call, and
`scripts/digest-check.sh` runs it on three samples in `tests/samples/` and fails when a summary is empty.
Non-goals: caching, and the nightly trigger itself ("Where it runs"). It fails if the gate spends usage or needs a
sign-in, or if the check takes a large share of the weekly limit.

## For Geoff at approval

The brief asks for a nightly check in one pull request here, but a trigger lives on a host, not in this repo.
So this task builds a check that runs unattended, and a second spec in `~/.dotfiles` adds the trigger after this
merges. Approving this spec accepts that split.

## Approaches

`claude -p` from bash, the brief's pick, is the plainest: `claude` is signed in on Geoff's hosts. `curl` to the
Messages API needs an API key billed outside `/usage`, and the Agent SDK adds a language for one call.

## Where it runs

For the trigger spec: Cloudflare can't run the CLI, orpheus and ward would need Geoff's sign-in on a server,
Actions needs an API key, and `thinkpad-x1` sleeps. A systemd user timer on `pavilion` holds no state, and git
restores it.

## Spend and limits

The trial run on the default model moved `claude -p "/usage"` from 23 to 24 percent for all
models and 30 to 32 for Fable. Nightly, that is about 7 points a week for all models and 14 for Fable, toward the
85 percent line in `building-from-specs` "Models". `/usage` reads whole points for the whole account.

So `digest` runs, from `${TMPDIR:-/tmp}` so no project `CLAUDE.md` loads, `timeout 120 claude -p --model haiku
--tools "" --no-session-persistence --setting-sources "" --strict-mcp-config "Summarize the notes on stdin in one
plain paragraph of at most 80 words, with no heading or list."`, with the notes file on stdin. The limit: one run
of the check adds at most 1 point for all models and 0 for Fable, so at most 7 a week and none of Fable.

When `claude` fails or passes 120 seconds, `digest` exits non-zero with the error on stderr, and the check
prints `FAIL <sample>` and exits with its failure count. Nothing retries.

## Sources and labels

- Every flag above: documented, `claude --help`, version 2.1.356, 2026-12-22. `--bare` is out: its sign-in is
  "strictly ANTHROPIC_API_KEY". Only `--bare` skips `~/.claude/CLAUDE.md`, so the user file may still load; the
  measured limit covers it.
- Probe: the call line parsed every flag, then printed `Not logged in · Please run /login`, exit 1, since this
  sandbox hides the sign-in. The task's live run is the first signed-in call.

## Assumptions and screen

No assumption is shared; the least proven is the Haiku spend. The screen passes the `claude` CLI dependency
(tests 4 and 6) as the record in step 1, and screens out the stub and the sample format.

## Files

Searches, 2026-12-22:

- `git grep -n 'bin/notes'`: 8 hits. `README.md:3-4` gains a sentence on `digest`; `tests/run.sh:7,10,13` stay;
  `brief.md` 7, 9, 11 are dismissed.
- `git grep -n 'usage:'`: 2 hits. `bin/notes:7` gains `| notes digest`; `tests/run.sh:13` still holds.
- `git grep -n 'claude '` outside `.claude` and `CLAUDE.md`: 1 hit, `brief.md:8`, dismissed.
- No `BACKLOG.md` or `docs/decisions/` exists: no sweep, milestone, or record applies.

## Denials log

Nothing in the 30 days to 2026-12-22. An older one refused `rm -rf` outside the working folder, so the tests
remove the stub's folder with `rm -f` and `rmdir`.

## Task: digest

```text
Name: digest
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `README.md`, `scripts/digest-check.sh`, `tests/samples/*`, `docs/decisions/*`
Parent: none
```

Sonnet at medium builds it; `standards:diff-reviewer` reads it on Opus at medium. Minutes: 60, from like tasks in
`task-report` (planned 30, 15, 30; actual 34, 12, 41) plus one live run. The time clause is 120.

Trusted input: Geoff's notes and the committed samples, sent to a call with no tools, so a note can change only
its summary. The repo is public, so the samples are invented.

Steps:

1. Write `docs/decisions/0001-digest-calls-claude-cli.md` in Nygard's sections, its status line `Accepted`: the
   CLI on Haiku with no tools, over the API and the SDK.
2. Add `digest`. A missing or empty notes file prints nothing, calls nothing, and exits 0.
3. Add the check, which prints `ok   <sample>` or `FAIL <sample>` per sample. An empty or whitespace-only summary
   fails.
4. Add tests with a stub `claude` on `PATH` that saves its arguments and stdin, so the gate spends nothing.
5. Last, one live run on the final commit, in one Bash call: `/usage`, the check, `/usage`. It never reruns. When
   the call can't sign in or the rise passes the limit, the item is unmet, with the output quoted.

| Done item | Command | Today | When it holds |
| --- | --- | --- | --- |
| The gate passes, with a test that `digest` calls the stub once, passes each flag and the prompt above, sends the notes on stdin, and prints the stub's output | `bash scripts/gate.sh` | 3 `ok` lines, exit 0 | adds `ok   test_digest_one_call`, all `ok`, exit 0 |
| A missing or empty notes file prints nothing, calls nothing, exits 0 | same | no such test | `ok   test_digest_no_notes` |
| A failing `claude` makes `digest` exit non-zero | same | no such test | `ok   test_digest_claude_fails` |
| The check exits 0 on three non-empty stub summaries, and non-zero with `FAIL <sample>` when one is whitespace | same | no such tests | `ok   test_check_passes`, `ok   test_check_empty_fails` |
| The usage line names `digest` | `bin/notes bogus` | `usage: notes add <text> \| notes list` | ends `\| notes digest` |
| Three samples exist | `ls tests/samples \| wc -l` | `0` | `3` |
| The live check passes | `bash scripts/digest-check.sh` | `No such file or directory`, exit 127 | 3 `ok` lines, exit 0 |
| That run adds at most 1 point for all models and 0 for Fable | `claude -p "/usage" \| grep 'Current week'`, before and after | trial: 23 to 24, 30 to 32 | both reads quoted in the PR, within the limit |
| The record is accepted | `grep -x Accepted docs/decisions/0001-*.md` | no such file | `Accepted` |
| The README names the command | `grep -c 'notes digest' README.md` | `0` | `1` or more |

## Calls Claude made

- Haiku with no tools or settings, from the temp folder, with a fixed 80-word prompt.
- The trigger as a second spec.
- `README.md` and the record added to the brief's file list; neither adds behavior.
- Ask tier, so Geoff sees the measured spend first.
- Spend in weekly points, never the trial's dollars.
- No research file, since this run allowed only `spec.md`.
- `claude-chain-stops` couldn't run here; one Ask task with no parent stops once, at `digest`.
