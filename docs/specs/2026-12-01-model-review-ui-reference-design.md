# Give screen work a mockup and its longest content

## Brief

Screens built from a text sketch shipped with the wrong page shell or broke on long content, and a
later pull request fixed them. Six merged pull requests report it. `writing-a-spec.md` asks work a
person reads to name its voice standard but asks nothing of a screen. This design adds the screen's
half to that sentence. Approving it starts one task with a pull request and an evaluation rerun.

## Gap

`claude/.claude/skills/building-from-specs/references/writing-a-spec.md:101` ends:

> Work a person reads names its voice standard.

No line in the skill or its references asks for a rendered reference or a test at the longest
content.

## Evidence

The planning misses in pull requests merged since 2026-11-09:

- approval-queue#18: "The design left the report page's markup to the builder with a text sketch
  and no rendered prototype". The page shipped with the wrong shell and no notes margin.
- The same miss in approval-queue#14; cc-desk#7, #25; and cairn-cms#186, #204.

Pull requests are at `https://github.com/glw907/<repo>/pull/<number>`.

## Proposed change

1. Replace that sentence with: "Work a person reads names its voice standard, and a screen names its
   mockup, the build task for each region of it, and the longest content each region holds."
2. Rerun the skill's evaluations on the three models before the pull request.

The swap removes the old sentence, so the guide grows by about 20 words.

## Audit findings taken

None. The audits graded wording, and this is a missing rule.
