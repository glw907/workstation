# Bring the unattended guards in line with /loop and /goal

## Brief

The guards doc tells an unattended session to arm a `/loop` with no interval as its backstop wake-up.
Since Claude Code 2.1.319, that kind of loop ends for good the first time a turn finishes without
scheduling the next one, so the backstop can vanish without a trace. The same doc also describes
`/goal` as ending only when its condition clears, which is no longer the whole story. Approving this
design starts one task that edits `claude/.claude/docs/unattended-work-guards.md` and ends in a pull request.

## Gap

`unattended-work-guards.md:103-105` says a working session "arms a scheduled wake-up as well: `/loop`
with no interval (dynamic pacing)", with "a 1200 to 1800 second fallback" as the backstop. Line 152
lists "the `/loop` wake-up" among the guards to re-arm after a restart. Nothing in the doc says the
self-paced loop depends on Claude calling for the next tick each turn. A turn that forgets ends the
loop, and nothing wakes the session: the failure the guard exists to stop.

Lines 125 and 127 say the `/goal` evaluator runs "at each end of turn" and that a condition must name
every legitimate end "or the goal never clears". The `/goal` page now documents two more ends and
one skipped evaluation. A session reading the doc today would expect neither.

`building-from-specs/SKILL.md:105` already arms a fixed `/loop 15m` for chain ticks, so the skill
doesn't have this problem. Only the guards doc does.

## Evidence

- Changelog 2.1.319: "Changed self-paced `/loop` to end when a turn finishes without rescheduling,
  instead of scheduling a fallback wakeup; set `CLAUDE_CODE_LOOP_KEEPALIVE=1` to keep the old
  behavior" (<https://code.claude.com/docs/en/changelog>). The env-vars page narrows the variable to
  "one extra iteration of an interactive self-paced `/loop`"
  (<https://code.claude.com/docs/en/env-vars>), so it does not restore a standing backstop.
- The `/goal` page (<https://code.claude.com/docs/en/goal>):
  - "If a subagent or a background shell command is still running when a turn ends, Claude Code
    skips the evaluation for that turn."
  - "**Impossible**: the evaluator judged that the condition can never be satisfied. Claude Code
    clears the goal and records a failed entry in the transcript along with the reason."
  - "If Claude keeps answering the evaluator without making progress (no tool use for several turns
    in a row), Claude Code stops the loop, prints a warning, and returns control to you with the
    goal still set."

## Proposed change

1. In lines 103-105, replace "`/loop` with no interval (dynamic pacing)" with a fixed interval in the
   same band, `/loop 25m <tick prompt>`. A fixed interval fires whether or not a turn reschedules.
   Keep the rest of the paragraph.
2. Replace the two `/goal` bullets at lines 125 and 127 with one bullet. The new bullet says that a small fast model checks the
   condition at each end of turn with no background work running. It adds that a goal also ends when
   that model judges it impossible, and that it stops with the goal still set after several turns
   with no tool use. Keep the advice that a condition names every legitimate end, such as a quiet
   month.

No new variable, hook, or script. The watcher in `building-from-specs/references/watcher.md` already
catches a stalled session, so the stall case needs no new guard.

## Audit findings taken

None. Neither audit read `docs/`.
