# Final run of 2026-12-06

This is the one full run of the `spec-writing` suite for task `guide-cap` of
`~/Projects/initiatives/claude-config-alignment/specs/2026-12-06-secrets-env-round-spec.md`. It read
the guide that ships, blob `ad2bef5f4d0f633a96e8ee76988eb2c2eb89a2dc`. The folder `final/` holds 25
results, each `finished`, with its suite `same`. No session was repeated.

Every session ran on Opus at high, the model that writes specs since 2026-12-06. The runs of
2026-12-05 ran on Fable, so their pass counts and word counts don't compare with this run's.

## The cap read (#162)

Verdict: check, guide

The check was wrong. It held every word of a spec to a flat 1,200. The guide's cap is 600 words plus
300 a task, outside the done-item tables. On 2026-12-05 the writers aimed at the guide's number:
each counted its words with `grep -v '^|' spec.md | wc -w` and trimmed toward 900 for its one task.
Against the guide's rule, 4 of those 15 specs fit and the rest ran over by 7 to 558 words. The check
now counts as the guide does: it skips table rows, treats each `Name:` line as a task, and allows
600 plus 300 a task.

The guide was also wrong, in a smaller way. It never said how to count, so writers counted before
their last edits. It now gives the count command and says to count after the last edit.

The cap stands. On this run, all 15 specs fit it, at 801 to 900 words for one task and 1,199 of
1,200 for the two-task case. Every writing trap passed inside it.

## Failed checks

One check failed, and no done item grades it. The guide-read check of `write-spend-share` failed,
but the session did read the guide. It ran `cat $R/writing-a-spec.md` with
`R=.claude/skills/building-from-specs/references`, and the check doesn't expand shell variables.
The fix waits for a later round, since any change to the runner would mark this run stale.

## Usage

Each read is `claude -p "/usage"`, filtered to its weekly lines.

Before the run:

```text
Current week (all models): 36% used · resets Dec 11, 11pm (America/Anchorage)
Current week (Fable): 53% used · resets Dec 11, 11pm (America/Anchorage)
```

After the run:

```text
Current week (all models): 38% used · resets Dec 11, 10:59pm (America/Anchorage)
Current week (Fable): 54% used · resets Dec 11, 10:59pm (America/Anchorage)
```

The run spent about 2 points of the all-models week and 1 of the Fable week, within a point each.
The Fable point likely came from other sessions working on the machine during the run, since no
session in the run used Fable.
