# Backlog process: evidence

Evidence for `docs/specs/2026-11-30-backlog-process-design.md`. The brief from `cairn-cms-43` is
`2026-11-30-backlog-process-brief.md` beside this file.

## The pilot, cairn-cms 278a0e313

The reorganization cut `BACKLOG.md` from 1,783 lines to 587, and `BACKLOG-ARCHIVE.md` holds 1,295.
The 150 open items sit under `## Now`, `## Milestones` (five `###` sections: delete, surface, setup
design, theme rounds, release), `## On touch`, `## Unplaced`, and `## Won't do`. Each open item
ends with one line `  Placement: <x>.`, and the placements count as follows.

| Placement | Items |
| --- | --- |
| `milestone <name>` | 78 |
| `on touch <path>` | 33 |
| `trigger <event>` | 20 |
| `unplaced` | 14 |
| `now` | 5 |

The format facts, from `cairn-cms-43` on 2026-11-30:

- An item is `- [ ] **#N** Title` with tags in code marks and `*(YYYY-MM-DD)*`, then an optional
  `*(swept YYYY-MM-DD)*` and, on 12 items, `*(renumbered from #M, YYYY-MM-DD)*`. Body lines are
  indented two spaces, and the item's last line is its placement.
- An On touch placement is `Placement: on touch` and one repo path in code marks. A trailing slash marks a
  directory prefix. A trigger is `Placement: trigger <event>` and also sits under `## On touch`.
- The ordered list under `## Milestones` runs `1. \`delete\`: ...` to `5. \`release\`: ...`. The
  name in code marks equals its `###` heading and its `milestone <name>` placement.
- 74 of 76 Won't do entries keep their id as `- **#N** Title: reason (Owner, YYYY-MM-DD)`. The other
  two read `- **Accepted residual (#247):** ...` and own no id.
- The archive holds 343 entries `- [x] **#N** ... *(filed → closed)*`, newest first, each with an
  indented proof line (`Done:`, `done:`, or `duplicate`).

A probe of 278a0e313 (a stdlib Python reader, run 2026-11-30) found:

- Two ids in both files, from split items: #489 (`BACKLOG.md:348`, archive `:34`) and #540
  (`BACKLOG.md:459`, archive `:31`). The pilot renumbered the open halves to #597 and #598 at
  62222aa4b, so no id now repeats.
- No citation of deleted code outside Unplaced and Won't do, by the probe below.
- All 33 `on touch` paths resolve in the tree.

## The backlogs today

Counted 2026-11-30 from each main checkout. "Open" counts `- [ ]` lines, "Done" counts `- [x]`.

| Repo | Lines | Open | Done | Notes |
| --- | --- | --- | --- | --- |
| `~/.dotfiles` (workstation) | 399 | 61 | 61 | High, Medium, Low, Won't do, Done |
| `dubplate` | 836 | 122 | 70 | ids as `- [ ] #199`, `#milestone:<name>` tags, a numbered "Milestones to 0.8" list |
| household-it | 247 | 60 | 31 | private; local gate `scripts/check.sh` |
| poplar | 307 | 27 | 52 | High, Someday, Medium; some `[x]` in open sections |
| ecxc-ski | 140 | 9 | 34 | |
| aksailingclub-org | 76 | 13 | 0 | |
| survey | 37 | 7 | 3 | gate `scripts/gate` |
| standards | 28 | 2 | 1 | no gate script; CI `validate.yml` |
| cairn-themes | 19 | 2 | 2 | no gate until its S1 |
| cairn-pub | 9 | 1 | 0 | |
| aksailingclub-legacy | 72 | 29 | 1 | retires at the club cutover |
| approval-queue | 333 | 8 | 71 | cc-desk replaces it |
| `phonebook` | 85 | 3 | 0 | maintenance mode (Geoff, 2026-11-01); items carry no ids |
| 907-life | 35 | 5 | 0 | its remote is the archived `glw907/907-life-legacy` |

Adoption counts every top-level `- ` line, since some items carry no id: poplar has 79 such lines
against 64 ids, and cairn-themes 4 against 2. The other eight repos count the same either way.

`~/Projects/workstation` is a symlink to `~/.dotfiles`, so the brief's 16 repos are 15. No repo but
cairn-cms holds a `BACKLOG-ARCHIVE.md`, and a bold-id grep finds no duplicate within any one file.

## Citations of deleted code, probed

A first draft made a dead path a gate fault: a repo-relative path in code marks that git once
tracked and the tree no longer holds. Both planning readers named it the likeliest failure, since
`git log --all` reads every branch and a task would fail for a deletion another merge made, so the
draft cut it. The counts below size the work a full sweep inherits. Run over the open sections on
2026-11-30:

| Repo | Live | Once tracked, now gone | Never tracked |
| --- | --- | --- | --- |
| `~/.dotfiles` | 44 | 6 | 15 |
| `dubplate` | 107 | 21 | 17 |
| household-it | 61 | 3 | 8 |
| poplar | 28 | 65 | 39 |

The "never tracked" column holds planned files (`scripts/checks/run.mjs`), package names
(`@sveltejs/kit`), and words with a slash (`try/finally`), so flagging them would be noise. Poplar's
65 trace to one rewrite commit, `041eb329`. Listing every deleted path takes 0.40 s on cairn-cms
(3,785 paths) and 0.13 s on `dubplate` (404).

The next-id scan reads `BACKLOG.md` from every local and remote-tracking branch. On `dubplate` (5
refs) it took 0.026 s and found 199 as the highest id.

## Gates and tiers

| Repo | Gate | Where the leg goes |
| --- | --- | --- |
| cairn-cms | `cairn-run-gate 'npm run lane:fast -- --range <base>..HEAD'` (cairn-pass) | the gate string in `cairn-pass` |
| sites | `npm run check` (site-pass table, `SKILL.md:23-26`) | the gate column in `site-pass` |
| `~/.dotfiles` | `bash scripts/gate.sh`, which runs `scripts/check.sh` | a `check.sh` leg |
| `dubplate` | `scripts/check.sh` | a `check.sh` leg |
| household-it | `scripts/check.sh` with `leg()` functions | a leg |
| poplar | `scripts/gate.sh`, `exec cairn-run-gate 'make check'`; CI runs `make check` | `gate.sh` |
| survey | `scripts/gate` | `scripts/gate` |
| standards | none; CI `.github/workflows/validate.yml` | a CI step |

`claude-show-merge --ask-only` on 2026-11-30: the site repos list `scripts/**`, `.claude/**`, and
`CLAUDE.md`, and `BACKLOG*.md` matches none of them. standards lists `scripts/**` and
`plugins/standards/bin/**`. workstation lists `building-from-specs/**`, `cairn-pass/**`,
`site-pass/**`, `scripts/**`, and `dotfiles-pass/**`. `dubplate` and household-it list `scripts/**`.
poplar, survey, and cairn-themes have no list, so every task there is Ask.

`$PATH` in a session holds
`~/.claude/plugins/cache/glw907-standards/standards/eef95721e879/bin`, the standards plugin's `bin/`
(probe 2026-11-30). `kitty-headless-shot` already ships there. `claude-tooling.md` says the plugin
"auto-updates from main".

## Sources

- Anthropic, best practices (<https://code.claude.com/docs/en/best-practices>): "If something has
  to happen every time, make it a hook, a deny rule, or a managed setting." And: "`CLAUDE.md` is for
  guidelines, and Claude is allowed to decide a guideline doesn't apply."
- Anthropic, effective harnesses
  (<https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents>): "We prompt
  coding agents to edit this file only by changing the status of a passes field". The prompt, not a
  tool, enforces it.
- Anthropic, harness design (<https://www.anthropic.com/engineering/harness-design-long-running-apps>):
  "re-examine a harness, stripping away pieces that are no longer load-bearing to performance".
- Next.js (<https://nextjs.org/blog/how-we-closed-1500-github-issues>): "inactivity turned out to be
  a poor stand-in for relevance". "The agent put its results into the Close Queue for us to review".
  "For scores of 80 or higher, a second agent looks for evidence that the issue should stay open".
- Beads: "Hash-based IDs (`bd-a1b2`) prevent merge collisions in multi-agent/multi-branch
  workflows". It has `bd defer --until`, and compaction "summarizes old closed tasks".
- Backlog.md: "every task is a plain `.md` file", and "`backlog task archive` moves it off the
  board".

## Scoped sweep

Open items naming `log-issue`, `backlog-sweep`, `BACKLOG`, `repo-files.md`, or `writing-a-spec.md`
across the 15 repos, 2026-11-30:

| Item | Verdict | Why |
| --- | --- | --- |
| workstation #93, move the due full sweep out of the design | fold | task `check-backlog` makes a due full sweep a separate session |
| cairn-cms #529, an id uniqueness check | already closed into this spec by the pilot sweep | |
| `dubplate` #174, a full sweep is due | keep | `dubplate`'s own sweep; its adoption puts the items in Unplaced |
| workstation #115, monthly review; specs run long | keep | not about backlogs |
| workstation #11, #14, #88, #90, #119; cairn-cms #374, #572, #596; survey #9 | keep | each names a backlog only in passing |

## Other probes

- `writing-a-spec.md:89` already says "never a due full sweep", while `backlog-sweep/SKILL.md:21-23`
  still runs a due full sweep "beside the scoped one". #93 is that disagreement.
- `log-issue/SKILL.md:112-113` numbers from the highest id in the one file. `:225-226` suggests an
  archive past 50 items.
- `repo-files.md:9` holds the `BACKLOG.md` row.
- Measured minutes: workstation tasks 4 to 43 (`task-report --repo workstation`, median 19 over 18).
  `dubplate#40`, a check script with tests, took 35 against a plan of 90.
- The denials log (`~/.local/state/claude-denials.jsonl`, 30 days) holds no denial of `python3 -I`,
  plugin `bin/` scripts, or backlog edits. One denial was a `git switch` in the standards main
  checkout, which a task's worktree avoids.

## What the planning readers found

The screen and pre-mortem readers read the first draft on 2026-11-30. Both named the dead-path fault
as the likeliest failure, and the draft cut it with the `--on-touch` flag. Their paragraphs on weight,
quoted in full:

> Screen: "The stated purpose is a clean backlog that stays clean. Ids, sections and closed items
> moved to the archive would cover most of the diagnosed faults. The spec goes further and bolts on
> three invented gate rules (dead paths through `git log --all`, on-touch path existence, and
> placement matching its section) plus a cross-branch id scan. Those rules turn backlog prose into a
> build-breaking dependency on the repo tree and on other branches' history. Twice they contradict
> the spec's own Failure criterion: the duplicate on the default branch, and deletions merged by
> others. Making rules 6 and 7 report-only (`--due`-style) would hit the same faults without failing
> unrelated work. Shipping through `$PATH` while skipping CI also leaves an enforcement gap that a
> vendored, pinned copy would close."

> Pre-mortem: "The stated purpose is a clean, ordered Markdown to-do list. The design builds much
> more: seven fault classes; a git-history scan across all branches; a cross-branch id allocator; a
> placement vocabulary that has to match section headings; an ordered milestone index cross-checked
> against `###` headings; three report flags. All of it becomes a hard gate in nine repos, two of
> which hold 1 and 2 items. Three of the mechanisms are self-described as invented. GitHub Issues, the
> conventional answer, was set aside because of a ruling, not because it was weighed on merit. Only
> faults 1 to 5 are needed to stop the problems the sweep found. Faults 6 and 7 and the cross-branch
> scan are where the cost and the false failures come from."

The screen reader screened out the stdlib Python form, the gate leg over a hook, `log-issue`
ignoring `default_priority`, the tiers, the archive's growth, and the `not adopted` exit.

## Decision records

Each record is `Proposed`, and Geoff's approval of the spec accepts it.

### 0001: a gate leg holds the backlog's shape

- Status: Proposed.
- Context: the prose rules in `log-issue` and `backlog-sweep` lapsed (the diagnosis in the spec).
- Decision: `check-backlog`, a stdlib Python script in the standards plugin, runs as a leg of each
  repo's gate. Options weighed: prose rules (the plainest), a PostToolUse hook, GitHub Issues, and
  Beads.
- Consequences: one script and one leg a repo to hold. Undoing it removes the legs. The pilot
  fixture in task `check-backlog` is the evidence.

### 0002: ids come from a scan of every branch

- Status: Proposed.
- Context: 12 cairn-cms ids collided across branches on one host.
- Decision: `--next-id` reads both files on every local and remote-tracking branch. Options weighed:
  the highest id in the one file (the plainest, today's rule), a lock file, hash ids, and server ids.
- Consequences: 0.026 s a call on `dubplate`. Ids filed on two hosts before a fetch, or in two
  uncommitted sessions, still collide, and the duplicate fault catches them. Undoing it is one
  function. Both readers called the scan extra cost; the author kept it because it reads exactly
  where the 12 collisions came from.

### 0003: closed items live in `BACKLOG-ARCHIVE.md`

- Status: Proposed.
- Context: Done entries made up most of the 1,783-line pilot file.
- Decision: closing moves an item to the archive, newest first, and the archive's presence marks a
  repo as adopted. Options weighed: a Done section (the plainest, today's form) and deleting closed
  items, which loses the ids commits cite.
- Consequences: the archive grows without bound, and the readers judged that far off. Undoing it
  merges two files.

### 0004: each open item ends with one `Placement:` line

- Status: Proposed.
- Context: "after the release" could not be tested, and every repo will copy the line's form.
- Decision: the vocabulary is `now`, `milestone <name>`, `on touch` plus a path, `trigger <event>`,
  and `unplaced`, and the placement must match its section. Options weighed: the section alone (the
  plainest) and free text.
- Consequences: the line is redundant with the section, and the check makes the two agree. Undoing it
  deletes one line an item.

### 0005: an On touch path must resolve

- Status: Proposed.
- Context: an On touch item names the path whose change should fire it.
- Decision: a path that matches nothing fails the gate. Since the default branch passed, only the
  task that deletes or renames the path fails, which is the item firing. Options weighed: no check
  (the plainest) and a report-only flag, which the screen reader proposed.
- Consequences: a rename costs one line in the item. Undoing it makes the fault a report.

### 0006: the full sweep is due by Unplaced age

- Status: Proposed.
- Context: the 90-day `swept` rule lapsed on 47 cairn-cms items.
- Decision: `--due` prints Unplaced items whose newest date mark is over 30 days old. Options
  weighed: today's 90-day rule (the plainest), a schedule, and a cap on Unplaced, which the
  pre-mortem reader proposed.
- Consequences: adoption puts most items in Unplaced, so every adopted repo is due at once, until a
  full sweep places them. The spec asks Geoff whether adoption includes that sweep.

### 0007: the leg skips where the script is off `$PATH`

- Status: Proposed.
- Context: CI and a plain terminal lack the plugin, and a host can hold an older one.
- Decision: the leg prints a skip line and passes there. Options weighed: fail off `$PATH` (the
  plainest), and a vendored, pinned copy in each repo, which the screen reader proposed.
- Consequences: only standards' CI enforces the check. Every backlog edit happens in a Claude Code
  session, where the leg runs. A vendored copy would drift in nine repos. Undoing it is one line a
  leg.
