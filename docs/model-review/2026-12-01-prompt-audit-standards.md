# Prompt audit: `plugins/standards`

I made these assumptions without asking:

- **Scope:** every agent, skill, and supporting prompt file under `plugins/standards/`. That is 8 agents and about 25 skills, counting the reference files inside each skill.
- **Target model:** Claude Opus 5.5 (`claude-opus-5-5`). It is the running model, and every agent pins it.
- **Skipped as outside the project:** `~/.claude/CLAUDE.md` and the cairn-cms docs register. Findings that touch them are flags only.
- **Non-Anthropic provider markers:** none.
- **Groups 3 and 4 don't apply.** The plugin defines no API tool descriptions and makes no API requests. The model-roster check found no retired model names.

## Summary

The plugin is mostly clean. Searches for pressure language, step-by-step thinking instructions, narration rules, hedges, and retired model names found almost nothing. Most prohibitions give their reasons, so they stay. The agents' "report every finding, coverage beats self-filtering" lines also stay, because they state a reason.

The real cruft is concentrated in two places:

- **`receiving-code-review`**, which is vendored from obra/superpowers. Its `NEVER` list and its all-caps gratitude ban are the clearest pressure language in the plugin. Its parenthetical "(explicit instruction-file violation)" refers to an instruction file this repo doesn't have.
- **`design-refinement`**, which still carries two passages explaining what an earlier process got wrong. The model needs the current method, not that history.

Three smaller findings: a "be aggressive" aside in `visual-fidelity`, a word cap in `brainstorming`, and a sentence in `log-issue` about a key that is no longer used.

| Group | Findings |
|---|---|
| 1a Pressure language | 3 |
| 1b Scaffolds replaced by API features | 0 |
| 1c Over-specification | 1 (low) |
| 1d Migration-relative wording | 2 |
| 1e Prohibition clusters | 1 (counted with 1a) |
| 1f Numeric output caps | 1 |
| 2 Brittle config | 3 |
| 3 Tool descriptions | not applicable |
| 4 Request config | not applicable |

## Findings, by confidence

### High

**H1. `skills/receiving-code-review/SKILL.md:29-32`**
- **Pattern:** 1a and 1e, a prohibition cluster in pressure language.
- **Evidence:** `**NEVER:**`, then `"You're absolutely right!" (explicit instruction-file violation)`, `"Great point!"`, and `"Let me implement that now"`.
- **Why obsolete:** Current models follow a plain instruction without all-caps pressure. Pressure tends to cause overcorrection, such as stiff or curt replies. The parenthetical points to a CLAUDE.md in the upstream repo; this repo has nothing like it. The `INSTEAD:` list that follows already says what to do.
- **Action:** Collapse the list into one line saying what to do. Keep "before verification", because it carries a reason.

**H2. `skills/receiving-code-review/SKILL.md:143-151`**
- **Pattern:** 1a, pressure language.
- **Evidence:** `❌ ANY gratitude expression`, and `If you catch yourself about to write "Thanks": DELETE IT.`
- **Why obsolete:** It is the same rule as H1, stated a second time with more force. The line at 149 already gives the reason ("The code itself shows you heard the feedback").
- **Action:** Delete the all-caps line and keep the line that gives the reason.

**H3. `skills/design-refinement/SKILL.md:93-95`**
- **Pattern:** 2, a history narrative.
- **Evidence:** "The shape this mode replaces failed its cold trial: live probes translated to axes and dispatched to builders with per-round gates — correctness ceremony on work whose whole point is cheap trial and error."
- **Why obsolete:** It describes a process that has been retired. The per-iteration contract that follows already says what to do. The sentence also contains an em dash.
- **Action:** Delete the sentence.

### Medium

**M1. `skills/visual-fidelity/SKILL.md:18-19`**
- **Pattern:** 1a, intensity language.
- **Evidence:** "(be aggressive about reviewing the original and matching all features and content)".
- **Why obsolete:** "Aggressive" is a push aimed at older models that under-delivered. The next sentence ("The original is the specification") and the capture step already set the bar. On current models, intensity words tend to widen scope.
- **Action:** Delete the parenthetical.

**M2. `skills/design-refinement/SKILL.md:105-107`**
- **Pattern:** 1d and 2, a history-relative reason.
- **Evidence:** "per-tweak diff review is exactly the ceremony the owner banned."
- **Why obsolete:** The rule leans on a past ruling instead of its actual reason. The real reason, cost against the size of the edit, is already in the same sentence.
- **Action:** Rewrite as a plain rule.

**M3. `skills/brainstorming/SKILL.md:100`**
- **Pattern:** 1f, a numeric output cap.
- **Evidence:** "Keep it under about 150 words."
- **Why obsolete:** Models count words poorly, and a number pulls the reply toward that length. The numbered list after it already limits each part to a sentence or two.
- **Caveat:** This skill is eval-backed (commit a3856e0, 2026-11-21). Rerun its eval before taking this hunk.
- **Action:** Replace the cap with a qualitative limit.

### Low (flags, not in the diff)

- **L1. `skills/log-issue/SKILL.md:36`** (1d). "A leftover `default_priority` key is ignored. Leave it in place." This was added 2026-11-30 for a migration still under way. It will become cruft once no repo has the key. For now it stops the model from deleting the key, so keep it until then.
- **L2. `skills/elm-conventions/SKILL.md:32`** (1d). "Existing nested-model code migrates in its repo's refactor pass." This is migration-relative wording, and "pass" is the old process term. It still marks which code the rules apply to, so it is low confidence.
- **L3. `skills/visual-fidelity/SKILL.md:11-14`** (2). This is the "Born from production visual misses" origin story. It explains why the skill exists, and that reason justifies the fresh-context grading. Keep it.
- **L4. `skills/receiving-code-review/SKILL.md`, code blocks at 15-26, 47-50, 66-81, 104-114** (1c). These are pseudo-scripts that walk the model through steps. They are upstream's teaching shape. Rewriting them would turn a vendored file into a fork, so leave them unless the plugin decides to own the skill.
- **L5. `agents/go-architecture-reader.md`, the description and line 17** (2). They use "pass" vocabulary that the global CLAUDE.md now treats as an alias for a task. A model can still read them correctly, so this is low.

## Flags outside the diff

- **Vendored file.** H1 and H2 modify `receiving-code-review`. `THIRD-PARTY-NOTICES` lists it as verbatim from obra/superpowers `bb92a7774141`. Taking either hunk needs a matching "Modified:" line there. The diff includes that hunk.
- **A conflict with the user-level CLAUDE.md.** `skills/content-draft/SKILL.md:42-43` dispatches the critic with "`model: sonnet`, since it has no frontmatter pin". The global CLAUDE.md says "Opus for judgment", and a critic's read is judgment. Changing a model choice is a user policy decision, so this is not in the diff.
- **Em dashes.** `agents/visual-verifier.md` has them at lines 3, 15 and 40, and `design-refinement:94` has one (removed by H3). These are a style issue, not cruft.

## Proposed diff

None of these edits have been applied.

```diff
--- a/plugins/standards/skills/receiving-code-review/SKILL.md
+++ b/plugins/standards/skills/receiving-code-review/SKILL.md
@@ -27,9 +27,7 @@
 ## Forbidden Responses
 
-**NEVER:**
-- "You're absolutely right!" (explicit instruction-file violation)
-- "Great point!" / "Excellent feedback!" (performative)
-- "Let me implement that now" (before verification)
+Answer correct feedback with the fix itself, not praise or thanks, and
+don't promise to implement anything before you have verified it.
 
 **INSTEAD:**
 - Restate the technical requirement
```

```diff
--- a/plugins/standards/skills/receiving-code-review/SKILL.md
+++ b/plugins/standards/skills/receiving-code-review/SKILL.md
@@ -147,8 +147,6 @@
 
 **Why no thanks:** Actions speak. Just fix it. The code itself shows you heard the feedback.
 
-**If you catch yourself about to write "Thanks":** DELETE IT. State the fix instead.
-
 ## Gracefully Correcting Your Pushback
```

```diff
--- a/THIRD-PARTY-NOTICES
+++ b/THIRD-PARTY-NOTICES
@@ (receiving-code-review entry)
+  Modified: the forbidden-responses list and the gratitude rule are restated
+  as plain instructions.
```

```diff
--- a/plugins/standards/skills/design-refinement/SKILL.md
+++ b/plugins/standards/skills/design-refinement/SKILL.md
@@ -91,8 +91,4 @@
 ## The exploratory arc
 
-The shape this mode replaces failed its cold trial: live probes translated to axes and
-dispatched to builders with per-round gates — correctness ceremony on work whose whole
-point is cheap trial and error.
-
 Opening the arc, the directing context bootstraps the review surface itself — the owner
```

```diff
--- a/plugins/standards/skills/design-refinement/SKILL.md
+++ b/plugins/standards/skills/design-refinement/SKILL.md
@@ -103,6 +103,6 @@
 1. The directing context edits directly against the running dev server. No builder
    dispatches for iteration edits: a dispatch costs pre-extraction plus round-trip latency
-   exceeding the edit itself, and per-tweak diff review is exactly the ceremony the owner
-   banned.
+   exceeding the edit itself, and no iteration edit gets a per-tweak diff review.
 2. Direct editing does not suspend the axis rule, and the iteration unit is the round, not
```

```diff
--- a/plugins/standards/skills/visual-fidelity/SKILL.md
+++ b/plugins/standards/skills/visual-fidelity/SKILL.md
@@ -17,6 +17,5 @@
 
-1. **The original manifest is the backbone** (be aggressive about reviewing the
-   original and matching all features and content). The original is the
+1. **The original manifest is the backbone.** The original is the
    specification. Before any plan, capture every page (full-page, at the project's standard widths) and
```

```diff
--- a/plugins/standards/skills/brainstorming/SKILL.md
+++ b/plugins/standards/skills/brainstorming/SKILL.md
@@ -98,5 +98,5 @@
 ## Your first message
 
-Keep it under about 150 words.
+Keep it short: a few sentences and the one question.
 
 1. Name what you read, in one sentence. If the folder holds nothing about the request, say that
```

All six content hunks are line edits to skill prose, and none touches code. The two `receiving-code-review` hunks and the `THIRD-PARTY-NOTICES` hunk need to land together. The `brainstorming` hunk should wait for that skill's eval to pass with the change.
