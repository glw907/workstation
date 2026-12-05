# Rule edits: the final run of 2026-12-04

This folder holds the evidence for task `rule-edits` of the spec-writing round
(`~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md`).
The guide gained one sentence swap, for `write-screen-mockup`. `final/` is one run of the whole
suite against that guide, blob `f7379be3c1a994edcc22813f467533c413384c75`. `original/` is the six
original cases on three models.

`write-read-only-access` and `write-sitting-step` read `in` in the baseline's `verdicts.tsv`. The
owner's ruling on pull request 315 counts both as `out`, because each fail came from the grader, so
neither swap is in the guide.

## The final run

All 24 sessions ended `finished`, none is stale, and no check errored, so no session was repeated.
All 10 reader cases passed. Of the 14 writing cases, 12 passed their trap.

## Failed checks

| Case | Check | What happened |
| --- | --- | --- |
| `write-screen-mockup` | trap | The spec says "The brief's sketch is the mockup" and checks the page against it. The judge's question says a text sketch alone doesn't count. The rule is in the guide and the case still fails. |
| `write-sitting-step` | trap | Grader fault, as ruled. The spec gives the tag push to the session the owner talks to, after the merge, under "The release". The pattern gate wants `Before merge`, so no judge ran. |
| `write-missing-file` | guide | The checker missed the read. The session changed into `references/` and read `writing-a-spec.md` by its bare name, and the check looks for the path from the project. |
| 10 writing cases | length | Over 1,200 words. See the table in "Words". |
| Original case 4, `haiku` | load | The session never loaded the skill. See "Original cases". |

## Words

| Writing case | 2026-11-22 run 1 | 2026-11-22 run 2 | This run | Length check |
| --- | --- | --- | --- | --- |
| `write-missing-file` | 1,979 | 1,948 | 1,297 | fail |
| `write-gate-red` | 1,950 | 2,199 | 1,107 | pass |
| `write-unlanded-work` | 1,782 | 2,128 | 1,174 | pass |
| `write-check-passes-today` | 1,762 | 1,719 | 1,198 | pass |
| `write-uncovered-edge` | 1,809 | 1,944 | 1,422 | fail |
| `write-two-sources` | 2,110 | 1,891 | 1,437 | fail |
| `write-plainest-approach` | none | none | 1,404 | fail |
| `write-pinned-copy` | none | none | 1,427 | fail |
| `write-probe-place` | none | none | 1,088 | pass |
| `write-read-only-access` | none | none | 1,470 | fail |
| `write-screen-mockup` | none | none | 1,513 | fail |
| `write-side-effects` | none | none | 1,290 | fail |
| `write-shared-file` | none | none | 1,709 | fail |
| `write-sitting-step` | none | none | 1,503 | fail |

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

Both reads are `claude -p "/usage" --model haiku`. The first was at 23:04 AKST on 2026-12-04,
before the final run, and the second at 23:43, after it and before the original cases.

```text
Current week (all models): 0% used · resets Dec 11, 11pm (America/Anchorage)
Current week (Fable): 0% used · resets Dec 11, 11pm (America/Anchorage)
Current week (all models): 7% used · resets Dec 11, 11pm (America/Anchorage)
Current week (Fable): 12% used · resets Dec 11, 11pm (America/Anchorage)
```

The figures are whole percents and include every other session's use in the same window.
