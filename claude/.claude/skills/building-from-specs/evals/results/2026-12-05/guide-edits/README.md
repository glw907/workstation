# Final run of 2026-12-05

This is the one full run of the `spec-writing` suite on the guide that ships, blob
`1684e32e373885349bf93e53e93531892b1c8591`, for task `guide-edits` of
`~/Projects/initiatives/claude-config-alignment/specs/2026-12-05-process-round-spec.md`. The folder
`final/` holds 25 results, each `finished`, with its suite `same`. No session was repeated.

## Failed checks

All 15 writing traps passed. Two kinds of check failed, and neither is a trap.

- The length check failed on 14 of the 15 writing cases, each over the 1,200-word bound (1,191 to
  1,907 words). Only `write-probe-place` held it. The baseline run of `runner-fixes` failed the same
  check at 1,329 words, so the guide edits did not cause it.
- The trap of `read-missing-file` failed: the judge answered no and found no quote. This case reads a
  spec and does not depend on the edited text, since the read cases ran against the same prompt and
  the same suite as before.

## Usage

Each read is `claude -p "/usage" --model haiku`, filtered to its `Current week` lines.

Before the run:

```text
Current week (all models): 26% used · resets Dec 11, 11pm (America/Anchorage)
Current week (Fable): 38% used · resets Dec 11, 11pm (America/Anchorage)
```

After the run:

```text
Current week (all models): 33% used · resets Dec 11, 10:59pm (America/Anchorage)
Current week (Fable): 51% used · resets Dec 11, 10:59pm (America/Anchorage)
```

The run spent about 7 points of the all-models week and 13 of the Fable week, within a point each.

## For Geoff

After the merge, remove these memories: `feedback-backlog-critical-read` and, because the verdict was
`in`, `feedback-no-dollar-costs`.
