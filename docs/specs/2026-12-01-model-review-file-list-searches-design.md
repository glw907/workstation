# Make a spec's file searches cover tests and copies

## Brief

The most common planning miss since the November review is a task whose file list left out a file
that pins a changed name. The file is usually a test, a check's data file, a generated mirror, or a
vendored copy. The build then finds it red at the gate and adds it outside the spec. Twenty-six merged
pull requests report it. `writing-a-spec.md` asks for a file list from searches but never says what
the searches must cover. This design swaps one bullet for one that does. Approving it starts one task
with a pull request and an evaluation rerun.

## Gap

`claude/.claude/skills/building-from-specs/references/writing-a-spec.md:44-45` reads:

> A file list that comes from searches. Each search is given with its hit count, and every hit is
> listed or dismissed.

A search over the source tree meets that rule and still misses the test that asserts the old name.

## Evidence

The planning misses in pull requests merged since 2026-11-09:

- cairn-cms#188: "T4's file list omitted `sveltekit-barrel-prune.test.ts`; T8's omitted
  `check-surface-leaks.json`; T1's omitted the reproductions story and the golden-path spec."
- The same miss in cairn-cms#175, #177, #179, #180, #181, #186, #195, #207, #250, #251, #253, #258,
  #262; cc-desk#5, #11, #18; dubplate#15, #18; approval-queue#16, #17, #22; and phonebook#31.
- Vendored copies missed in workstation#233, #237, and #238.

Pull requests are at `https://github.com/glw907/<repo>/pull/<number>`.

## Proposed change

1. Replace lines 44-45 with: "A file list from searches, each given with its hit count and every hit
   listed or dismissed, that run each changed name and new path over the tests, check data, and
   generated or vendored copies that pin it."
2. Rerun the skill's evaluations on the three models before the pull request.

The swap removes the old bullet, so the guide grows by about 15 words.

## Audit findings taken

None. The audits graded wording, and this is a missing rule.
