# Fix five stale facts in an agent and two docs

## Brief

One agent and two workstation docs state things that stopped being true in November. `site-implementer`
still tells a Sonnet subagent that sites are built in passes and names a docs branch the
`site-pass` skill renamed. `claude-tooling.md` gives a wrong reason for one rule and calls two
tracked settings untracked. The guards doc lists two hook registrations that don't exist. No rule
changes, only the facts under them. Approving this design starts one task with a pull request.

## Gap

| File and line | What it says | What is true |
| --- | --- | --- |
| `claude/.claude/agents/site-implementer.md:16` | "sites built in numbered passes" | Sites are built from approved specs, one task per pull request (`building-from-specs`). |
| `claude/.claude/agents/site-implementer.md:68-70` | Branch `site-docs/<site>-<pass>`, merged "before the site pass closes" | `site-pass/SKILL.md:89-90` names `site-docs/<site>-<task>`, merged "before the site task's pull request is marked ready". |
| `claude/.claude/docs/claude-tooling.md:51` | No saved `advisorModel` because "the main model there is already `fable`" | `settings.json:10` is `"model": "opus"`. The rule holds for a different reason. |
| `claude/.claude/docs/claude-tooling.md:65-67, 70-71` | `/effort` writes to an untracked file; `model` and `modelSettings` keep their live values | Commit `29dd97a2` (2026-11-13) tracks both. A saved `/effort` shows as `verify` drift, and the next `apply` reverts it. |
| `claude/.claude/docs/unattended-work-guards.md:39-40` | `claude-awake-touch` runs on `SubagentStart` and `SubagentStop` | `settings.json` registers it only on `PreToolUse` and `UserPromptSubmit`. |

The first two matter most. `site-implementer` runs on Sonnet in a site task, and it follows the branch
name it is given.

## Evidence

- Advisor page: the pairing table row "Opus 5 or Opus 5.5 | Fable, Opus 5 or later", and "Subagents
  inherit the configured advisor" (<https://code.claude.com/docs/en/advisor>). A saved
  `advisorModel` would attach Fable to every Opus session and every subagent under it.
- Settings reference: "when you save `low`, `medium`, `high`, or `xhigh` as your default with
  `/effort` or the `/model` picker's effort slider, Claude Code writes that level here"
  (<https://code.claude.com/docs/en/settings-reference>).
- Hooks page: "When a subagent calls a tool, tool events such as `PreToolUse` and `PostToolUse` fire
  the same configured hooks as in the main conversation" (<https://code.claude.com/docs/en/hooks>).
  The lease stays fresh through subagent work, so only the doc is wrong.

## Proposed change

1. `site-implementer.md:16`: "The site repos are SvelteKit/Cloudflare sites built from approved
   specs, one task per pull request."
2. `site-implementer.md:68-70`: use `site-docs/<site>-<task>` and "before the site task's pull
   request is marked ready".
3. `claude-tooling.md:51`: replace the clause with "an Opus main session accepts a Fable advisor, and
   subagents inherit it".
4. `claude-tooling.md:65-71`: drop the reset sentence and the names `model` and `modelSettings`.
   Say that a saved `/effort` is `verify` drift until the tracked file carries it.
5. `unattended-work-guards.md:40`: delete "`SubagentStart`, `SubagentStop`".

## Audit findings taken

Workstation audit findings 1 (the docs branch) and 3 (the passes wording). Finding 7, the incident
sentence in `google-sheets`, stays as the audit advised.
