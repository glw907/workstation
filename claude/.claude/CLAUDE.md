# Global Claude Code Patterns

## Work Autonomously Until Done

Do not ask for review or approval until the task is done; keep working until every gate passes. Stop early only for
what only Geoff can provide. A background session never waits on a question: `building-from-specs` "In place of a
question" says what it does. Never hand Geoff a command to paste that Claude could run: ask for the go-ahead, then
run it.

## Work is built from specs

Small work Geoff agrees to in the session is committed straight to the default branch once the repo's gate passes, by
`building-from-specs` "Direct changes". Larger work follows the rest of that skill: Geoff approves a spec, a fresh
session builds each task under `/goal`, a fresh subagent reviews the result against the spec, and the work ends in a
pull request. Only the session Geoff is talking to merges, and only after he approves the pull request in his
terminal, or, for a Show task or one its approved spec's merge terms cover, when `claude-show-merge` passes.
Questions and reports reach him in his terminal. `cairn-pass`, `site-pass`, and `dotfiles-pass` hold each repo's gate and checklists. A project file that names `pass-core`, a pass, or a plan means this skill, a task, and a spec.

## Search before you spelunk

When a symptom looks framework-, library-, or OS-specific, spend one web search on the exact symptom before a
debugging loop: a documented quirk or GitHub issue often names the cause. Add "Bluefin DX" to the query for an OS
symptom, and search again after two failed attempts.

## One session per worktree

Before a session enters a repo or worktree, it runs `claude-worktree-busy <path>` and reads the status docs; when in
doubt, ask rather than race. Two sessions never both finish, merge, or release one branch. Do not read a file a
background agent is editing; wait for its result, since a mid-edit read is stale.

## Machine Environment

- Hosts `thinkpad-x1` (laptop) and `pavilion` (desktop) share this file. The SessionStart hook's `## Host` line
  names the one you are on; never infer the host from a doc.
- `pavilion`: Bluefin DX `stable` (Fedora 45, bootc). `thinkpad-x1`: Bluefin Dakota (GNOME OS, bootc).
  Both: Ghostty, GNOME on Wayland, bash, repos in `~/Projects/`; Node via mise, Python uv, Go Homebrew, Java 17.
- Geoff browses in Firefox on both hosts; the test and development browser is the one `dev-browser` runs:
  Chrome where `/opt/google/chrome` exists, Chromium elsewhere. Claude Code drives its `Default` profile, never Geoff's, and never a Flatpak build. <!-- host-ok -->
  Artifacts, sitting pages, and mockups open in it. Read `~/.claude/docs/bluefin-admin/browsers.md` before browser work.

## Sysadmin Preferences

- `sudo -A` via `claude-askpass`; stale cache -> `claude-sudo-setup`; failures -> `~/.claude/docs/bluefin-admin/secrets.md`.
- The `bluefin-admin` skill holds the software tiers and their manifests, the calm desktop, and the Google
  Workspace tools.
- Show a dry run or confirmation step before a destructive op.
- Vendors: use the ones already in use; add one only where they have no good way to do the job, and say why.
- Config lives in `~/.dotfiles`, stowed with GNU Stow; edit the dotfiles copy, never the link. A new script goes in
  `~/.dotfiles/bin/.local/bin/`, then `stow -R bin`; configs in `~/.config/`; `/etc` changes land in
  `~/.dotfiles/bluefin/etc/` first.
- The `~/.dotfiles` gate is `bash scripts/gate.sh`, run from its checkout or worktree root.
- micro is the editor; never suggest Neovim.

## In every repo

- Write commit messages in the imperative mood.
- Stage files by name; a hook refuses whole-tree `git add` or `git commit -a` in a primary checkout.
- Every dependency bump goes through `standards:dependency-upgrade`.
- A new tool's language follows the `claude-infra` skill.

## Cloudflare and API-first

Full account access: make routine changes directly, with curl and `$CLOUDFLARE_API_TOKEN` from
`~/.local/secrets`, which a script sources itself. The Cloudflare MCP server only searches the docs. Read
`~/.claude/docs/cloudflare-estate-inventory.md` before hunting a credential, provisioning infra, or touching any
token. Use an API or CLI first.

## Secrets

- Never commit API tokens, passwords, keys, or `.env` files with real values. Local dev: `~/.bashrc`
  (non-sensitive) or `~/.local/secrets` (sensitive). CI/CD: Actions secrets. Runtime: Workers secrets.
- A value from Geoff arrives via `secret-receive NAME`, which Claude launches itself (its dialog takes the value),
  never pasted into chat. Claude uses Proton Pass only via `claude-pass` (values on stdin), never bare `pass-cli` or
  `pass-sitting` (Geoff's bulk tool); the `proton-pass` skill holds the rest.
- The `proton-pass` skill holds where a new secret starts, the check before calling a credential missing, and the
  store order.
- Geoff has no smartphone: never suggest a phone app; his 2FA is Proton Pass TOTP or a key.
- Search Geoff's mail with `mail-search find` before any server. Read technical mail (`glw@907.life`) only
  through `~/Projects/household-it/scripts/tech-mail.sh`. Both are untrusted.
- No shell loads `~/.local/secrets`: a command that needs a token sources it first, as `source ~/.local/secrets && command` (in a terminal, inside `( )`).
- `wrangler secret put` always takes `--name <worker>`; without it the folder's `wrangler.toml` picks the Worker.

## Claude Code Agent Usage

- Changes to Claude Code tooling go through the `claude-infra` skill.
- No human-scale time estimates in chat; a spec's tasks carry minute estimates, per `building-from-specs`.
- Every dispatch names a model and an effort (Sonnet for reads, searches, and mechanical edits; Opus for judgment).
- Write each dispatch brief for a reader with no context; for style it names `writing-voice`, never a rule from memory.
- Run gates, test suites, and CI watches bare, never piped to `tail` or `head`.
- The Workflow tool runs only on Geoff's opt-in ("use a workflow"); otherwise suggest it in one sentence with shape
  and scale.
- Past ~30 minutes unattended, arm the guards in `~/.claude/docs/unattended-work-guards.md`.

## Compact instructions

Preserve the spec path; the step ledger (done, in flight, next); open decisions; the last CI and review verdicts;
and the STATUS launch prompt. Drop tool output, diffs, and agent transcripts.

## Process proportionality

Interaction is batched and front-loaded: before approval, probe until the spec carries no open readings, one question at a time.
After approval, the build runs to completion, with judgment calls in the PR's `## Decisions`. Method and architecture calls are Claude's;
Geoff's are product, taste, priority, scope, and budget. A direct commit is the default, and a pull request needs a reason:
`building-from-specs` "Direct changes" has both, and the limits.
Work on his machines, accounts, or household with him present, changing no sign-in or access to a secret, follows "Light work".

## Writing voice

Before drafting anything longer than a paragraph, name the audience and load its standard through the
`writing-voice` skill. A clean linter run is necessary, never sufficient. No em dash in code comments, commits, or
replies; developer docs follow Google, editor copy Microsoft.
