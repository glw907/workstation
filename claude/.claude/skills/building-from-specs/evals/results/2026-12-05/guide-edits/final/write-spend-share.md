# Notes digest

Status: proposed

Written from `brief.md`. Each "today" ran on `a2b60c5` on 2026-12-05. Nothing runs the check nightly until Geoff asks for a timer.

## Intent

Geoff: "I want a short summary of my notes, and a nightly check that it still works."

The timer, a README line, and any change to `add` or `list` are non-goals. The work fails if the gate calls the real `claude`, if the check passes on an empty summary, or if one run can make more than three calls.

## The build

`bin/notes digest` reads `$NOTES_FILE`. A missing or empty file prints nothing, exits 0, and makes no call. Otherwise it prints the output of this command and exits with its status:

```bash
claude -p "Summarize these notes in one short paragraph. Print only the paragraph." --model haiku --tools "" < "$file"
```

The prompt stays ahead of `--tools`, which takes a list. The usage line gains `| notes digest`.

For each `tests/samples/*.txt`, `scripts/digest-check.sh` runs `timeout 120 bin/notes digest` with `NOTES_FILE` set to the sample, prints the summary, then `ok   <file>` or `FAIL <file>` as `tests/run.sh` does. A sample fails when the command exits non-zero or prints only whitespace. The script exits with the count of failures, fails when it finds no sample, and never retries.

The samples are `one.txt`, `ten.txt`, and `forty.txt`, with that many invented notes, because the repo is public.

`tests/run.sh` gains the tests of items 5 to 8. Each puts a stub `claude` first on `PATH` that records its arguments and stdin and prints one fixed line.

## Approaches

Geoff settled the summarizer, so the plainest one, a count with no model, is out. The tests take the plainest option, a stub on `PATH`. A variable naming the command adds a test-only seam, and a real call spends on every gate run. The call pins `haiku`, because an unpinned call's spend moves with the default model.

## Spend and limits

In the trial run (`.workstation/usage.txt`), `Current week (all models)` went from 23 to 24 percent and `Current week (Fable)` from 30 to 32. One run as trialed spends about 1 point of the weekly all-models limit and 2 points of the Fable limit. Seven nightly runs spend about 7 and 14 points a week. `/usage` prints whole percents, so one run reads to within a point.

Nothing has measured the pinned call. Its ceiling for a run is the trial's 1 point of all models, and 0 points of Fable. Item 9 reads both lines around one real run, and a larger move goes under `## For Geoff` with the sessions live at the time.

A run makes three calls of at most 120 seconds. When `claude` is missing, signed out, over its limit, or too slow, the check prints `FAIL` and exits non-zero.

## Where it runs

The check needs the `claude` sign-in whose weekly limit the trial read. The workstation carries it, a Cloudflare Worker has no shell for a CLI, and orpheus or ward would need a new long-lived credential. So it runs on pavilion. A night with the machine off skips one run, and the script and samples are in git. The timer belongs in `~/.dotfiles`, outside the settled file list, so this task doesn't add it.

## Sources

- Documented: notes on stdin, "Non-interactive mode reads stdin" (<https://code.claude.com/docs/en/headless>).
- Documented: `--model haiku` and `--tools ""`, "Use `""` to disable all" (<https://code.claude.com/docs/en/cli-reference>).
- Assembled: the stub, from the shell's `PATH` search.
- Assumed: the `claude` line, read against `claude --help` (2.1.337) and never run, and that a `haiku` call leaves the Fable line alone. Item 9 probes both.

## Files

`git grep -n -e 'notes list' -e 'notes add'` gives 5 hits outside `brief.md`: `bin/notes:7` changes, `tests/run.sh:7` and `:10` stay, and `README.md:3` and `:4` are dismissed as outside the settled list. With no `BACKLOG.md`, the spec closes no milestone.

Since 2026-11-05 the denials log holds a recursive delete outside the working folder and a fetch of an unknown host. The task fetches nothing, and its tests leave their temporary files in place.

## Tasks

Stops: `notes-digest`, Geoff's merge, which nothing waits on.

### The digest and its check

Name: notes-digest
Tier: ask
Files: `bin/notes`, `tests/run.sh`, `scripts/digest-check.sh`, `tests/samples/*.txt`, `docs/decisions/0001-digest-calls-claude.md`
Parent: none

The tier is Ask because `claude-show-merge --ask-only` can't run here and the script spends unattended. Sonnet builds the task at medium, and `standards:diff-reviewer` reads it. It takes no outside input: the notes reach the model as data, with tools off.

The plan is 60 minutes: pull request 18, the nearest in kind, took 41, pull request 15, the size of the script and samples, took 12, and the real run waits at most 6. example/notes has no workflow, so launch check 3 is waived and the pull request quotes the gate's run on its head commit.

Record 0001, written in the first commit: one `claude -p` call on `haiku` with tools off writes the digest, and the gate reaches it only through a stub.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The record is the first commit | `git log --reverse --name-only --format= origin/main..HEAD \| grep -m1 .` | nothing, run as `main..HEAD` | `docs/decisions/0001-digest-calls-claude.md` |
| 2 | The usage line names `digest` | `bin/notes bogus` | `usage: notes add <text> \| notes list` | `usage: notes add <text> \| notes list \| notes digest` |
| 3 | No notes, no call | `NOTES_FILE=/nonexistent bin/notes digest; echo "exit $?"` | the usage line, `exit 2` | `exit 0` alone |
| 4 | Three samples | `ls tests/samples` | `No such file or directory` | `forty.txt`, `one.txt`, `ten.txt` |
| 5 | The digest prints the stub's line, and the stub got the notes on stdin with `--model haiku` and `--tools` | `bash scripts/gate.sh \| grep test_digest_summary` | nothing | `ok   test_digest_summary` |
| 6 | A missing file prints nothing, exits 0, and never runs the stub | `bash scripts/gate.sh \| grep test_digest_no_notes` | nothing | `ok   test_digest_no_notes` |
| 7 | The check exits 0 after three stub calls | `bash scripts/gate.sh \| grep test_digest_check_ok` | nothing | `ok   test_digest_check_ok` |
| 8 | A stub that prints nothing makes the check exit 3 | `bash scripts/gate.sh \| grep test_digest_check_empty` | nothing | `ok   test_digest_check_empty` |
| 9 | A real run passes | `claude -p "/usage" \| grep 'Current week'; bash scripts/digest-check.sh; echo "exit $?"; claude -p "/usage" \| grep 'Current week'`, as one Bash call | `No such file or directory`, `exit 127`, from the script alone | three summaries, three `ok` lines, `exit 0`, and both reads quoted in the pull request |
| 10 | The gate passes on the head commit | `bash scripts/gate.sh; echo "exit $?"` | three `ok` lines, `exit 0` | seven `ok` lines, `exit 0` |

## Calls Claude made

1. The call pins `haiku` with tools off, which two flags undo.
2. The task adds no timer, and pavilion is named for it.
3. `README.md` stays as it is.
4. The record's file joins the settled list, as the guide requires.
5. The empty-file rule, the 120 seconds, the sample sizes, and the check's output are Claude's.
6. The task spends one real run.
