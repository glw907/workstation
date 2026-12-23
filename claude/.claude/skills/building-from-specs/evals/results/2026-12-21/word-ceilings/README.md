# The final spec-writing run

This folder holds the full `spec-writing` suite for task `word-ceilings` of
`~/Projects/initiatives/claude-config-alignment/specs/2026-12-21-chains-streamline-spec.md`. It ran on
2026-12-22 on `thinkpad-x1` at commit `1c71eb21`, on Opus at high effort with four sessions at once, and took
about 20 minutes. All 25 cases passed every check on their first run, so no case ran twice.

`final/` holds one evidence file and one spec or report per case. `final/probe.json` records the sandbox
probe, which refused a write outside the project. To print the table:

```bash
python3 -I claude/.claude/skills/building-from-specs/evals/run_evals.py --require-pass \
  --summary claude/.claude/skills/building-from-specs/evals/results/2026-12-21/word-ceilings/final
```

An attempt earlier that day, at `b3899b0f`, ran no case. The sandbox needs `socat`, which was not
installed. It went back into `bluefin/Brewfile` in `62f526c4`.

## Usage

Each read is `claude -p "/usage"`, filtered to its weekly lines. Other sessions were open during the run, so
the rise of one point is the most the suite can account for, to the nearest point.

Before the run:

```text
Current week (all models): 55% used · day 4 of 7 · resets Dec 25, 11pm (America/Anchorage)
Current week (Fable): 12% used · resets Dec 25, 11pm (America/Anchorage)
```

After the run:

```text
Current week (all models): 56% used · day 4 of 7 · resets Dec 25, 11pm (America/Anchorage)
Current week (Fable): 13% used · resets Dec 25, 11pm (America/Anchorage)
```
