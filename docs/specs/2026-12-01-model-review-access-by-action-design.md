# Prove a task's access by the action it takes

## Brief

Several tasks stopped partway because a token, an account, or a skill passed a check before the run
and then refused the real action. The check had only read: it listed pull requests when the task
needed to open one, or confirmed a secret by name. Seven merged pull requests report it. Nothing in
`building-from-specs` asks for more than the name check. This design folds the rule into an existing
bullet of `writing-a-spec.md`. Approving it starts one task with a pull request and an evaluation
rerun.

## Gap

`claude/.claude/skills/building-from-specs/references/writing-a-spec.md:46` reads:

> Each task's commands, read against the last 30 days of the denials log, so a refusal shows before
> the run.

That catches a refusal from Claude Code's permission system. It doesn't catch a refusal from GitHub,
Cloudflare, or a signed-in browser. The launch check in `SKILL.md` asks only that "Every secret the
task needs is in the store, checked by name."

## Evidence

The planning misses in pull requests merged since 2026-11-09:

- cairn-cms#170: "Pre-flight item 5 asked for that scope, but its check, `gh pr list` in the
  container, only reads. The check should open a draft pull request."
- The same miss in cairn-cms#193, #195, #211, #212, #244; phonebook#33; and household-it#39.

Pull requests are at `https://github.com/glw907/<repo>/pull/<number>`.

## Proposed change

1. Replace line 46 with: "Each task's commands, read against the last 30 days of the denials log,
   and each credential, account, or skill it uses, proved by the action the task takes with it (a
   write, not a read), so a refusal shows before the run."
2. Rerun the skill's evaluations on the three models before the pull request.

The swap removes the old bullet, so the guide grows by about 20 words. As cairn-cms#170 shows, a
draft pull request proves a write without leaving anything that matters behind.

## Audit findings taken

None. The audits graded wording, and this is a missing rule.
