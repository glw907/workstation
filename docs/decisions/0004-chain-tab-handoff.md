# A chain session may open in a tab that the approving session starts

## Status

Accepted

## Context

Backlog #123 (2026-11-23): a chain launched as a background session and Geoff's own session blocked each other
in dubplate's checkout, so `SKILL.md` "Chains" said the STATUS launch prompt names his session, never a
separately launched one. On 2026-12-13 Geoff asked that a finished brainstorm offer to start its chain in a new
tab. The spec `docs/specs/2026-12-13-chain-tab-handoff-design.md` builds it in task `chain-tab`.

## Decision

Options: (1) Geoff opens the terminal and runs `claude-as chain` himself, the plainest; (2) the approving session
runs `claude-as chain --tab`, which opens an interactive Ptyxis tab that Geoff then talks to and merges from;
(3) a background chain session. We pick 2. It keeps the #123 property that the chain runs in a session with
Geoff's terminal, and drops his hand steps. Option 3 stays barred.

## Consequences

Two interactive sessions can sit in the main checkout until the approving one closes, and `claude-worktree-busy`
exits 1 while both do, so the approving session's last line says that closing it frees the chain's pulls.
Undoing it removes the flag and one `SKILL.md` section. The first real tab start, at Geoff's sitting after the
merge, shows whether auto mode allows it.
