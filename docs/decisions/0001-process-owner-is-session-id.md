# A process's owner is its session id

## Status

Accepted

## Context

On 2026-12-10 a cairn-cms session started `shipped-source.mjs --check` outside `cairn-run-gate`, and the process
reached 24 GB in 57 seconds. Auto mode refused the session's `kill`, and Geoff had to run `kill -9` himself.
A session needs a way to stop a process it started, and the tool that does it has to tell that process apart
from everything else on the machine.

The plainest way to find a process's owner is its parent chain. A backgrounded process is reparented to
`systemd --user`, so the chain breaks exactly when a runaway needs stopping (probe P2 in
`docs/research/2026-12-10-runaway-process-tooling.md`). The same probe showed that such a process keeps its
session's `CLAUDE_CODE_SESSION_ID` in `/proc/<pid>/environ` and stays in its terminal tab's
`ptyxis-spawn-*.scope`.

## Decision

A process belongs to the Claude session whose `CLAUDE_CODE_SESSION_ID` sits in its `/proc/<pid>/environ`.
`claude-kill` compares that id with the one in the caller's Bash shell, the nearest ancestor that a Claude
process started. It never reads its own environment, so a `CLAUDE_CODE_SESSION_ID=x claude-kill` prefix can't
spoof the caller.

The check covers the target's whole tree. Any Claude process or `run-*.scope` process in the tree refuses the
call. A tree the caller doesn't own clears only when every process in it sits in the caller's tab and the tree
sums more than 8 GiB of `VmRSS` plus `VmSwap`.

## Consequences

A subagent shares its parent's session id, so it can stop what its parent started. A process that clears its
environment loses its owner and can be stopped only under the 8 GiB rule. The tests feed a fixture process table
to the decision function, and the command always reads `/proc`.
