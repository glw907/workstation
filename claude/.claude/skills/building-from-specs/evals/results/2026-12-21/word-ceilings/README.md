# The final run did not start

This folder holds the one attempt at the full `spec-writing` suite for task `word-ceilings` of
`~/Projects/initiatives/claude-config-alignment/specs/2026-12-21-chains-streamline-spec.md`, made on
2026-12-22 on `thinkpad-x1` at commit `b3899b0f`. No case ran, so no case ran twice, and there are no
results to compare with the run of 2026-12-06.

The runner first proves its sandbox with a probe session, and that session exited in half a second.
`final/probe.json` is its record. The runner drops the session's error text. A session started by
hand with the same sandbox settings printed it:

```text
Error: sandbox required but unavailable: sandbox is enabled but dependencies are missing: socat not installed
```

The Dakota laptop round dropped `socat` from the Brewfile because no script was seen to call it
(`docs/research/2026-12-14-dakota-laptop.md`). Claude Code's sandbox needs it, and this suite is
the caller that search missed.

To finish, install `socat` and restore its line in `bluefin/Brewfile` in a separate change. Then run the
suite with `--out` set to `final/` here, and rewrite this file with the results. The runner's guide
check changed once after this attempt, in how it reads a comment beside an assignment.

## Usage

Each read is `claude -p "/usage"`, filtered to its weekly lines.

Before the attempt:

```text
Current week (all models): 52% used · day 4 of 7 · resets Dec 25, 11pm (America/Anchorage)
Current week (Fable): 12% used · resets Dec 25, 11pm (America/Anchorage)
```

After the attempt:

```text
Current week (all models): 52% used · day 4 of 7 · resets Dec 25, 11pm (America/Anchorage)
Current week (Fable): 12% used · resets Dec 25, 11pm (America/Anchorage)
```
