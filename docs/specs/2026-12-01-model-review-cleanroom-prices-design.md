# Update cleanroom's price table to the current models

## Brief

`cleanroom` keeps a copy of Claude prices to enforce a session's dollar cap. The copy was taken
on 2026-10-06 and has no rows for Fable 5.2 or Sonnet 5.5, so it prices them as older models. A
Fable 5.2 session costs 25 percent more on paper than it does, and a Sonnet 5.5 session's cache reads
cost double. Caps trip early, never late, so nothing has overspent. This design adds the two rows.
Approving it starts one task with a pull request.

## Gap

`bin/.local/bin/cleanroom:58-73` prices by the longest model-id prefix that matches:

| Model | Row it falls to | Its price (input, output, cache read) | Current price |
| --- | --- | --- | --- |
| `claude-fable-5-2` | `claude-fable-5` | $10, $50, $0.25 | $8, $40, $0.20 |
| `claude-sonnet-5-5` | `claude-sonnet-5` | $2, $10, $0.20 | $2, $10, $0.10 |
| `claude-fable-5` (Fable 5) | `claude-fable-5` | $10, $50, $0.25 | $10, $50, $1 |
| `claude-haiku-5-5`, prompt over 100,000 tokens | `claude-haiku-5` | $0.10, $0.50, $0.01 | $0.50, $2.50, $0.05 |

The last two count low, but only for models that cleanroom has no reason to run. The 2026-11
pricing-record design fixed the workstation's main price table in
`claude/.claude/docs/fable-post-cutoff-system.md`, which matches the pricing page today. It didn't
cover this copy.

## Evidence

The pricing page (<https://platform.claude.com/docs/en/about-claude/pricing>):

- "Claude Fable 5.2 | $8 / MTok | $10 / MTok | $16 / MTok | $0.20 / MTok | $40 / MTok"
- "Claude Sonnet 5.5 | $2 / MTok | $2.50 / MTok | $4 / MTok | $0.10 / MTok | $10 / MTok"
- "Claude Fable 5 | $10 / MTok | $12.50 / MTok | $20 / MTok | $1 / MTok | $50 / MTok"
- "Claude Haiku 5.5 (for prompts over 100,000 tokens) | $0.50 / MTok | $0.625 / MTok | $1 / MTok |
  $0.05 / MTok | $2.50 / MTok"

## Proposed change

1. Add `"claude-fable-5-2": (8.0, 40.0, 0.20)` and `"claude-sonnet-5-5": (2.0, 10.0, 0.10)`.
2. Change the comment's source to the pricing page and its date to the day of the edit. Add one line
   saying that Fable 5 and long Haiku prompts are priced low, and that cleanroom doesn't run them.
3. Keep `DEAREST`, the price for a model id no row matches, on the `claude-fable-5` row. Its $10 input and $50 output are still the dearest.
4. Add one case to `tests/test_cleanroom.py` that prices `claude-fable-5-2` and `claude-sonnet-5-5`
   at the new rows, then run the gate.

No tiered Haiku pricing and no Fable 5 row: neither model runs in cleanroom, and each would add code
for a case that doesn't occur.

## Audit findings taken

None. The audits don't read scripts.
