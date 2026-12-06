# Claude Code tooling on this workstation

Where every piece of Claude Code infrastructure lives, what owns it, and the rule that keeps
it tidy: **every install records itself in its manifest in the same session, and
`claude-tooling-sync verify` (also run by `check-drift`) reconciles the manifests against the
machine.** The manifests record intent; the script reports what happened.

## Layout

| Piece | Lives at | Manifest | Applied by |
| --- | --- | --- | --- |
| Skills (authored here) | `~/.dotfiles/claude/.claude/skills/<name>/` (stowed) | the directory itself | stow |
| Process skill `building-from-specs` (spec, task session under `/goal`, fresh review, pull request) | `~/.dotfiles/claude/.claude/skills/building-from-specs/` (stowed), with its evaluations in `evals/evals.json` and their results under `evals/results/<date>/` | the directory itself | stow |
| Skills (vendored, third party) | same directory | `~/.claude/tooling/vendored-skills.json` (stowed) | `claude-tooling-sync update-skills` |
| Skills and agents (authored in a project repo) | project scope: `.claude/skills/cairn-writing-docs` and `.claude/agents/docs-fact-checker.md` in `~/Projects/cairn-cms`, owned by that repo | the directory | Claude Code, in a session started in that repo |
| Agents | `~/.dotfiles/claude/.claude/agents/<name>.md` (stowed) | the directory itself | stow |
| Rules (path-scoped, loaded when a session touches a matching file) | `~/.dotfiles/claude/.claude/rules/<name>.md` (stowed to `~/.claude/rules/`) | the directory itself | stow |
| Docs (this file and its siblings) | `~/.dotfiles/claude/.claude/docs/` (stowed) | the directory itself | stow |
| Admin skill `bluefin-admin` (routes workstation admin work to one leaf of `docs/bluefin-admin.md`) | `~/.dotfiles/claude/.claude/skills/bluefin-admin/` (stowed) | the directory itself | stow |
| Records (dated records, and `ai-operational-rules.md`, which no session loads) | `~/.dotfiles/claude/.claude/docs/record/` (stowed) | the directory itself | stow |
| Retired-service reference `fastmail-api.md`, reached from `bluefin-admin/email.md` | `~/.dotfiles/claude/.claude/docs/` (stowed) | the file itself | stow |
| Workstation `CLAUDE.md` | `~/.dotfiles/claude/.claude/` (stowed) | the file itself | stow |
| `settings.json` (hooks, plugins, env) | tracked at `~/.dotfiles/claude/.claude/settings.json`, generated into `~/.claude/settings.json` (a real file, never stowed) | the tracked file | `claude-tooling-sync apply` |
| Plugin `standards` (craft skills, reviewer agents; a skill or agent a second repository needs) | `~/Projects/standards`, public `glw907/standards`, `plugins/standards/`; names are `standards:<name>` | `.claude-plugin/marketplace.json`, validated in its CI; vendored entries carry `"home": "standards"` in `vendored-skills.json` | `claude plugin install standards@glw907-standards`; auto-updates from `main`; `update-skills` opens a pull request there |
| Plugins | Claude Code's plugin cache | `settings.json` `enabledPlugins` + `extraKnownMarketplaces` | `claude plugin install` |
| MCP servers, user scope | `~/.claude.json` (not in git; holds other state) | `~/.claude/tooling/mcp-servers.json` (stowed) | `claude-tooling-sync apply` |
| MCP servers, project scope | a repo's `.mcp.json` | that repo | the repo's own CLAUDE.md names it |
| Secrets a server needs | the age store, `~/.local/secrets` | `~/.dotfiles/secrets/registry.md` | `secret-receive`, `sync.sh` |
| Memory | `~/.claude/projects/<repo>/memory/` | `MEMORY.md` index per repo | the session |

## Rules

The rules for adding or changing any piece live in the `claude-infra` skill. Prose review goes
by kind. Plans, pull request bodies, and skills are checked by the two save hooks only
(`vale-hook` and `tellgrader`), and `prose-voice-reviewer` runs on published pages.

## Model pins

Model pins (2026-09-22, aligned with Anthropic's model guidance 2026-09-23; the seats are in
`building-from-specs` "Models"): every reviewer agent under `agents/` names `claude-opus-5-5` explicitly
(`standards:diff-reviewer`, the four domain reviewers, `standards:go-architecture-reader`,
`standards:figure-verifier`, `standards:visual-verifier`, `prose-voice-reviewer`, and
`cairn-register-editor`). No agent pins the `fable` alias; it is reached only by a per-dispatch escalation.
Implementers stay on `sonnet` at effort `medium`. A frontmatter pin is read at session start, so a
repin reaches a running session only through a per-dispatch `model`; verify a
repin from a fresh headless session by grepping the subagent transcript's `"model"` field,
never from the agent's own answer.

The advisor (2026-11-12, <https://code.claude.com/docs/en/advisor>): a session that should
consult Fable launches with `--advisor fable`, which `claude-as brainstorm` passes. The flag carries it,
never `advisorModel` in `settings.json`: the key would attach an advisor to every session, and `/advisor`
typed in a session saves that key as the default. A background session that fails a pairing
check starts without the advisor and prints no error, so prove it from a fresh session:
`claude -p "/advisor" --model sonnet --advisor fable < /dev/null` prints `Advisor: Fable 5.2`.
No setting caps advisor calls, and each call rereads the whole transcript uncached, so the count is set
in words: `claude-as brainstorm` appends a two-call limit to its prompt, matching `building-from-specs`
"Models" (2026-12-06).

`worktree.baseRef: "head"` in the tracked `settings.json` applies in every repo, so subagent and
`--worktree` branches start from the local `HEAD`, not the remote default (code.claude.com/docs/en/
worktrees, "Choose the base branch").

## Model defaults

`CLAUDE_CODE_SUBAGENT_MODEL=sonnet` sits in `~/.claude/settings.json` `env`. It reaches only
dispatches with no model of their own: `general-purpose`, `claude`, unpinned custom agents, and
Workflow `agent()` without `model`. Frontmatter pins and a per-dispatch `model` both win over it,
and a settings value outranks a shell export, so it also reapplies to running sessions. Forcing it
onto `Explore` or `Plan` would override every frontmatter pin. A level saved with `/effort`
persists per model into `modelSettings` in the generated `~/.claude/settings.json`, and is
`verify` drift until the tracked file carries it.

`~/.claude/settings.json` is generated, not stowed: `claude/.stow-local-ignore` names the tracked
file, and `claude-tooling-sync apply` writes the live file as the tracked keys over the live
keys. A key the tracked file does not set, such as `effortLevel`, keeps its live value. The
tracked keys win at `apply`: a Claude Code command that writes a tracked key, such as `/tui`
(`tui`) or `/memory` (`autoMemoryEnabled`), shows as `verify` drift until the change is committed
to the tracked file, and the next `apply` reverts it. A merge that changes the tracked file
reaches the live one only through `apply`.

## Workflows

This repo keeps no workflow script, and no project repo installs one.

Invoke a workflow by name, never from a scratchpad copy, so every run executes the
committed script. By-name resolution can serve a stale copy after the script changed in the same
session (2026-10-01: run `wf_55b254af-82a` ran an earlier commit and redrafted six pages). Before
relying on a run, `cmp` the persisted script the tool returns against the committed file. On a
mismatch, stop the run, copy the committed file over that returned path, and relaunch with
`scriptPath`. When the tool refuses that path (2026-10-03, after the session's working directory
changed), copy the committed file into the session scratchpad, `cmp` it, and relaunch from there.

## Procedures

```
claude-tooling-sync apply                 # add manifest servers missing at user scope
claude-tooling-sync verify                # drift report; exit 1 on drift (check-drift runs it)
claude-tooling-sync verify --home <dir> --projects-root <dir>  # point verify at an injected tree
claude-tooling-sync update-skills [name]  # re-fetch vendored skills, rewrite the pinned commit,
                                           # restow claude so the skills are live
claude-tooling-sync lint --root <tree>    # tree-only manifest and unmanifested-skill checks;
                                           # check.sh runs `lint --root .` from a worktree's own
                                           # checkout, never through ~/.claude
claude mcp list                           # connection health per server
claude plugin details <plugin>            # a plugin's components and token cost
```

`verify` also fails when a personal skill's name equals a `~/Projects/*/.claude/skills/<name>`
project skill (personal shadows project); `--projects-root` points the collision check at an
injected tree instead of the real `~/Projects`.

Adding a user-scope server: write its entry in `mcp-servers.json` (with a `_why`), run
`apply`, verify with `claude mcp get <name>` (with the secrets sourced), add a CLAUDE.md line only
for a fact that applies every turn, commit. Removing one: delete the entry, `claude mcp remove -s user <name>`, verify.

Adding a vendored skill: read it at the source, add its entry to `vendored-skills.json`, run
`update-skills <name>` (it restows the claude package, so the skill is live at once), review
the diff, point the agents that need it at the skill file, commit skills and manifest together.

## Inventory of third-party pieces (2026-09-13)

- **DaisyUI:** the official skill (vendored) and the licensed Blueprint server. It lives at local scope in the
  cairn-cms checkout, reachable from its worktrees, and the standing site-admin audit runs from
  that checkout; no user-scope entry remains in `mcp-servers.json`. The server runs `daisyui-blueprint-mcp` (dotfiles bin), which sources `~/.local/secrets`
  at spawn and maps the license pair to `LICENSE` and `EMAIL`; a `${VAR}` env entry resolves from
  the launching shell, and a terminal older than the secret leaves it empty (born 2026-09-14).
  The license serves DaisyUI work in every project on this workstation (Geoff, 2026-09-13).
  The license pair lives in the age store (registry entry in `~/.dotfiles/secrets/registry.md`),
  never in a committed `.mcp.json`. Rule of use: the `standards:daisyui` skill (one
  guide per component) is what reaches reviewer subagents, which run without
  MCP, so `standards:daisyui-a11y-reviewer` points at it; for any DaisyUI markup,
  read the component guide first and ask Blueprint from the main loop when the guide is thin.
  The DaisyUI-first rule itself is the workstation CLAUDE.md section "Claude tooling:
  manifests, scopes, and the DaisyUI-first rule". Standing uses (Geoff, 2026-09-13; audit record
  <https://github.com/glw907/cairn-cms/blob/pre-agent-first/docs/internal/record/2026-09-13-blueprint-audit.md>): a pre-cut admin
  audit (first run 2026-09-21), `component_syntax_expert` during plan authorship for a new admin
  component, a rerun after every DaisyUI bump, and the same audit over the consumer sites' admin
  screens; the converters and greenfield design tools stay unused. **Owed, not built:** a
  dotfiles command `blueprint-audit <files>` that drives the server over stdio with the secrets
  sourced (initialize, `setup_expert` with a workflowId and the repo root, `rules_enforcer`,
  `quality_inspector` in report-only mode), filtering the known false positives (tag names
  matched inside doc comments; utilities and documented custom classes reported as unknown),
  and wired in as an advisory step of the per-task gate for admin-markup tasks.
- **Dependency upgrades:** the authored `standards:dependency-upgrade` skill (2026-09-14), the procedure every
  bump in every repo follows; the global CLAUDE.md "Dependencies" section is the standing rule.
- **Review:** `building-from-specs` holds it. A spec is reviewed on Opus at high before Geoff approves it,
  and a fresh `standards:diff-reviewer` reads each finished branch against its spec.
- **Svelte:** the official server (user scope, remote) and the Svelte team's
  `standards:svelte-core-bestpractices` skill (vendored, MIT), for writing Svelte 5 code.
- **Cloudflare:** the documentation server (user scope, remote, no sign-in). Account changes go
  through the API with curl.
- **Playwright:** Microsoft's server (user scope, stdio).
- **Vale:** one official skill, `standards:vale-setup` (vendored). Its four siblings were removed on
  2026-11-22. The workstation `vale-hook` stays the edit hook. What a repo here does differently
  from that skill is in `claude/.claude/rules/vale.md`, which loads when a session
  touches `.vale.ini` or `styles/`.
- **VHS:** `vhs` is not installed on this workstation (`bluefin/Brewfile` has no `vhs`); install it
  through the `dependency-upgrade` skill before running any tape.
- **Cobra:** one community skill (vendored, MIT) for the cairn Go tool; `standards:go-conventions`
  and `standards:elm-conventions` stay mandatory.
- **TUI work:** the order of use is the house skills (`standards:elm-conventions`, `standards:bubbletea-design`,
  `standards:tui-visual-verify`), then Charm's agent guide for the Crush UI (pinned in `standards:elm-conventions`),
  then the `tui-design` plugin. `tui-design` (gfargo, MIT) is consulted for layout and
  discoverability patterns; the house skills win on any conflict.
- **Superpowers:** gone as a plugin (2026-11-10). `standards:receiving-code-review` stays
  vendored from it (MIT). `standards:brainstorming` began as its skill and is now written
  and tested in `glw907/standards`.
- **Plugins:** frontend-design (Anthropic), tui-design, and standards (this
  workstation's portable skills and reviewers). The language servers are `typescript-lsp` and
  `gopls-lsp` (both from `claude-plugins-official`, with `gopls` in the Brewfile). A local
  `svelte-lsp` plugin was removed on 2026-11-11 (backlog #71). The cloudflare plugin was removed on 2026-11-22, and its
  documentation server kept. The code-review, code-simplifier, skill-creator, and superpowers
  plugins are gone; the built-in `/code-review` and `/simplify` and
  `anthropic-skills:skill-creator` replaced them.

The placement rule for a skill or agent (Geoff, 2026-10-31): plugin when a second repository needs
it; the repo when only that repo needs it, since committed files reach cloud sessions; personal
when it serves Geoff's own operation, its license is `none`, or it depends on something personal.
A vendored skill's license must allow redistribution to go in the plugin.

Decided against: a docs-only cairn MCP server (the tarball docs plus a skill reach every
agent), the GitHub MCP server (the `gh` CLI covers it at a third of the tokens), Tailwind,
Vite, Vitest, CodeMirror, unified, and ESLint servers (none official, no gap). Survey:
cairn session record of 2026-09-13.
