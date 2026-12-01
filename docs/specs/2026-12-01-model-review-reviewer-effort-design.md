# Settle the effort a review runs at

## Brief

The process skill says a review runs on Opus at `high`. Every reviewer agent but one pins `medium`.
Which one wins depends on whether the session remembers to name `high` when it dispatches, so the
same review runs at two different levels from one session to the next. Anthropic's Opus 5.5
guidance supports `medium` for review. This design rewords one line of `building-from-specs` so the
agent's pin decides. Approving it starts one task with a pull request and an evaluation rerun.

## Gap

`claude/.claude/skills/building-from-specs/SKILL.md:242` says "Review runs on Opus at high." That
line was added on 2026-11-22. The reviewer agents pin `effort: medium`: `prose-voice-reviewer`,
`cairn-register-editor`, and, in the standards plugin, `diff-reviewer`, `svelte-reviewer`,
`daisyui-a11y-reviewer`, `cloudflare-workers-reviewer`, `go-architecture-reader`, `figure-verifier`,
and `visual-verifier`. Only `web-auth-security-reviewer` pins `high`.

The 2026-09-28 infra sweep recorded "Reviewers sit at `medium` (Geoff, 2026-09-23)" as PS-15. No
later ruling changed it, and the 2026-11-22 commit gives no reason for `high`.

## Evidence

- Subagents page: "When you ask Claude to run a non-fork subagent at a specific effort level, it can
  also pass an `effort` parameter for that invocation. The parameter overrides the `effort` field"
  (<https://code.claude.com/docs/en/sub-agents>). A session that follows line 242 runs the review at
  `high`. A session that doesn't name an effort gets the pin.
- Prompting Claude Opus 5.5: "at its default `medium` effort the model matched or beat Claude Opus 5
  at `high` effort on such tasks", where the tasks are agentic coding and code review
  (<https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5>).
- Effort page: Opus 5.5 "supports all five effort levels, and `medium` is the default"
  (<https://platform.claude.com/docs/en/build-with-claude/effort>).

## Proposed change

1. Change line 242's second sentence to "Review runs on Opus at the effort its agent pins:
   `medium`, or `high` for the auth and security reviewer."
2. Rerun the skill's evaluations on the three models before the pull request. No case grades the
   review effort today, so the rerun shows that nothing else moved.

The other reading is to raise every reviewer pin to `high`. That costs more on every review, and no
measured gain backs it. The line in `CLAUDE.md` that every dispatch names an effort still holds: a
review dispatch names its agent's pinned level, so the dispatch and the pin agree.

## Audit findings taken

None. The audits graded wording, not seat choices.
