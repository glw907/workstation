# The merge script starts the reviewer a merge rests on

## Status

Accepted

## Context

Geoff ruled on 2026-12-27 that he approves a merge "Only where the build has substantially deviated from the
spec." Something has to judge deviation, and the merge rests on that judgment. Until now the merge script read
a score from the pull request body, which the builder writes. The denials log holds two attempts by a builder
to edit that score.

## Decision

`claude-show-merge` starts the reviewer itself with `claude -p`, a JSON schema, and read-only tools. It writes
the verdict under `~/.local/state/claude-show-merge/`, in a file named by repo, number, and full head commit,
and it merges only on a verdict file for the exact commit it merges.

Passed over:

- The builder's reviewer judges deviation. The builder briefs it and holds the verdict.
- The chain session dispatches the reviewer with the Agent tool. The verdict passes through that session's
  hands. This stays the fallback if `claude -p` stops working.

## Consequences

A merge costs one headless review for each head commit, about 16 seconds on a small diff. A review that fails
or returns nothing readable never merges, and the script retries it on the next tick, three times for a commit.
A task session runs as the same user, so three guards keep it out of the verdict folder, and none is a wall.
The score in the pull request body stays as a report.
