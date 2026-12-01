# Every backlog is sorted by when work happens, and a gate check keeps it that way

Status: approved by Geoff, 2026-11-30, with a full sweep after each adoption. Tasks 1, 2, and 6 to 10
merged by 2026-12-01. Tasks 3 to 5, the site adoptions, are deferred (Geoff, 2026-12-01).

The evidence is in `../research/2026-11-30-backlog-process.md`. The brief from `cairn-cms-43` is
`../research/2026-11-30-backlog-process-brief.md`.

## Intent

Geoff, 2026-11-30: "at the end of this we'll want a cleaned, organized, and useful backlog, and a
better process for keeping it that way." And: "Whatever we use should line up with our new
development process and Anthropic's guidance on the subject."

The cairn-cms sweep found what goes wrong today. Twelve items shared ids. 31 of 99 swept items
described deleted code. Done entries made up most of a 1,783-line file, placements like "after the
release" could not be tested, and 47 items had gone 90 days without a sweep. Every rule against these lives
in prose in `standards:log-issue` and `standards:backlog-sweep`, and nothing checks it.

- Goals: each repo's backlog takes the pilot's shape, a check in each gate holds the shape and the
  ids, and filing and sweeping follow it.
- Non-goals: GitHub Issues, a new backlog tool, and the four repos this spec skips.
- Failure: the check fails a task for a backlog line its work never touched, other than an id that
  two merges duplicated, or an adoption loses an item.

## Geoff's rulings

On 2026-11-30 he ruled that the process is workstation-wide and lands from the workstation repo. He
chose "By when work happens" and approved its five sections: `## Now`, `## Milestones` (an ordered
list, then one `###` per spec, round, or release), `## On touch`, `## Unplaced`, and `## Won't do`.
cairn-cms carries that shape since 278a0e313 (renumbered at 62222aa4b), and every open item there
ends with a `Placement:` line. This spec takes that file as its worked example.

## Approaches considered

1. **GitHub Issues**, the plainest conventional answer. The server assigns ids, and milestones and
   labels are built in. Geoff's ruling chose the file shape, and household-it, poplar, and others
   keep their Won't do rulings in the file an agent reads before it files.
2. **Prose rules only**, as today. The diagnosis above shows them lapsing.
3. **A file per repo with a gate check (the pick).** Anthropic: "If something has to happen every
   time, make it a hook, a deny rule, or a managed setting." A gate leg runs at every task.
4. **Beads**, with hash ids that can't collide. It is a new vendor, and it changes every id that
   commits and pull requests cite.

A PostToolUse hook was also weighed. It misses an edit made through `sed` or another session's
merge, which a gate sees.

## Mechanisms

`check-backlog` is a stdlib Python script, run as `python3 -I`, in the standards plugin's `bin/`.
A session finds it on `$PATH` while the plugin is enabled (probed 2026-11-30). Run from a repo
root, it reads `BACKLOG.md` and `BACKLOG-ARCHIVE.md`. The pilot's two files define the grammar. An
item runs from a top-level `- ` line to the next top-level `- ` line or heading, its id is the
`**#N**` that leads it, and every other line is ignored. Each fault prints `file:line: fault`, and
the script exits 1 on any. It fails on each of these:

1. A leading id that appears twice across the two files. A citation such as `renumbered from #M`
   is not an id.
2. In `BACKLOG.md`, a `##` section other than the five, a missing one, or the five out of order.
3. An open item outside `## Won't do` whose last line is not one `Placement:` line with the
   vocabulary `now`, `milestone <name>`, `on touch` plus one path in code marks, `trigger <event>`,
   or `unplaced`. The placement must match its section: `now`, `unplaced`, and `on touch` sit under
   their namesakes, a trigger under `## On touch`, and `milestone <name>` under the `###` whose text
   is exactly the name. Won't do entries take the pilot's form and no placement.
4. A `- [x]` item in `BACKLOG.md`, or a `- [ ]` item in the archive.
5. A `###` under `## Milestones` that the ordered list doesn't name, or the reverse.
6. An `on touch` path, taken literally from the repo root, that names no file or directory on disk.
   A trailing slash marks a directory.

Every fault but a duplicate id comes from a change to the two files or, for the sixth, from the
task's deletion, since the default branch passed the same check when it merged. A citation of
deleted code elsewhere in an item is the sweep's job, which grounds each item in the current code.

A repo with no `BACKLOG-ARCHIVE.md` hasn't adopted yet. The script prints `not adopted` and exits
0, so the order in which gates gain the leg doesn't matter.

Two flags report and never fail, adopted or not. `--next-id` prints one more than the highest id
in both files in the working tree and on every local and remote-tracking branch, with no fetch.
`--due` prints each Unplaced item whose newest ISO date mark (filed, `swept`, or `renumbered from`)
is more than 30 days old, and an item with no date. A full sweep is due when it prints any.

A leg in a script that CI runs takes the skip form:
`if command -v check-backlog >/dev/null; then check-backlog; else echo 'check-backlog: not on PATH, skipped'; fi`.
CI and a plain terminal pass. A gate string in a skill runs only in a session, where the plugin is on
`$PATH`, so it calls `check-backlog` bare.

Mechanism labels: the gate check is documented (Anthropic, above). The archive is community
practice (Backlog.md's archive, Beads' compaction). Unplaced as an inbox is community practice
(Linear Triage). The id scan across branches and the age-based due rule are invented, and the research file holds their probes.

## When it goes wrong

A task that deletes or renames the path of an On touch item fails its gate. That is the item
firing: the task folds the item or moves it to Unplaced. This edit, and the renumbering below, may
touch `BACKLOG.md` outside a task's `Files:` line, and the pull request names it under
`## Decisions`.

Two sessions can file the same id when neither has committed, or two hosts before either fetches.
The duplicate check then fails the next gate on the default branch, and that task gives the item
that merged second a new id with the pilot's `renumbered from` mark, one line. The 12 cairn-cms collisions came from
committed branches on one host, which `--next-id` reads.

The plugin auto-updates from main, so a host can hold an older `check-backlog` for a while. A rule
change reaches every repo at once, and its pull request runs the pilot fixture first.

Adoption puts every item without a milestone in Unplaced, so `--due` prints items in each adopted
repo until a full sweep places them. Old citations of deleted code wait for the same sweep: 65 in
poplar, 21 in `dubplate`, 6 in `~/.dotfiles`, 3 in household-it, and 0 in the pilot.

## Files and searches

Searches run 2026-11-30 over standards (worktrees under `.claude/worktrees/` dismissed) and
`~/.dotfiles` (outside `docs/`, `BACKLOG.md`, and `evals/`), for `## Done`, `default_priority`,
`swept`, `BACKLOG-ARCHIVE`, `## High`, and `backlog-sweep`:

- standards: `log-issue/SKILL.md` (8 lines), `backlog-sweep/SKILL.md` (6), `BACKLOG.md`, and
  `.claude/project-tracking.json`. Both skills change. The config keeps `default_priority`, which
  `log-issue` comes to ignore.
- `~/.dotfiles`: `writing-a-spec.md:89` changes. `.claude/project-tracking.json` stays.
  `docs/record/2026-09-28-claude-infra-audit.md` is a record and stays.
- `repo-files.md:9`, the `BACKLOG.md` row, changes. `site-pass/SKILL.md:23-26` and
  `cairn-pass/SKILL.md:25` hold the gate strings.

## Commands and refusals

The tasks run `python3 -I`, `git`, `grep`, `wc`, the repo gates, `check-backlog`, and
`gh pr create`. The 30-day denials log holds no denial of any of these. Its one standards row is a
`git switch` in the main checkout, and each task works in a worktree that Claude Code makes for it.

## Live sessions

`dubplate` has two working sessions today, `dubplate-30` and `new-records`. Each launch runs
`claude-worktree-busy` on its repo first and waits while it exits 1.

## Tasks

Stops: `check-backlog`, Geoff's merge. Every other task waits on it. After it, `process`,
`adopt-dubplate`, `adopt-household-it`, `adopt-poplar`, `adopt-survey`, and `adopt-cairn-themes` are
Ask, and one answer can merge them all. Nothing waits on them. The three site adoptions are Show.

Each task runs from its repo's main checkout. `check-backlog` runs in `~/Projects/standards`,
`process` in `~/.dotfiles` (`glw907/workstation`), and each `adopt-<repo>` in `~/Projects/<repo>`
(`glw907/<repo>`). household-it is private and its Actions never start, so its local gate,
`bash scripts/check.sh < /dev/null` on the branch's last commit, stands in for CI.

### Task 1: the check and the two skills

Name: check-backlog
Tier: ask
Files: `plugins/standards/bin/check-backlog`, `tests/**`, `plugins/standards/skills/log-issue/**`, `plugins/standards/skills/backlog-sweep/**`, `BACKLOG.md`, `BACKLOG-ARCHIVE.md`, `.github/workflows/validate.yml`
Parent: none

In standards:

1. Write `check-backlog` as described in Mechanisms, with `tests/check-backlog-test.sh` beside
   the other shell tests. It runs each fault against a small fixture. One fixture is the pilot's two
   files at 62222aa4b, which pass in a temporary tree that holds their 33 On touch paths.
2. `log-issue`: the next id comes from `check-backlog --next-id`. It asks for a placement in place
   of a priority, files under the section the placement names, and defaults to Unplaced when it asks
   nothing. In a repo that hasn't adopted, it appends the item with its `Placement:` line to the
   first section. Closing moves the item to the top of the archive. The priority commands and the 50-item
   archive note go, and it ignores a leftover `default_priority`.
3. `backlog-sweep`: a full sweep is due when `check-backlog --due` prints an item. It sweeps
   Unplaced first and runs as a separate session, never beside a scoped sweep. This answers
   workstation #93, which task `process` archives.
   A scoped sweep also reads the spec's milestone section and each On touch item whose path the
   spec's files match. A keep verdict names a placement, `done` and `duplicate` move to the archive, and the
   90-day `swept` rule goes.
4. Adopt standards by "Adoption steps" below, from a count of 3. `validate.yml` gains two steps:
   `bash tests/check-backlog-test.sh`, and `python3 -I plugins/standards/bin/check-backlog`, bare.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/check-backlog-test.sh` | none | pass |
| 2 | the script by path, in `git -C ~/Projects/cairn-cms archive origin/main` extracted to a temporary folder | none | `ok`, or each fault listed in the pull request |
| 3 | the script by path, in this worktree | none | `ok` |
| 4 | `grep -cE '## (High\|Medium\|Low)' plugins/standards/skills/log-issue/SKILL.md` | `4` | `0` |
| 5 | `grep -c '90 days' plugins/standards/skills/backlog-sweep/SKILL.md` | `1` | `0` |
| 6 | CI on the pull request | green | green |

Reviewer: `standards:diff-reviewer`. Minutes: 70, from `dubplate#40` (a check script with tests, 35
measured) plus the two skill edits and review. Time clause: 140. Model: Opus at medium.

### Task 2: the process text and the workstation's adoption

Name: process
Tier: ask
Files: `claude/.claude/skills/building-from-specs/references/**`, `claude/.claude/skills/site-pass/SKILL.md`, `claude/.claude/skills/cairn-pass/SKILL.md`, `scripts/check.sh`, `BACKLOG.md`, `BACKLOG-ARCHIVE.md`
Parent: check-backlog

In `~/.dotfiles`, through `claude-infra`:

1. `repo-files.md`: the `BACKLOG.md` row names the five sections and the `Placement:` line. A new
   `BACKLOG-ARCHIVE.md` row holds closed items. "Rules a tool can check" names `check-backlog` as
   the leg every gate carries.
2. `writing-a-spec.md:89`: a spec names the milestone it closes, its scoped sweep reads that section
   and the On touch items its files match, and a due full sweep goes in the spec as one line for
   Geoff.
3. The gate strings in `site-pass` and `cairn-pass` gain `&& check-backlog`, bare.
4. `scripts/check.sh` gains a `backlog` leg that runs on every change, in the skip form.
5. Adopt `~/.dotfiles`, and archive #93 as done by task `check-backlog`.

When the plugin on this host predates the parent's merge, run the script by path from
`git -C ~/Projects/standards show origin/main:plugins/standards/bin/check-backlog`, saved to a
temporary file.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -c 'BACKLOG-ARCHIVE' claude/.claude/skills/building-from-specs/references/repo-files.md` | `0` | `1` or more |
| 2 | `grep -c 'check-backlog' claude/.claude/skills/site-pass/SKILL.md claude/.claude/skills/cairn-pass/SKILL.md` | `0` each | `1` or more each |
| 3 | `bash scripts/check.sh --plan` lists `backlog` | no | yes |
| 4 | the item count of "Adoption steps" | the count at start (130 on 2026-11-30) | the same |
| 5 | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 40, from #286 `process-text` (23 measured) plus the
leg and the migration. Time clause: 80. Model: Opus at medium.

### Adoption steps

Each adoption task runs these in its repo, records the item count first with
`grep -c '^- ' BACKLOG.md`, and runs nothing else:

1. Move every `[x]` item and every Done entry to `BACKLOG-ARCHIVE.md`, newest first, in the pilot's
   form.
2. Rewrite the open sections as the five. An item tagged for a milestone goes under its `###`.
   Every other open item goes to Unplaced in the order High, Medium, Low, then any other section,
   keeping file order within each. Existing Won't do entries move unchanged into `## Won't do`.
3. Give each item the bold `**#N**` form, an id from `--next-id` where it has none, and its
   `Placement:` line. Copy the pilot's header blockquote.
4. Where the task's section names a gate script, add the leg in the skip form of Mechanisms.

Done items for each: `check-backlog`, run by itself, prints `ok`, the same grep over both files sums
to the count before, and the repo's gate passes. The pull request lists each id it gave.

### Task 3: ecxc-ski

Name: adopt-ecxc-ski
Tier: show
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`
Parent: check-backlog

Count today: 43. Minutes: 15. Time clause: 30. Model: Sonnet at medium.

### Task 4: aksailingclub-org

Name: adopt-aksailingclub-org
Tier: show
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`
Parent: check-backlog

Count today: 13. Minutes: 10. Time clause: 20. Model: Sonnet at medium.

### Task 5: cairn-pub

Name: adopt-cairn-pub
Tier: show
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`
Parent: check-backlog

Count today: 1. Minutes: 10. Time clause: 20. Model: Sonnet at medium.

### Task 6: `dubplate`

Name: adopt-dubplate
Tier: ask
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`, `scripts/check.sh`
Parent: check-backlog

The nine milestones under "Milestones to 0.8" become the ordered list, with their notes kept above
it. Each becomes a `###` that holds the items tagged `#milestone:<name>`, and `## Later` goes to
Unplaced. The leg goes in `scripts/check.sh`. Count today: 195.
Minutes: 35. Time clause: 70. Model: Sonnet at medium.

### Task 7: household-it

Name: adopt-household-it
Tier: ask
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`, `scripts/check.sh`
Parent: check-backlog

The leg is one more `leg()` in `scripts/check.sh`. Count today: 91. Minutes: 25. Time clause: 50.
Model: Sonnet at medium.

### Task 8: poplar

Name: adopt-poplar
Tier: ask
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`, `scripts/gate.sh`
Parent: check-backlog

`## Someday` goes to Unplaced after the High items. The leg goes in `scripts/gate.sh`, ahead of its
`exec`. Count today: 79. Minutes: 25. Time clause: 50. Model: Sonnet
at medium.

### Task 9: survey

Name: adopt-survey
Tier: ask
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`, `scripts/gate`
Parent: check-backlog

The leg goes in `scripts/gate`. Count today: 10. Minutes: 15. Time clause: 30. Model: Sonnet at
medium.

### Task 10: cairn-themes

Name: adopt-cairn-themes
Tier: ask
Files: `BACKLOG.md`, `BACKLOG-ARCHIVE.md`
Parent: check-backlog

No gate exists until its S1, which `repo-files.md` then tells to carry the leg. Count today: 4.
Minutes: 10. Time clause: 20. Model: Sonnet at medium.

## The full sweep after adoption

Geoff ruled on 2026-11-30 that each adoption is followed by a full sweep. Once a repo's adoption
merges, the session Geoff talks to launches `standards:backlog-sweep` there as a separate session,
outside any task. It places each Unplaced item or proposes it for Won't do, and it ends in a triage
list for Geoff. His answers land as one pull request in that repo.

## Repos left as they are

907-life's remote is archived. aksailingclub-legacy retires at the club cutover, and cc-desk replaces
approval-queue. `phonebook` is in maintenance mode and adopts at its next feature task. Each prints
`not adopted` and passes. cairn-cms is the pilot and needs only task 2's gate string.

## Backlog sweep

Workstation #93 folds into `check-backlog`. cairn-cms #529 was closed into this spec by the pilot's
sweep. `dubplate` #174, workstation #115, and nine items that name a backlog in passing stay open. The
research file lists them.

## Decision records

The research file holds seven proposed records, which approval accepts, and the two planning
readers' paragraphs on weight, beside what the draft cut: a fault on citations of deleted code in
item bodies, and an `--on-touch` flag.

1. A gate leg holds the backlog's shape.
2. `--next-id` scans every branch, in place of a lock file or hash ids.
3. Closed items live in `BACKLOG-ARCHIVE.md`, whose presence marks adoption.
4. Each open item ends with one `Placement:` line that matches its section.
5. An On touch path must resolve.
6. The full sweep is due by Unplaced age, which replaces the 90-day `swept` rule.
7. The leg skips where the script is off `$PATH`, so CI enforces it only in standards.

Screened out: the stdlib Python form, the gate leg over a hook, the tiers, the archive's growth, and
the `not adopted` exit.

## Calls made

- A split item's open half takes a new id. The pilot renumbered #489 and #540 that way at 62222aa4b.
- Adoption moves items mechanically and leaves placing them to a full sweep.
- `log-issue` ignores `default_priority`, so the site tasks touch no `.claude/` file and stay Show.
