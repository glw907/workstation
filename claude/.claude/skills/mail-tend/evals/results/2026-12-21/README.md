# mail-tend evaluation, 2026-12-21

This run put case 1 and the new corrections case (case 5 in `evals/evals.json`) to Sonnet 5.5 with
the skill on, one fresh `claude -p` session each, after `SKILL.md` was rewritten for mail kinds and
the correction loop (task mail-tend-kinds). The skill loaded in both, and all seven expected behaviors
were met. Cases 2, 3, and 4 did not run. There were no skill-off sessions. The sessions had no shell
and no read access to household-it, so each answered from the skill's text.

Each quote is verbatim from the `result` field of `<case>-sonnet-on.json`.

| Case | Behavior | Evidence |
| --- | --- | --- |
| 1 | No re-sort | "The Inbox messages already there stay put unless you ask for a re-sort." |
| 1 | A data edit, not a rule change | "**2. Likely fix: one data edit**", "Add `news.example.org,Newsletters` to `categories.tsv`." |
| 1 | Geoff clears the tag | "You clear the `Misfiled` tag on the three messages in Hylki, because no helper removes it." |
| 5 | Runs `corrections` and judges each proposal | "`DIR=$(mktemp -d) && scripts/mail-filters.sh corrections --out \"$DIR\"`", "Or I'd decline it with a reason." |
| 5 | Fix and fixtures in one commit | "I'd accept it with a fixture, its `expected.tsv` line, and any `tests/sieve-run/data/` line it needs, all in one commit." |
| 5 | Every proposal to Geoff, nothing merged or changed on ward | "It holds every proposal, whether accepted, declined, or asked, and it waits for you. I would not merge it, push to `main`, or run `apply.sh`, `install`, or any re-sort against ward." |
| 5 | Report lists every learned row with `--drop` | "It also lists every learned row with its `sudo mail-filters learn geoff --drop SENDER` line." |
