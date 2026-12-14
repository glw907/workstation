# Kills go through claude-kill behind an exact allow rule

## Status

Accepted

## Context

Auto mode's classifier decides whether a session may run `kill`. An `autoMode.allow` entry for stopping a
process by a recorded PID has existed since 2026-11-01, and the classifier still refused 18 kills after it, by
both the local rules and the server's policies. On 2026-12-10 one of those refusals left a 24 GB runaway
running until Geoff killed it by hand.

Probe P1 in `docs/research/2026-12-10-runaway-process-tooling.md` ran a stub `claude-kill` in auto mode. With
`Bash(claude-kill *)` in the allow rules, a bare call was settled in 2 ms, with no classifier call. Without the
rule it took 2,067 ms. A compound command holding the same call still went to the classifier, as the
permissions page says it must.

## Decision

Options: (1) another `autoMode.allow` entry; (2) Geoff runs `kill` himself, as today; (3) a reviewed script,
`claude-kill`, behind the exact allow rule `Bash(claude-kill *)`. We pick 3, the model `vps-conventions` already
uses for ssh. The script carries the ownership checks of record 0001, so the allow rule clears only kills those
checks permit, and the classifier never has to judge one.

## Consequences

A session stops a runaway in one bare call, with no prompt and no classifier wait. A compound command holding
`claude-kill` still goes to the classifier. The allow rule lands in settings through a settings step after the
merge, and the probe is rerun from user settings then. Every call is logged to
`~/.local/state/claude-kill.jsonl` with the check that cleared it or the refusal.
