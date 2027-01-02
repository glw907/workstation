# Writing a spec

A spec is the design Geoff approves. A fresh session builds each of its tasks without asking him anything, so the
spec has to answer what that session would have asked.

## Before the design

Read Anthropic's docs page for a mechanism before proposing one. Label each option documented, community (with
its source), assembled from documented pieces, or invented. Where a docs page makes a question go away, say so and
leave the question out.

When Geoff states a constraint, test what already exists against it and show him the result before designing
additions. A concern he repeats hasn't been answered, so stop designing and ask what was missed.

A session designing a replacement for a process asks, before it designs, whether that process should govern the
build.

After a task misses its bar, the next spec reads that task's final artifacts against the code and traces each
wrong claim to its source.

When a brainstorm ends in a written design, that design is the spec. Write it once, by this guide, and bring
it to Geoff once.

Before the scope of a round goes to Geoff, its author checks each candidate backlog item against the live files, and the scope names each item that is stale or already landed (Geoff, 2026-12-04).

## What a spec carries

A spec holds at most 600 words plus 300 a task, outside its done-item tables, with its evidence in a research file.
A task is a `Name:` line. Count after the last edit with `grep -v '^ *|' spec.md | wc -w`, which skips every table
row. Leave out filler and a summary that repeats a section. A one-task spec covers each point of this list in a line or
two, and each rule in this guide keeps to that size: a search is its command, its count, and the hits that change,
a label names its source, and each call Claude made is one sentence. Its goal gives each done item as one claim,
its command, and what that command prints today and when the item holds, with no commentary. A step another skill
owns is named and never restated. A point with nothing to say gets one line. A probe's output is quoted only where
a done item or a label rests on it. A fresh reader's finding is fixed where it lands, and the spec carries no
account of the read. Before the fresh reader sees the spec, the author cuts each sentence a builder would not miss.

- A header, above the first section, of `Initiative:`, `Status:`, and `Merge rule: deviation` lines, and an optional
  `Next:` line. `SKILL.md` "The deviation rule" says what the merge rule does. `Next:` names, from its repo's root,
  the one approved spec whose chain starts without asking Geoff once every task here has merged
  (`chains.md` "Closeout"). Leave it out when he has to decide between the two.
- The intent in Geoff's words, with goals, non-goals, and what would make the work a failure.
- The approaches considered, what each trades off, and the pick. The approaches include the plainest
  conventional one, and any other pick names the stated requirement that needs it (McKinley,
  <https://mcfunley.com/choose-boring-technology>).
- What happens when it goes wrong, and the number for each limit, with spend as a share of the weekly limit that `claude -p "/usage"` reads, for all models and for Fable, never in dollars.
- The published practice and vendor docs it draws on, with a label on each mechanism. Each label rests on a
  quoted source or on a probe and its output. Nothing says "expected".
- Each assumption that more than one task rests on, with its probe or source, so the least-proven one can be
  named.
- A file list that comes from searches. Each search is given with its hit count, and every hit is listed or
  dismissed.
- Each task's commands, read against the last 30 days of the denials log, so a refusal shows before the run.
- The tasks. Each has a goal, its files, the reviewers it needs, its minutes, the task it builds on when it has
  one, and who is trusted when it takes outside input. When a
  task dispatches a reader, the spec has it check each file:line the reader returns against the file before
  filing it.

  The heading of each task's section is followed by these lines, which Geoff approves with the spec:

  ```text
  Name: <the task's launch name>
  Files: `<glob>`, `<glob>`
  Parent: <the Name of the task it builds on, or none>
  ```

  `Files:` has backticked globs that cover every path the task will change. A file outside them stops no merge, but
  the merge's reviewer accounts for it. Four more lines are optional:

  - `Hold:` names by their `Name:` the other tasks, comma-separated, that must merge before this one launches, so
    two tasks that share a file never run side by side (`chains.md` "A tick" step 5).
  - `Wait:` says what Geoff wants to see before the merge, such as a new screen. The merge then waits for him.
  - `Publishes:` says what the task publishes, deploys, changes in live data, or can't undo. Without it, a build
    that does any of these waits for him.
  - `Exempt:` names, in backticked globs, the generated or fixture paths whose lines are counted apart.

  Write each on one line, since the script reads no second line. A new spec has no `Tier:` line, `Stops:` line, or
  `## Merge terms` section, which serve only pull requests the `Merge rule:` line doesn't govern.

  A change to a settings file, a guard hook, or the merge or launch script waits for Geoff even when the spec names
  it (`ALWAYS_WAIT` in `claude-show-merge` lists the files). A spec whose task names one tells him that its merge
  waits.

  Tasks run setup first, then the foundation every feature needs, then one phase per feature in priority order
  (Spec Kit, <https://github.github.com/spec-kit/>). A task that builds on nothing is Spec Kit's parallel mark,
  so a spec adds no other mark. A new project's first task is a walking skeleton: the thinnest build that carries
  one function end to end through every major part (Cockburn,
  <https://henricodolfing.com/2018/04/start-your-project-with-walking-skeleton.html>). Among tasks free to go
  next, the one resting on the least-proven assumption goes first.

  A chain's last task carries the repo's close checklist, when its pass skill or build skill has one, as steps and
  done items: the changelog, the migration notes, and the skill lines that the whole chain's work needs
  (cairn-cms #409). The closeout writes only records, so nothing after that task does this work.

  The author screens the spec's choices by `planning-a-system.md`, and each one that passes is a proposed
  record. Approval accepts it, and the first task writes it to the repo's `docs/decisions/`
  (<https://adr.github.io>) as `Accepted`, before the code that builds on it. A spec that adds a second way of
  doing a job has a task that retires the first. When a feature task must change code
  under a check's exclusion, the spec puts a task that changes no behavior right before it. That task
  restructures the code and removes the exclusion, and the feature task builds on it (Fowler's preparatory
  refactoring, <https://martinfowler.com/articles/preparatory-refactoring-example.html>).
- The calls Claude made, in one list Geoff can check.

A spec that adds a project, a service, or running infrastructure names where it runs and why, after weighing
Cloudflare against the Hetzner servers orpheus and ward: what fails together, what the host already carries,
cost, and how backup and restore cover it. It never defaults to the host at hand (Geoff, 2026-10-22).

A spec names the backlog milestone it closes. It runs the `standards:backlog-sweep` scoped sweep, which reads that
milestone's section and each On touch item whose path the spec's files match. The spec lists the verdicts, and
approving the spec approves those backlog edits (Geoff, 2026-10-27 and 2026-10-25). A full sweep never runs inside
a spec. When `check-backlog --due` prints an item, the spec carries one line telling Geoff a full sweep is due.

A test never cuts a release candidate (Geoff, 2026-11-09). A run that needs a published build publishes a
snapshot: a `dev` prerelease under a test dist-tag, with no GitHub release, rc tag, or changelog heading
(<https://github.com/changesets/changesets/blob/main/docs/snapshot-releases.md>).

## A task's goal

A goal lists what Geoff would see or run when the task is done. Each item can fail, and each names the command
or screenshot that shows it. Work a person reads names its voice standard, and a screen names its mockup, a
rendered page or image, never a text sketch.

Before approval, the author runs every check that can run on today's code and records the command and its output
beside the item. A good check is stable between two runs and fails today for the reason the task fixes. Most
checks nothing can meet show up here (Geoff, 2026-11-14).

A goal points at the skill section that owns a command and never copies its flags. A command line the goal must
carry is checked with `--help` that day. A spec names no command for a session to run until that command has been
run once in Claude Code. No goal says "ask Geoff".

A step Geoff will run is rehearsed from his login shell (`bash -lic`), never from a job's shell.

## Minutes

A task's minutes come from the measured minutes of like tasks, read with `task-report`, plus the waits of
everything the task drives: CI, timers, and idle limits. An outline is no source for an estimate. The goal's time
clause is twice those minutes. A task planned past 90 minutes is split in two. A session that long compacts
repeatedly, and each compaction rewrites its whole context.

## Before approval

A spec's start conditions are tested against the day's live sessions. A spec that changes another repo's work
names the sessions working there and reads that repo's STATUS on the day it is approved.

The author reads the repo's accepted decision records and its milestone list before writing. Two reads check the
spec before Geoff sees it, by `SKILL.md` "Models": a fresh reader with no context, whose brief names the records
and the list, and the short read. A new system's spec gets the two readers of `planning-a-system.md` first. The
fresh reader's questions are sorted into three piles: answered already, minor calls Claude makes and marks, and
questions only Geoff can answer.

The author runs `claude-chain-stops <spec> --repo <r>` and shows Geoff its output: each merge that waits for
him, in merge order, with the tasks that wait on it. A task it prints as `unknown` first gets a usable `Files:` line. A spec that
spans repos takes one run for each, read only for the tasks that build there.

A finding that changes what Geoff approved goes to him as one batched question at his sitting. A change of scope
is a new spec that he approves.

Before the readers, the author checks each row that covers several tasks, such as an untouched-files row or a shared
count, against the `Files:` line and done items of every task it covers. A row that forbids what a task needs gets an
exception there. A count that other work can move, such as the number of decision records, is never fixed: the row
says what must be present (Geoff, 2027-01-01).

An amendment adds an `Amended:` line to the header with the date and Geoff's words, or the merge's reviewer doesn't
count it for a pull request that is already open. After an amendment that changes a task's parent,
files, or `Wait:` line, run `claude-chain-stops` again and show Geoff any new wait.
