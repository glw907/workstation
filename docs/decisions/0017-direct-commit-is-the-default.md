# A direct commit is the default, and a pull request states a reason

## Status

Accepted

## Context

In December 100 pull requests had no spec, 63 of them at 100 changed lines or fewer. Geoff, 2026-12-27: Claude
is "still asking for PRs routinely when they're not necessary for small, closely held projects". The rules
allowed a direct commit only as a narrow exception, and several skills asked for a pull request whatever the
size.

## Decision

Work Geoff agrees to in chat lands on the default branch once the repo's gate passes. `claude-git-guard`
refuses `gh pr create` unless the session builds a spec's task, the repo's GitHub rules require a pull request,
or a reason is stated: a spec's approval, tests only GitHub can run, or Geoff asked for one. Each stated reason
is logged.

Passed over:

- Change the wording and add no check. The wording had already said small work could land directly.
- Require a pull request in every repo through GitHub's rules. One person approves everything, so the pull
  request adds a wait and no second reader.

## Consequences

A small change has no pull request to read later, so its commit message carries the reason. A push publishes
in the four site repos, and for some paths in cairn-cms, so his go-ahead there must cover publishing. The
monthly jobs that open a pull request for him carry the reason in their launch line.
