# Restore the planning-miss record the monthly review reads

## Brief

Each month this review collects the `## Planning misses` sections from merged pull requests and turns
the repeated ones into rules. That section belonged to the old pass process. When
`building-from-specs` replaced it on 2026-11-22, the pull request format dropped the section, and
only 3 of the 98 pull requests merged since then carry one. The four miss designs this month all
come from November's earlier pull requests. Next month the prune has almost nothing to read.
The review's prompt also still sends its proposals to two files that no longer exist. This design
restores a one-line record and repoints the prompt. Approving it starts one task with a pull request
and an evaluation rerun.

## Gap

- `claude/.claude/skills/building-from-specs/SKILL.md:166-176` lists the pull request body's
  sections. None records what the spec should have said.
- `docs/model-review/prompt.txt:37-42` reads `## Planning misses` entries and proposes each rule as
  an edit to `pass-core/references/planner.md` or the standards `plan-reviewer` agent. Both are
  retired. It also says both files "sit at their word caps", which no longer applies.

## Evidence

A search of glw907's pull requests merged since 2026-11-09 (`gh search prs --owner glw907
--merged-at ">=2026-11-09" --limit 1000`) returned 422. Of those, 163 carry the section. Of the 98
merged after 2026-11-22, three carry it.

## Proposed change

1. In `SKILL.md`'s pull request list, add after `## Decisions`: "`## Planning misses`: each thing the
   spec should have said, one line each, naming the line of `references/writing-a-spec.md` it would
   change. Leave the heading out when there is none." The line adds about 35 words.
2. In `prompt.txt`, point the proposals at
   `claude/.claude/skills/building-from-specs/references/writing-a-spec.md` and drop the word-cap
   sentence. Keep the rule that each proposal names the line it replaces.
3. Rerun the skill's evaluations on the three models before the pull request.

The other reading is to retire the prune step and lean on each task's review verdict. That loses the
only place a miss is written down in the builder's words, which is where this month's four rules
came from.

## Audit findings taken

None. Neither audit read the review's prompt.
