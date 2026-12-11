# The deny guard reads the live deny list

## Status

Accepted

## Context

A permission deny rule matches the command text as written. `Bash(hcloud * delete *)` refuses
`hcloud server delete s1` but not `env X=1 hcloud server delete s1`, `/usr/bin/hcloud server delete s1`, or
`bash -c 'hcloud server delete s1'`. Backlog #106 lists those spellings, and the permissions page says a deny
rule "isn't a security boundary around the program" and names a PreToolUse hook for checks on command text.

`claude-deny-guard` is that hook. It strips wrappers, paths, and flag spellings from each segment of a command,
then has to match what is left against the destructive commands the workstation refuses. The research file
`docs/research/2026-12-10-runaway-process-tooling.md` proposed this record, and the spec
`docs/specs/2026-12-10-runaway-process-tooling-design.md` built it in task `deny-guard`.

## Decision

Options: (1) a pattern list inside the hook, the plainest; (2) the hook reads the live `permissions.deny` list
from `~/.claude/settings.json` on each call. We pick 2. A pattern list in the hook is a second home for each
rule, and the two drift the first time a rule is added in one place only. Reading the live list keeps one home:
a rule added to settings is enforced past wrappers from the next call, with no hook change.

## Consequences

The 27 deny rules stay in settings and still answer for any spelling the hook misses. A new deny rule needs no
hook edit. The hook's tests carry a fixture copy of the deny list, which can fall behind the tracked one; the
tests check spellings, so a stale fixture misses a new rule's spellings and never passes a wrong answer. A
missing or malformed settings file lets every call through with one line on stderr, as the spec's "When it
goes wrong" sets.
