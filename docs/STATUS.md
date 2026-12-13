# Status

Dotfiles and machine configuration for two Bluefin DX workstations, the `thinkpad-x1` laptop and
the `pavilion` desktop (Fedora 45 base, `bootc`/`ostree`). GNU Stow links tracked config into
`$HOME`; `bluefin/` holds the fresh-machine provisioning artifacts. github.com/glw907/workstation.

## Current state

- **Stow packages** (`bluefin/stow-packages.txt`): `bash beets bin claude contacts git kitty mise
  upkeep vale`. The one layered RPM is `chromium` (`docs/MIGRATION-BRIEF.md`).
- **CLI tools**: Homebrew (`bluefin/Brewfile`), `uv tool` for Python, `mise` for Node. **Flatpaks**:
  `bluefin/flatpaks.txt`. **Secrets**: `secrets/values.age`, inventory in `secrets/registry.md`.
- **Gate**: `bash scripts/gate.sh`. Work is built by the `building-from-specs` skill
  (`claude/.claude/skills/building-from-specs/`), and `dotfiles-pass` holds this repo's gate and checklists.

## Open steps

- **Process work.** The refinement of `building-from-specs` merged on 2026-11-28. A brainstorm on planning above
  the spec runs as `system-design`; its state is in `~/Projects/initiatives/claude-config-alignment/STATUS.md`.
- **Chain tab handoff.** Spec `docs/specs/2026-12-13-chain-tab-handoff-design.md`, approved 2026-12-13: one
  Ask task, `chain-tab`, adds `claude-as chain --tab`. Start the chain in a `claude-as chain` session in
  `~/.dotfiles` with this prompt:

  ```text
  Start the chain for docs/specs/2026-12-13-chain-tab-handoff-design.md by building-from-specs "Chains": run the launch checks and the usage read, then arm `/loop 15m Run one chain tick for docs/specs/2026-12-13-chain-tab-handoff-design.md, by building-from-specs "Chains".`
  ```

  After the merge, Geoff's next approved spec makes the first real tab start.
- **Runaway-process containment.** Spec `docs/specs/2026-12-10-runaway-process-tooling-design.md`: all six tasks
  merged and installed on pavilion on 2026-12-10 (`claude-kill`, the 03:00 respawn timer, the restart order,
  the standards kill line, `claude-deny-guard`, and the new `autoMode` block). #39, #106, and #107 are closed. Still
  owed: the first real timer run at 03:00 on 2026-12-11 (its log row in `~/.local/state/claude-respawn-idle.jsonl`
  should not read `dryRun`), the same pull and `claude-tooling-sync apply` on thinkpad-x1, the oomd module there
  (`etc-drift.md`), and a check of the stopped `stock-loader` session's `shipped-source.mjs` edit before it resumes.
- **Backlog process.** Spec `docs/specs/2026-11-30-backlog-process-design.md`, approved 2026-11-30.
  Adopted and swept: standards, `~/.dotfiles`, cairn-cms, dubplate, poplar, survey, cairn-themes, and
  household-it (pull request 52, merged 2026-12-01). household-it's full sweep waits on Geoff's triage. The three
  site adoptions are deferred (Geoff, 2026-12-01), and their pull requests are closed with branches kept. When a
  site adopts, launch its task from the spec, and push or drop the unpushed local commit in its main checkout
  first (backlog #132).
- **Open pull requests.** Three wait for Geoff: 85 (manifests), 86 (tail guard), and 131 (Survey as the house
  style).
- **Zen and Chromium.** Pavilion's Zen theme and one-profile Chromium are on `main` (pull request 290). Left: the
  laptop's carry-over (`bluefin/SECOND-WORKSTATION.md`, its Zen entry, and BACKLOG #109), and on pavilion two
  steps for Geoff: Floccus in Zen, and the Claude extension in Chromium's `Default` profile.
- **Google Sheets check.** `gws drive files list` should still answer without a new sign-in; if it
  asks, move the `gws-personal` consent screen back to Testing (the 2026-11-05 check is open;
  `docs/plans/2026-10-29-google-sheets-tooling-plan.md`).
- **Workstation sync.** Pavilion owes its first timer start, and pairing waits on it
  (`bluefin/SECOND-WORKSTATION.md`, "Changes to carry to thinkpad-x1", the 2026-11-01 entry).
- **Poplar's tracked settings** still enable four removed plugins; that waits for poplar's next pass.
- **Open items.** Strategic items live in `ROADMAP.md`; findings a PR lists as "Found, not done"
  go to `BACKLOG.md` through `standards:log-issue`.
- **Agent expiry.** Neither `<host>-claude` agent has an expiry entry, so `check-drift` will not warn
  before `pavilion-claude` lapses around 2027-01-20 or `thinkpad-claude` around 2027-02-01.
