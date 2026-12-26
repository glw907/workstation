# Status

Dotfiles and machine configuration for two Bluefin DX workstations, the `thinkpad-x1` laptop and
the `pavilion` desktop (Fedora 45 base, `bootc`/`ostree`). GNU Stow links tracked config into
`$HOME`; `bluefin/` holds the fresh-machine provisioning artifacts. github.com/glw907/workstation.

## Current state

- **Stow packages** (`bluefin/stow-packages.txt`): `applications bash beets bin claude environment
  git ghostty icons kitty mise systemd upkeep vale`. The one layered RPM is `chromium` (`docs/MIGRATION-BRIEF.md`).
- **CLI tools**: Homebrew (`bluefin/Brewfile`), `uv tool` for Python, `mise` for Node. **Flatpaks**:
  `bluefin/flatpaks.txt`. **Secrets**: `secrets/values.age`, inventory in `secrets/registry.md`.
- **Gate**: `bash scripts/gate.sh`. Work is built by the `building-from-specs` skill
  (`claude/.claude/skills/building-from-specs/`), and `dotfiles-pass` holds this repo's gate and checklists.
- The chain of `claude-config-alignment/specs/2026-12-21-chains-streamline-spec.md` is done: all 12 tasks merged by 2026-12-22.

## Open steps

- **Pavilion's move to Dakota.** Spec `docs/specs/2026-12-17-dakota-pavilion-design.md`, approved 2026-12-18; three
  chain starts, Geoff asked before each; `ghostty-chain-tab` merged ahead of them (pull request 344). Start A
  opens when Geoff asks, from `~/.dotfiles`, as `claude-as chain --name dakota-pavilion-a` with this prompt:
  Start the chain for docs/specs/2026-12-17-dakota-pavilion-design.md by building-from-specs "Chains": run the
  launch checks and the usage read, then arm `/loop 15m Run one chain tick for
  docs/specs/2026-12-17-dakota-pavilion-design.md, by building-from-specs "Chains". Launch only these tasks:
  hp-fix, move-resume.` Start B waits for log rows `G1` (the test boot, runnable now) and `T-restart`; C waits
  for `G7`.
- **Proton Pass cleanup.** Spec `docs/specs/2026-12-17-proton-pass-cleanup-design.md`, approved 2026-12-18. Launch prompt:
  `Start the chain for docs/specs/2026-12-17-proton-pass-cleanup-design.md by building-from-specs "Chains": run the launch
  checks and the usage read, then arm /loop 15m Run one chain tick for docs/specs/2026-12-17-proton-pass-cleanup-design.md, by building-from-specs "Chains".`
- **Laptop move, loose ends.** thinkpad-x1 runs Dakota (`testing` tag); pull request 343 merged. Open: a restart,
  the sportsyou sign-in and the Claude extension in Chrome (both Geoff's), his look at Contacts, Hylki, and the
  terminal, `~/.local/state/dakota-move/sitting-two.sh` (deletes the two old agents), and gates 3a, 4, and 5.
  To continue: `Continue the Dakota move: read bluefin/dakota-move-log.md and bluefin/DAKOTA-MOVE.md, then go on
  from sitting two.`
- **Process work.** Planning above the spec runs as `system-design` (`~/Projects/initiatives/claude-config-alignment/STATUS.md`).
- **Chain tab handoff.** `claude-as chain --tab` (pull request 332, record 0004; Ghostty since 344) has never
  opened a real chain tab. Unfixed: `Status: approvedish` passes as approved. Pull request 325 has chains run in a background session, which 332 rules out.
- **Shared workstation.** Spec `docs/specs/2026-12-25-shared-workstation-design.md`, approved 2026-12-25. Launch prompt:
  `Start the chain for docs/specs/2026-12-25-shared-workstation-design.md by building-from-specs "Chains": run the launch checks and the usage read, under 85 percent of the weekly usage, then arm /loop 15m Run one chain tick for docs/specs/2026-12-25-shared-workstation-design.md, by building-from-specs "Chains".`
- **Named gate files.** Spec `docs/specs/2026-12-25-named-gate-files.md`, approved 2026-12-25; its one task waits for Geoff's "Merge".
- **Runaway-process containment.** Spec `docs/specs/2026-12-10-runaway-process-tooling-design.md`, merged and installed
  on pavilion, and its 03:00 timer has run for real since 2026-12-11. Still owed: the oomd module on thinkpad-x1
  (`etc-drift.md`), and a check of the stopped `stock-loader` session's `shipped-source.mjs` edit before it resumes.
- **Backlog process.** Spec `docs/specs/2026-11-30-backlog-process-design.md`, approved 2026-11-30.
  Adopted and swept: standards, `~/.dotfiles`, cairn-cms, dubplate, poplar, survey, cairn-themes, and
  household-it (pull request 52, merged 2026-12-01). household-it's full sweep waits on Geoff's triage. The three
  site adoptions are deferred (Geoff, 2026-12-01), and their pull requests are closed with branches kept. When a
  site adopts, launch its task from the spec, and push or drop the unpushed local commit in its main checkout
  first (backlog #132).
- **Open pull requests.** Three wait for Geoff: 85 (manifests), 86 (tail guard), and 131 (Survey).
- **Zen and Chromium.** Pavilion's Zen theme and one-profile Chromium are on `main` (pull request 290). Left: the
  laptop's carry-over (`bluefin/SECOND-WORKSTATION.md`, its Zen entry, and BACKLOG #109), and on pavilion two
  steps for Geoff: Floccus in Zen, and the Claude extension in Chromium's `Default` profile.
- **Google Sheets check.** If `gws drive files list` asks for a sign-in, move the `gws-personal` consent screen
  back to Testing (`docs/plans/2026-10-29-google-sheets-tooling-plan.md`).
- **Workstation sync.** Pairing waits on pavilion's first timer start (`bluefin/SECOND-WORKSTATION.md`, 2026-11-01).
- **Poplar's tracked settings** still enable four removed plugins; that waits for poplar's next pass.
- **Open items.** Strategic items live in `ROADMAP.md`; findings go to `BACKLOG.md` via `standards:log-issue`.
- **Agent expiry.** Neither `<host>-claude` agent has an expiry entry, so `check-drift` will not warn
  before `pavilion-claude` lapses around 2027-01-20 or `thinkpad-claude` around 2027-02-01.
