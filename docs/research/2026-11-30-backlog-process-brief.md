# Brief: a workstation-wide backlog process

From the cairn-cms session `cairn-cms-43`, 2026-11-30. You turn this into a spec under
`building-from-specs` for Geoff to approve. The method calls are yours to remake. Geoff's calls are
quoted and marked as his.

## What Geoff asked for

- "at the end of this we'll want a cleaned, organized, and useful backlog, and a better process for
  keeping it that way."
- "Whatever we use should line up with our new development process and Anthropic's guidance on the
  subject."
- "It's also probably worth researching common approaches in the claude code community."
- Asked whether the process should be workstation-wide and handled in the workstation repo, he got a
  yes on both and passed the work to you.

## Geoff's calls so far

- **Organization:** "By when work happens." He approved this section shape for cairn-cms:

  ```
  ## Now          live defects, worked next
  ## Milestones   an ordered list, then one ### section per spec, round, or release
  ## On touch     fires when a task changes the path it names
  ## Unplaced     swept first; placed or dropped each sweep
  ## Won't do     standing rulings, never a queue
  ```

- **Triage:** he approved all of the cairn-cms sweep's verdicts. They landed as 353fcadf7 on cairn-cms
  `main`.

## The pilot: cairn-cms

cairn-cms is the reference repo. This session is reorganizing its `BACKLOG.md` into the shape above
now, moving `## Done` to `BACKLOG-ARCHIVE.md` and giving every open item a placement. Don't edit
cairn-cms's backlog files. Read them once that commit lands (`git -C ~/Projects/cairn-cms log -1 --
BACKLOG.md`), then cite them in the spec as the worked example.

What the sweep found, which is the diagnosis the spec answers:

- **Id collisions.** Twelve items shared ids with others (#491 to #502), because a Go-tool initiative
  and theme-garden both filed against the same counter. They became #584 to #595. Nothing checks
  that ids are unique. cairn-cms #529 had asked for that check, and the sweep closed it into this
  spec.
- **Dead items.** 31 of 99 swept items were dropped. 24 described only code that `a96deb40b`
  deleted, and 32 open items cited `tool/` paths that no longer existed. Nothing flags a backticked
  path that has stopped resolving.
- **A file that only grows.** Before the reorganization, `BACKLOG.md` ran to 1,783 lines: 150 open
  items, 74 Won't do rulings, and 343 Done entries. Done was most of the file an agent reads.
- **Placements no machine can test.** "After the release," "the next tidy task," and "when Geoff
  starts the theme round" all appeared. A placement should name a spec or round, a path whose touch
  fires the item, a named trigger, or say it is unplaced.
- **Sweeps that lapse.** 47 items had no `swept` stamp from the last 90 days. The sweep's due rule
  lives in prose in `backlog-sweep`, and no check enforces it.

## Sources gathered

- Anthropic, Claude Code best practices (<https://code.claude.com/docs/en/best-practices>): make a rule
  that must hold every time a hook or a check, not an instruction.
- Anthropic, effective harnesses for long-running agents
  (<https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents>): keep the work
  list structured, and let agents edit only narrow fields of it.
- Anthropic, harness design for long-running apps
  (<https://www.anthropic.com/engineering/harness-design-long-running-apps>): strip pieces that no
  longer carry load.
- Next.js, closing 1,500 issues (<https://nextjs.org/blog/how-we-closed-1500-github-issues>): ground a
  sweep in the current code, not in age; queue closes; have a second agent argue for keeping.
- Community tools: Beads (hash ids, `bd defer --until`, garbage-collects closed issues after 90
  days), Backlog.md (an archive, one file per task, drafts as intake), Linear Triage (an inbox for
  filed items), CCPM (GitHub-assigned ids), and DeVault's essay against stale bots.
- They agree on five things: ids that can't collide, intake kept apart until accepted, closed items
  moved out of the working file, scheduling a machine can test, and review grounded in the current
  code.

## Proposal, for you to test and remake

1. **`check-backlog`**, a gate script shipped from the `standards` plugin. It fails on a duplicated
   id, an open item without a placement, a placement outside the closed vocabulary, a backticked
   repo path that no longer resolves, and an open item under a closed section. Each repo's gate and
   CI run it.
2. **An archive.** Done moves to `BACKLOG-ARCHIVE.md`, and Won't do stays in `BACKLOG.md` so an agent
   reads the rulings before it files.
3. **A closed placement vocabulary:** a milestone (a spec, a round, or a release), `on touch:
   <path>`, a named trigger, or unplaced. It matches the five sections above, and "after the
   release" is no longer accepted.
4. **`standards:log-issue`** assigns the next id from the file and the archive, and asks for a
   placement from the vocabulary. **`standards:backlog-sweep`** sweeps Unplaced first, sweeps a
   milestone's items at that spec's design (the scoped sweep it already has), and states its due
   rule where `check-backlog` can report it.
5. **`building-from-specs`:** `references/repo-files.md` describes `BACKLOG.md` and
   `BACKLOG-ARCHIVE.md` in the new shape, and `references/writing-a-spec.md` has a spec name the
   milestone it closes, so the scoped sweep finds its items. That skill changes through `claude-infra`.
6. **Adoption:** one task per repo that holds a `BACKLOG.md` (16 today: `~/.dotfiles`, and 907-life,
   aksailingclub-legacy, aksailingclub-org, approval-queue, cairn-cms, cairn-pub, cairn-themes,
   dubplate, ecxc-ski, household-it, phonebook, poplar, standards, survey, and workstation under
   `~/Projects/`). cairn-cms needs only the gate wiring, since its file is the pilot. A retired or
   maintenance-mode repo may only need its archive split. Decide that per repo.

## Where the pieces live

- `~/Projects/standards/plugins/standards/skills/log-issue/` and `.../backlog-sweep/`. The script
  ships beside them.
- `~/.dotfiles/claude/.claude/skills/building-from-specs/references/{repo-files,writing-a-spec}.md`.
- Each repo's gate: cairn-cms `cairn-build`, the sites `site-pass`, dotfiles `bash scripts/gate.sh`.
