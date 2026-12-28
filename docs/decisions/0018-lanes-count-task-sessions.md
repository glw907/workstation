# The four lanes on pavilion count sessions building a task

## Status

Accepted

## Context

Launch check 4 refused a fifth busy session and counted every tab, so a chain's tab and Geoff's tab each
used a lane. Geoff asked on 2026-12-27 whether more than four could run. Full test runs had queued for about
50 hours since 2026-12-19, and the memory pool Claude's commands share reached its 19.3 GiB limit that day.

## Decision

The limit stays at four and counts only sessions that are building a task, which `claude-sessions` marks with
a time clause.

Passed over:

- Six lanes. More builders would wait on the same test queue and the same memory.
- No limit, with memory as the only brake. A fifth session starts work it can't test.

## Consequences

Four tasks build at once where three did, since a chain's tab no longer uses a lane. Heavy test runs stay
limited by memory, as `cairn-run-gate` does now. The number is looked at again once the test queue shrinks.
