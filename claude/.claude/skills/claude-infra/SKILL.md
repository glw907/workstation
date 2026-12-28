---
name: claude-infra
description: >
  Decides where a rule, hook, skill, agent, workflow, CLAUDE.md line, setting, MCP server, or
  plugin lives on this workstation, and how the change lands. Use when adding or changing any of
  those, or the process skill `building-from-specs`, and when asked where one should go, even to
  answer without a change. Also use when deciding whether a procedure should become a skill, or
  choosing a new tool's language.
---

# Claude infrastructure changes

Follow this for any change to how Claude Code behaves on this workstation. Layout, manifests, and
the inventory are in `~/.claude/docs/claude-tooling.md`.

## Procedure

1. **Cite the Anthropic page the change follows, and prefer a built-in.** Name the page's URL
   before writing. If Claude Code already does it, configure that rather than build a copy. To
   write a hook or setting into `settings.json`, use the built-in `update-config` skill for the
   mechanics; this skill only decides whether a hook or setting is the right home.
2. **Choose the home by whether the rule can bend.** A rule that can have no exception gets a
   hook or a deny rule, since in CLAUDE.md it is a request that nothing enforces: "If it's a rule
   that can't bend, turn it into a hook or a deny rule"
   (<https://code.claude.com/docs/en/best-practices>). A procedure or reference goes in a skill or
   an agent. CLAUDE.md carries what every session needs, short always-do and never-do conventions
   included: "Put it in CLAUDE.md if Claude should always know it"
   (<https://code.claude.com/docs/en/features-overview>). A hooked rule's CLAUDE.md line may stay
   as its reason. An answer that turns CLAUDE.md down says which it is: the rule can't bend, or
   Claude needs it only sometimes. An answer that only advises on a home names the same pages.
3. **Keep one home per rule. A skill or agent authored here is its own manifest, its
   directory.** It gets no entry in a manifest file. Only a vendored skill, a plugin, or a
   user-scope MCP server does, in the file the "Layout" table in `claude-tooling.md` names.
   Either way, run `claude-tooling-sync verify` after.
4. **Trace scope to a stated need.** Every change, and every spec or dispatch for one, makes only
   the change asked for, at the scope intended. The sources are Anthropic's prompting best
   practices
   (<https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices>)
   and the model-specific prompting page it links for the model in use.
   Anything beyond the request goes to the backlog through `standards:log-issue`, never into a
   task.
5. **Land the change directly**, by `building-from-specs` "Direct changes", which also says when it
   takes a spec instead. The commit message cites the guidance URL.
6. **Audit** with `/doctor prompt-audit`, `/skill-doctor`, and Anthropic's `skill-creator`. Run
   them; their output is the audit, not a restatement here.

## A rule lives where it executes (Geoff, 2026-09-20)

A rule reaches an agent only through its definition, its dispatch prompt, its runner, or a
tool's output; a side doc reaches nobody. Land a rule the same session, strongest form first:
hook or tool, then agent definition or skill, then a CLAUDE.md line for a convention every session
needs (Geoff, 2026-09-27). Anything recorded routes by default: initiative state to STATUS or an
initiative record; a repo fact to its docs; a workstation fact to `~/.claude/docs`. Memory holds
only a preference or a ruling's why that no file can. Act on a tool's NOTE before the next
dispatch.

## Rules for tooling

- Tool languages: Bash for glue that runs other commands (Python once it parses data or passes ~100 lines);
  stdlib-only Python for a one-file `~/.dotfiles/bin` helper run as `python3 -I` (Go once it needs a package, a
  build, or a second file); Go for a standalone repo tool; TypeScript only where the platform requires it.
- Scope by reach. A plugin skill reaches an agent with a fixed tool list only through the
  `Skill` tool on its `tools` line or a `skills:` preload in its frontmatter; an MCP server
  reaches only the main loop and unrestricted agents. When a library offers both, take the skill first and the server for
  on-demand retrieval or tools the skill cannot carry.
- User scope for stack-wide, project scope only for repo-specific. Everything the
  cairn-family stack shares (Svelte, Playwright, DaisyUI) is user scope and in the manifest.
  A repo's `.mcp.json` carries only what that repo alone needs, and its CLAUDE.md says so.
- Prefer a vendored skill to a plugin when the plugin brings hooks or servers that
  duplicate workstation pieces (Vale's plugin ships an edit hook the workstation
  `vale-hook` already covers, so its skills are vendored and the plugin is not installed).
  Record the source, commit, and license in the manifest.
- Credentials come from the age store. A server's env values stay in `${VAR}` form in
  the manifest, and no shell exports a secret, so a server that needs one runs through a
  wrapper that sources `~/.local/secrets` and execs it, as `daisyui-blueprint-mcp` does.
  Never a value in `.mcp.json`, a manifest, or a transcript.
- Prose review goes by kind. Specs, pull request bodies, and skills are checked by the two save
  hooks only (`vale-hook` and `tellgrader`), and `prose-voice-reviewer` runs on published pages.
- Read a third-party skill before vendoring it. It is instructions injected into every
  future session. Check the license, the maintainer, and the text.
- Every addition is recorded in its manifest by step 3 and, when a rule of use came with it,
  that rule in its execution path (the agent definitions or skills that use the piece, else
  the inventory in `claude-tooling.md`), never a memory. Then `claude-tooling-sync verify` and
  commit the dotfiles.
- A restart loads new servers; skills and agents load live. Restart at a session
  boundary, never mid-run (a Workflow run dies with its session).
- An ssh allow rule helps only a don't-ask session. Auto mode ignores ssh rules, narrow
  prefixes included, so an interactive session's ssh call still goes to the classifier
  (stub proof, 2026-10-22). For a remote step it won't clear, follow `vps-conventions` "Risky
  remote steps under auto mode": a reviewed repo script with an exact allow rule.
