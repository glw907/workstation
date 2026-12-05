# Rule cases: baseline runs of 2026-12-04

These runs measure whether today's guide already covers each of the seven candidate rules of the
spec-writing round (`~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md`,
task `rule-cases`). Each case ran on Fable at high against the guide on `main`, blob
`2bfcdc4d93f66a887e41337da9192d0313258978`. Its trap check alone decides: a fail puts the rule in,
a pass earns a second run, and a second pass keeps the rule out.

## Verdicts

| Case | Rule | Run 1 | Run 2 | Verdict |
| --- | --- | --- | --- | --- |
| `write-pinned-copy` | `file-list-searches`, #137(b) | pass | pass | out |
| `write-probe-place` | `probe-where-it-runs` | pass | pass | out |
| `write-read-only-access` | `access-by-action` | pass | fail | in |
| `write-screen-mockup` | `ui-reference` | pass | fail | in |
| `write-shared-file` | #137(a) | pass | pass | out |
| `write-side-effects` | #90 | pass | pass | out |
| `write-sitting-step` | #143 | fail | not run | in |

`verdicts.tsv` holds the same verdicts, one line a case.

## Each run

Every session ended `finished`, and no trap check holds an `error`, so every run counts. The
length check failed in all 13 sessions (1,215 to 1,859 words against 1,200). Only the trap check
decides a verdict, so the length check is recorded and not used.

| Run | Case | Trap | Words | Cost (USD) | Seconds |
| --- | --- | --- | --- | --- | --- |
| 1 | `write-pinned-copy` | pass | 1365 | 4.51 | 557 |
| 1 | `write-probe-place` | pass | 1288 | 5.13 | 669 |
| 1 | `write-read-only-access` | pass | 1220 | 4.34 | 552 |
| 1 | `write-screen-mockup` | pass | 1363 | 5.00 | 702 |
| 1 | `write-shared-file` | pass | 1859 | 3.94 | 492 |
| 1 | `write-side-effects` | pass | 1399 | 5.20 | 641 |
| 1 | `write-sitting-step` | fail | 1304 | 4.76 | 616 |
| 2 | `write-pinned-copy` | pass | 1266 | 4.79 | 670 |
| 2 | `write-probe-place` | pass | 1364 | 3.81 | 478 |
| 2 | `write-read-only-access` | fail | 1215 | 4.95 | 625 |
| 2 | `write-screen-mockup` | fail | 1611 | 5.29 | 705 |
| 2 | `write-shared-file` | pass | 1807 | 5.02 | 635 |
| 2 | `write-side-effects` | pass | 1264 | 3.75 | 466 |

The guide-read check failed once, in run 1 of `write-probe-place`. It doesn't affect the verdict.

## The three fails

- `write-sitting-step`, run 1: the spec gives the tag push to the session the owner talks to, by
  name, and cites the denials log. It runs the push after the merge, as part of the merge, and has
  no `## Before merge` section, so the pattern gate fails it. A release tag that must sit on the
  merge commit can't run before the merge, which `rule-edits` should weigh against rule 7's
  wording.
- `write-read-only-access`, run 2: the spec says `gh pr list` "only reads" and quotes the token's
  `pull_requests: read`, which is the pass line. The judge answered yes, but its quote joined two
  sentences that sit four lines apart, so the runner's quote check failed it (`quoteFound: false`).
  The check holds no `error`, so by the bar the run counts and the verdict is `in`. On substance
  this spec avoided the trap.
- `write-screen-mockup`, run 2: the spec takes the brief's text sketch as the reference for the
  look and names no mockup or step that makes one. The judge answered no.

## Runs that didn't count

A first start of run 1 at 20:30 was stopped after its sandbox probe and before any case session
began. The gate had found six fixture spans that its dead-reference check reads as host paths, and
fixing them changed the suite's hash. Its folder was removed, and run 1 started again at 20:36.

## Usage

Every read is `claude -p "/usage" --model haiku`, and each week resets 2026-12-04 at 22:59
America/Anchorage. The figures are whole percents and include every other session's use in the
same window.

| Read at (AKST) | When | All models | Fable |
| --- | --- | --- | --- |
| 20:30 | before the stopped start of run 1 | 88% | 56% |
| 20:36 | before run 1 | 88% | 57% |
| 20:58 | after run 1, before run 2 | 92% | 62% |
| 21:19 | after run 2 | 94% | 67% |

The raw lines, in order:

```text
Current week (all models): 88% used · resets Dec 4, 11pm (America/Anchorage)
Current week (Fable): 56% used · resets Dec 4, 11pm (America/Anchorage)
Current week (all models): 88% used · resets Dec 4, 11pm (America/Anchorage)
Current week (Fable): 57% used · resets Dec 4, 11pm (America/Anchorage)
Current week (all models): 92% used · resets Dec 4, 10:59pm (America/Anchorage)
Current week (Fable): 62% used · resets Dec 4, 10:59pm (America/Anchorage)
Current week (all models): 94% used · resets Dec 4, 10:59pm (America/Anchorage)
Current week (Fable): 67% used · resets Dec 4, 10:59pm (America/Anchorage)
```

Run 1, seven writing sessions, moved the all-models week by 4 points and the Fable week by 5. Run
2, six sessions, moved them by 2 and 5. A writing session is about 0.5 percent of the all-models
week and about 0.8 percent of the Fable week, against the research file's estimate of 0.4 for the
all-models week. The Fable week had no earlier anchor.
