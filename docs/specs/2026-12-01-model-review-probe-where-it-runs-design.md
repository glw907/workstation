# Run a spec's probes where the work runs

## Brief

A spec's probes keep passing in the author's shell and failing where the task runs. The usual
places are a service unit's PATH, a fresh worktree, CI, or the browser. Twelve merged pull requests
report it. `writing-a-spec.md` asks for this only for a step Geoff runs. This design widens that one
line to every probe and rehearsal. Approving it starts one task with a pull request and an
evaluation rerun.

## Gap

`claude/.claude/skills/building-from-specs/references/writing-a-spec.md:111` reads:

> A step Geoff will run is rehearsed from his login shell (`bash -lic`), never from a job's shell.

`SKILL.md` asks a build to prove its claims "in the environment where it will run". That covers the
build, not the probes the spec records before approval.

## Evidence

The planning misses in pull requests merged since 2026-11-09:

- cc-desk#16: "The plan's service `PATH` omitted `~/.local/bin`, where Geoff's hooks
  (`claude-launch-guard`) live, so a launch from the timer fails every Bash call."
- The same miss in cc-desk#23, #26; cairn-cms#168, #170, #173, #201, #208, #249; dubplate#15;
  approval-queue#24; and workstation#222.

Pull requests are at `https://github.com/glw907/<repo>/pull/<number>`.

## Proposed change

1. Replace line 111 with: "A probe or rehearsal runs where the work runs: a fresh worktree, CI,
   a service unit's PATH, the browser, or, for a step Geoff runs, his login shell (`bash -lic`)."
2. Rerun the skill's evaluations on the three models before the pull request.

The swap removes the old line, so the guide grows by about 15 words.

## Audit findings taken

None. The audits graded wording, and this is a missing rule.
