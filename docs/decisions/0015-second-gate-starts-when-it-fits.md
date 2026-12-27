# A second gate starts when its own past peaks say it fits

## Status

Accepted

## Context

Gates waited 78 hours in 14 days on a lock that let one run at a time, and most pairs fit in memory.

## Decision

`cairn-run-gate` keeps two slots as kernel locks. The first is always open to a gate. The second opens when both
gates' expected peaks fit. An expected peak is read from that repo and command's own recent runs.

- One at a time, the plainest option, costs the 78 hours.
- A size marked by hand in each repo goes stale and names repos.
- Agents that agree by message leave the rule to judgment and cost a turn for each message.

## Consequences

A gate with fewer than three recorded runs has no pair. A crashed gate frees its slot, because the kernel drops
its lock. A gate can now fail because of its neighbour, so an overlapped failure says so.
