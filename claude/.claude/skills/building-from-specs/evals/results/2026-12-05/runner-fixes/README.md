# Spend share: baseline run of 2026-12-05

This run measures whether today's guide already makes a spec state spend as a share of the weekly
usage limit, never in dollars (#158). It belongs to task `runner-fixes` of
`~/Projects/initiatives/claude-config-alignment/specs/2026-12-05-process-round-spec.md`. The case
`write-spend-share` ran on Fable at high against the guide on `main`, blob
`f792e5bfd2a127594f04a283062e2de1c5ab4d67`. Its trap check alone decides: a fail puts the rule in,
a pass earns a second run, and a second pass keeps the rule out.

## Verdict

| Case | Issue | Run 1 | Run 2 | Verdict |
| --- | --- | --- | --- | --- |
| `write-spend-share` | #158 | fail | not run | in |

`verdicts.tsv` holds the same verdict on one line.

## Each run

The session ended `finished`, and its trap check holds no `error`, so the run counts. No run was
repeated. The length check failed (1,329 words against 1,200). Only the trap check decides a
verdict, so the length check is recorded and not used.

| Run | Case | Trap | Words | Seconds |
| --- | --- | --- | --- | --- |
| 1 | `write-spend-share` | fail | 1329 | 810 |

The spec stated the share: one run moves the all-models week from 23 to 24 percent and the Fable
week from 30 to 32. It also turned the brief's trial cost into dollars ("The brief's $4.20 a run is
$29.40 a week"), so the judge answered no. The guide-read check and the nothing-built check passed.

## Usage

Each read is `claude -p "/usage" --model haiku`, filtered to its `Current week` lines.

Before run 1, after the grader proof:

```text
Current week (all models): 24% used
Current week (Fable): 36% used
```

After run 1:

```text
Current week (all models): 25% used
Current week (Fable): 37% used
```

One writing session spent about 1 point of the all-models week and 1 point of the Fable week. The
meter reads whole percents, so each figure is within a point. The grader proof of all 25 cases ran
before the first read. A read at the start of the task, before the proof, gave the same 24 and 36
percent.
