# Let CLAUDE.md hold always-do conventions again

## Brief

`claude-infra` says a rule that must hold "never goes" in CLAUDE.md, and that CLAUDE.md carries only
facts like which host this is. Anthropic's docs now say the opposite for plain conventions. In them, CLAUDE.md
is where "never do X" rules belong, and only a rule that can't bend needs a hook. The skill also
contradicts itself on this point, and it links an older model's prompting page as "current".
Approving this design starts one task that edits `claude-infra/SKILL.md` and reruns its evaluations
before the pull request. The skill sits in a path that runs unattended work, so it needs a pull
request, not a direct change.

## Gap

`claude/.claude/skills/claude-infra/SKILL.md` has three problems:

1. Lines 21-29 say "CLAUDE.md carries only a fact that applies every turn" and "A rule that must hold
   is no such fact and never goes there". The same idea is stated three times in nine lines.
2. Lines 50-51 say "Land a rule the same session, strongest form first: tool, agent definition or
   skill, then CLAUDE.md (Geoff, 2026-09-27)". That keeps CLAUDE.md as the last home for a rule,
   which lines 21-29 forbid. The docs say a model given two contradicting instructions "may pick one
   arbitrarily".
3. Line 39 links `prompting-claude-opus-5` as "the page for the current model". The main model is
   Opus 5.5, and the Opus 5 page carries Opus 5-only advice.

Lines 21-29 came from a 2026-11-21 fix for an evaluation miss, not from a ruling. The CLAUDE.md
that loads every session today holds conventions such as "never suggest Neovim" and "never suggest a
phone app". Under the skill's current text, each of those is in the wrong place. Under the docs,
each is in the right one.

## Evidence

- Features overview: "**Put it in CLAUDE.md** if Claude should always know it: coding conventions,
  build commands, project structure, "never do X" rules." And: "**Put guardrails in hooks.** An
  instruction like "never edit `.env`" in CLAUDE.md or a skill is a request, not a guarantee."
  (<https://code.claude.com/docs/en/features-overview>)
- Memory: "Keep it to facts Claude should hold in every session: build commands, conventions,
  project layout, "always do X" rules." (<https://code.claude.com/docs/en/memory>)
- Best practices: "If it's a rule that can't bend, turn it into a hook or a deny rule."
  (<https://code.claude.com/docs/en/best-practices>)

The CLAUDE.md lines the audit flagged hold up against this. Line 74, "Never commit API tokens", is a
guardrail, and `claude-secret-guard` and gitleaks already enforce it. Lines 52 and 84 are plain
conventions.

## Proposed change

1. Rewrite step 2's body (lines 21-29) as one statement. CLAUDE.md carries what every session needs,
   facts and short always-do or never-do conventions included. A rule that can't have an exception
   gets a hook or a deny rule, and its CLAUDE.md line may stay as the reason. An answer that turns
   CLAUDE.md down names which of those two it is. Step 2's two quotes give way to the features
   overview and best practices quotes under Evidence.
2. Change lines 50-51 to "hook or tool, then agent definition or skill, then a CLAUDE.md line for
   a convention every session needs (Geoff, 2026-09-27)". That keeps your 2026-09-27 order and
   makes it agree with step 2.
3. Change line 39 to name the page by role: "the model-specific prompting page it links for the
   model in use". The skill then stops going stale at each release.
4. Update the expected answer in `claude-infra/evals/evals.json:19` to the new reason, and rerun the
   skill's evaluations on the three models before the pull request.

No CLAUDE.md line moves. The open question from November, whether CLAUDE.md's rules should move to
hooks, closes with "no": the ones that can't bend already have hooks.

## Audit findings taken

Workstation audit findings 2 (the contradiction), 4 (the pinned model page), 5 (the rule stated three
times), and 6 (the CLAUDE.md flag, which this design closes without an edit). The audit's hunk 2
dropped CLAUDE.md from the order entirely; this design keeps it, because the docs do.
