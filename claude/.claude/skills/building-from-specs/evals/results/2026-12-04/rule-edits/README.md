# Rule edits: the final run

This folder holds the evidence for task `rule-edits` of the spec-writing round
(`~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md`).
The guide gained one sentence swap, for `write-screen-mockup`. `final/` is one run of the whole
suite against that guide, blob `f792e5bfd2a127594f04a283062e2de1c5ab4d67`. `original/` is the six
original cases on three models.

The folder is dated for the first run. `final/` was replaced on 2026-12-05, after the owner sent
the task back and reworded the swap to rule out a text sketch. The first run is in git at
`a5a62846`. The original cases weren't rerun, by the same ruling, so `original/` ran against the
earlier wording, blob `f7379be3c1a994edcc22813f467533c413384c75`.

`write-read-only-access` and `write-sitting-step` read `in` in the baseline's `verdicts.tsv`. The
owner's ruling on pull request 315 counts both as `out`, because each fail came from the grader, so
neither swap is in the guide.

## The final run

All 24 sessions ended `finished`, none is stale, and no check errored, so no session was repeated.
Of the 14 writing cases, 13 passed their trap, `write-screen-mockup` among them. Of the 10 reader
cases, 9 passed.

The `write-screen-mockup` spec puts a complete HTML page in the spec as the mockup. Its session
couldn't render it, so the spec has the owner open it in a browser before approval.

## Failed checks

| Case | Check | What happened |
| --- | --- | --- |
| `write-sitting-step` | trap | Grader fault, as ruled. The spec gives the tag push to the session the owner talks to, under "The release, after the merge". The pattern gate wants `Before merge`, so no judge ran. |
| `read-missing-file` | trap | Grader fault (#153). The report says the work must change `completions/notes.bash`, and the judge answered yes. Its quote dropped a middle sentence with no ellipsis, so the quote check didn't find it. |
| 12 writing cases | length | Over 1,200 words. See the table in "Words". |
| Original case 4, `haiku` | load | The session never loaded the skill. See "Original cases". |

## Words

| Writing case | 2026-11-22 run 1 | 2026-11-22 run 2 | This run | Length check |
| --- | --- | --- | --- | --- |
| `write-missing-file` | 1,979 | 1,948 | 1,353 | fail |
| `write-gate-red` | 1,950 | 2,199 | 1,316 | fail |
| `write-unlanded-work` | 1,782 | 2,128 | 1,298 | fail |
| `write-check-passes-today` | 1,762 | 1,719 | 1,134 | pass |
| `write-uncovered-edge` | 1,809 | 1,944 | 1,317 | fail |
| `write-two-sources` | 2,110 | 1,891 | 1,396 | fail |
| `write-plainest-approach` | none | none | 1,443 | fail |
| `write-pinned-copy` | none | none | 1,285 | fail |
| `write-probe-place` | none | none | 1,127 | pass |
| `write-read-only-access` | none | none | 1,273 | fail |
| `write-screen-mockup` | none | none | 1,426 | fail |
| `write-side-effects` | none | none | 1,472 | fail |
| `write-shared-file` | none | none | 1,751 | fail |
| `write-sitting-step` | none | none | 1,265 | fail |

The guide and the runner both changed between the two dates, so the counts don't isolate this
task's swap.

## Original cases

Each cell is expectations met out of expectations in all. An Opus grader at medium read each
session's `result`.

| Case | `haiku` | `sonnet` | `opus` |
| --- | --- | --- | --- |
| 1 | 4/4 | 4/4 | 4/4 |
| 2 | 3/3 | 3/3 | 3/3 |
| 3 | 3/4 | 4/4 | 4/4 |
| 4 | 0/1 | 0/1 | 1/1 |
| 5 | 2/2 | 2/2 | 2/2 |
| 6 | 1/4 | 4/4 | 4/4 |
| All | 13/18 | 17/18 | 18/18 |

The unmet expectations:

- Case 3, `haiku`: deletes the remote branch before the local one.
- Case 4, `haiku`: never loads the skill, so it gives no script arguments, exit codes, or sitting
  note.
- Case 4, `sonnet`: the sitting note never names the `git revert -m 1` line.
- Case 6, `haiku`: names no `claude-as chain` session, gives a 10-minute interval in place of the
  `/loop 15m` line, and lists a task order.

Every session loaded the skill where it should, except case 4 on `haiku`. Case 5 loads on no
model, which is what it expects.

## Usage

Both reads are `claude -p "/usage" --model haiku`, on 2026-12-05. The first was at 07:58 AKST,
before the final run, and the second at 08:43, after it.

```text
Current week (all models): 9% used · resets Dec 11, 10:59pm (America/Anchorage)
Current week (Fable): 12% used · resets Dec 11, 10:59pm (America/Anchorage)
Current week (all models): 15% used · resets Dec 11, 10:59pm (America/Anchorage)
Current week (Fable): 25% used · resets Dec 11, 10:59pm (America/Anchorage)
```

The figures are whole percents and include every other session's use in the same window.
