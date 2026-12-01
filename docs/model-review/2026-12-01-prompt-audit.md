# Prompt audit: Claude Code configuration for `~/.dotfiles`

## Assumptions (Step 0)

- **Scope.** This covers every instruction file that loads into a session in this project, as the request lists them. There is no CLAUDE.md, CLAUDE.local.md or AGENTS.md in the project root, its ancestors or its nested directories. There is no managed policy (`/etc/claude-code/` is absent), no `commands/` directory, and no import line in any file I audited.
- **Everything is user-level.** `~/.claude/CLAUDE.md`, `agents/`, `rules/`, `output-styles/` and every authored skill are Stow links into `claude/.claude/` in this repo. That puts them inside the project, so each one gets its edit. **Every hunk below changes a file under `~/.claude`, so it affects all projects.**
- **Target model.** The target is Claude Opus 5.5. `site-implementer` pins `model: sonnet`, so I audited it against Sonnet 5.5.
- **Not read or not audited:**
  - settings files, `.mcp.json`, `~/.claude.json`, and memory.
  - Skill reference files other than SKILL.md.
  - The claude.ai-synced `anthropic-skills` set under `~/.claude/skills/synced/`, which this repo doesn't own.
  - Another session's worktree under `.claude/worktrees/`.
- **No provider markers and no request-building code.** Groups 3 and 4 don't apply.
- **Report only.** The request didn't ask me to apply anything, so no file has changed.

## Inventory (Step 1)

| Kind | Files |
|---|---|
| Global instructions | `claude/.claude/CLAUDE.md` (loads as `~/.claude/CLAUDE.md`) |
| Rules | `rules/cairn-family-ui.md`, `go.md`, `vale.md` |
| Agents | `cairn-register-editor.md`, `prose-voice-reviewer.md`, `site-implementer.md` |
| Output style | `output-styles/writing-voice.md` |
| User skills (17) | bluefin-admin, building-from-specs, cairn-pass, claude-infra, engine-consult, google-sheets, log-project, mail-tend, maintenance-mode, proton-pass, register-check, retire-project, runbook, site-pass, survey, vps-conventions, writing-voice |
| Project skill | `.claude/skills/dotfiles-pass/SKILL.md` |
| Plugins (report only) | standards@glw907-standards, tui-design 1.8.1, frontend-design 1.1.1 |

## Highlights

The configuration is in good shape for Opus 5.5:
- No capital-letter pressure language, no thinking scaffolds, and no retired model IDs.
- Every path and command I checked exists.

The real problems are contradictions left behind after the workflow moved from "passes" to specs and tasks, and after `claude-infra` changed its mind about what CLAUDE.md may hold:
- `site-implementer` still tells a Sonnet subagent to merge docs "before the site pass closes". `site-pass` now ties that merge to the task's pull request.
- `claude-infra` lists CLAUDE.md as a home for rules in one section and forbids it in another.

The one global question is a flag, not an edit. CLAUDE.md holds many must-hold rules, while `claude-infra` now says such rules never go there. Settling that would mean removing prohibitions, and that's your call.

**Counts:** Group 1: 1. Group 2: 5 (one is flag-only). Groups 3 and 4: not applicable. Plugins: 7, report only.

## Findings

### 1. site-implementer contradicts site-pass on the docs branch (High)

- **Location:** `claude/.claude/agents/site-implementer.md:68-70`
- **Evidence:** "a branch `site-docs/<site>-<pass>` … merges it by PR under the docs gate before the site pass closes"
- **Pattern:** Group 2, contradicting instruction files.
- **Why it's obsolete:** `skills/site-pass/SKILL.md:89-90` (commit 10f49731, 2026-11-22) says `site-docs/<site>-<task>` and "before the site task's pull request is marked ready". The agent's text (deb0ea38, 2026-11-11) is older. A subagent following it names the branch wrongly and waits for a "pass" that no longer exists.
- **Action:** Rewrite the agent to match site-pass. Proposed only.

### 2. claude-infra contradicts itself on CLAUDE.md as a home for rules (High)

- **Location:** `claude/.claude/skills/claude-infra/SKILL.md:50-51`
- **Evidence:** "Land a rule the same session, strongest form first: tool, agent definition or skill, then CLAUDE.md (Geoff, 2026-09-27)."
- **Pattern:** Group 2, contradicting instructions within one file.
- **Why it's obsolete:** Lines 21-27 (2026-11-21, newer) say "A rule that must hold is no such fact and never goes there". The older line still offers CLAUDE.md as the last fallback.
- **Action:** Rewrite the older line. It carries a ruling of yours, so this is proposed only.

### 3. site-implementer still describes the sites as built in passes (Medium)

- **Location:** `claude/.claude/agents/site-implementer.md:16`
- **Evidence:** "The site repos are SvelteKit/Cloudflare sites built in numbered passes."
- **Pattern:** Group 2, stale fact.
- **Why it's obsolete:** Commit f890ae16 (2026-10-10) predates the spec and task model. CLAUDE.md:10-16 and building-from-specs map "pass" to task and spec.
- **Action:** Rewrite. Proposed only.

### 4. claude-infra pins a superseded model page (Medium)

- **Location:** `claude/.claude/skills/claude-infra/SKILL.md:39`
- **Evidence:** "the page for the current model (`…/prompting-claude-opus-5`)"
- **Pattern:** Group 2, pinned model name.
- **Why it's obsolete:** The current model is Opus 5.5, so the text says "current" but the link points at Opus 5. It goes stale again with every release.
- **Action:** Rewrite to name the page by role, not version.

### 5. claude-infra states the CLAUDE.md rule three times (Medium)

- **Location:** `claude/.claude/skills/claude-infra/SKILL.md:21-29`
- **Evidence:** "carries only a fact that applies every turn" appears at lines 21-22, 25-26 and 28.
- **Pattern:** 1c, padding.
- **Why it's obsolete:** Opus 5.5 keeps a rule that is stated once. The third copy exists only to set up the "give both reasons" instruction, which can stand alone.
- **Action:** Consolidate to one statement, and keep the both-reasons instruction.

### 6. CLAUDE.md holds must-hold rules that claude-infra says never go there (Low, flag)

- **Location:** `claude/.claude/CLAUDE.md`, for example lines 52, 74 and 84, against `claude-infra/SKILL.md:26`.
- **Pattern:** Group 2, contradiction.
- **Why it's obsolete:** Either the rules move to hooks or skills, or claude-infra's line softens.
- **Action:** Flag only. The fix would remove prohibitions and affects every project.

### 7. google-sheets keeps an incident sentence (Low, no edit)

- **Location:** `claude/.claude/skills/google-sheets/SKILL.md:22`
- **Evidence:** "The 2026-11-02 attendance mockup skipped this and came out a mess."
- **Pattern:** Group 2, history narrative.
- **Why it stays:** It works as the rule's reason (keep list: context is never cruft).

### Checked and clean

CLAUDE.md is otherwise clean, as are the three rules, the output style, prose-voice-reviewer, cairn-register-editor and dotfiles-pass. So are the remaining skills: building-from-specs, cairn-pass, site-pass, engine-consult, log-project, mail-tend, maintenance-mode, proton-pass, register-check, retire-project, runbook, survey, bluefin-admin, vps-conventions and writing-voice. Things I looked at and left alone:
- **Dated rulings** such as "(Geoff, 2026-10-07)" and the 2026-09 benchmark notes in writing-voice. They are provenance and reasons, not history.
- **building-from-specs:242,** which names Fable for spec writing. It's a task-specific override of CLAUDE.md's "Opus for judgment", not a conflict.
- **retire-project,** which carries `disable-model-invocation: true` on purpose, so it's missing from the skill list by design.

### Plugins (report only, no edits proposed)

1. **standards `receiving-code-review/SKILL.md:29-32, 139-148` (Medium):** a shouted list of banned phrases ("**NEVER:**", "DELETE IT") with no reasons (1a, 1e). The skill already states the behavior it wants.
2. **The same file, lines 16-25, 42-48, 68-111 (Medium):** pseudo-code step choreography for review judgment (1c).
3. **The same file (Medium):** the "Fix 1-6" example appears twice and the "You're absolutely right!" ban three times (1c padding).
4. **The same file, lines 30, 52, 61-65, 86 and 98 (Low):** references to another author's "instruction file" and "human partner" left from the upstream copy.
5. **standards `brainstorming/SKILL.md:100` (Medium):** "Keep it under about 150 words." A numeric cap that the content spec right after it already covers.
6. **standards `bubbletea-design/SKILL.md:12` (Low):** "Never guess." with no reason. Lines 222-225 give the real rule.
7. **tui-design `SKILL.md:42-48` (Low):** seven fixed steps for design work. They're close to the "order matters" exception.

frontend-design is clean. Its list of named default looks is the form to keep for frontend work.

## Proposed diff

Every hunk changes a file under `~/.claude`, so **every hunk affects all projects**. Hunks 1-3 fix Group 2 contradictions and stale facts, so they are **proposed for you to confirm**. None of the hunks is applied.

```diff
--- a/claude/.claude/agents/site-implementer.md
+++ b/claude/.claude/agents/site-implementer.md
@@ -66,7 +66,7 @@
 A task that changes documented behavior fixes the page in the same commit. For a cairn-cms page,
-follow cairn's fix rule in its `CLAUDE.md`: edit and commit on a branch `site-docs/<site>-<pass>`
+follow cairn's fix rule in its `CLAUDE.md`: edit and commit on a branch `site-docs/<site>-<task>`
 off cairn-cms `main`. The dispatching session pushes that branch and merges it by PR under the docs
-gate before the site pass closes. Before opening a cairn-cms worktree, run
+gate before the site task's pull request is marked ready. Before opening a cairn-cms worktree, run
 `claude-worktree-busy <worktree path>`.
```

```diff
--- a/claude/.claude/skills/claude-infra/SKILL.md
+++ b/claude/.claude/skills/claude-infra/SKILL.md
@@ -49,4 +49,4 @@
 A rule reaches an agent only through its definition, its dispatch prompt, its runner, or a
-tool's output; a side doc reaches nobody. Land a rule the same session, strongest form first:
-tool, agent definition or skill, then CLAUDE.md (Geoff, 2026-09-27). Anything recorded routes
+tool's output; a side doc reaches nobody. Land a rule the same session, strongest form first:
+hook or tool, then agent definition or skill (Geoff, 2026-09-27). Anything recorded routes
```

```diff
--- a/claude/.claude/agents/site-implementer.md
+++ b/claude/.claude/agents/site-implementer.md
@@ -16,2 +16,2 @@
-The site repos are SvelteKit/Cloudflare sites built in numbered passes. Make the task's behavior
+The site repos are SvelteKit/Cloudflare sites built from approved specs, one task per pull request. Make the task's behavior
 real and clear the fast lane, not just the piece you were pointed at.
```

```diff
--- a/claude/.claude/skills/claude-infra/SKILL.md
+++ b/claude/.claude/skills/claude-infra/SKILL.md
@@ -21,9 +21,8 @@
 2. **Choose the strongest home: hook, then skill or agent, then CLAUDE.md, which carries only a
    fact that applies every turn.** Anthropic's features overview
    (<https://code.claude.com/docs/en/features-overview>): "If a rule must hold every time, make
    it a hook rather than a prompt instruction." And: "Put it in a skill if it's reference
-   material Claude needs sometimes". CLAUDE.md carries only a fact that applies every turn, such
-   as which host this is. A rule that must hold is no such fact and never goes there: written in
-   CLAUDE.md, it is a request that nothing enforces. An answer that turns CLAUDE.md down gives both
-   reasons: CLAUDE.md carries only a fact that applies every turn, and nothing enforces a rule
-   there. An answer that only advises on a home names the same page.
+   material Claude needs sometimes". Which host this is counts as such a fact. A rule that must
+   hold does not: written in CLAUDE.md, it is a request that nothing enforces. An answer that turns
+   CLAUDE.md down gives both reasons. An answer that only advises on a home names the same page.
@@ -38,3 +37,3 @@
    (<https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices>)
-   and the page for the current model
-   (<https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5>).
+   and the model-specific prompting page it links for the model in use.
```

I didn't propose a hunk for finding 6, the CLAUDE.md rules question, or for any plugin finding.

If you want these four hunks landed, they would go through `claude-infra` and, depending on the "Direct changes" test, a pull request. One question needs your answer before hunk 2 goes in: should claude-infra keep your 2026-09-27 ruling with CLAUDE.md dropped, or does that ruling still stand as written?
