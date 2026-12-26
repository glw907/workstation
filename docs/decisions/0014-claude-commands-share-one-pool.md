# Every command Claude runs shares one capped pool

## Status

Accepted

## Context

Each terminal tab may use 18 GB and a gate 15 GB, so the caps on one 31 GB machine add up to more than it holds. A
command outside a gate had no priority below a game's and no limit shared with other sessions.

## Decision

`CLAUDE_CODE_SHELL_PREFIX` names `claude-pool`, which moves each Bash and Monitor command into its own scope in
`app-claude.slice`. Gates join the same slice. Hooks, MCP servers, and Claude itself stay outside.

- Each tab's own cap, the plainest option, was the state before. The caps don't add up to the machine.
- Claude Code's built-in memory limit sets no swap limit and leaves gates out.
- Starting each session inside the slice needs no wrapper on every command, but puts Claude under the ceiling, where
  a command's memory can get Claude killed.

## Consequences

One small script stands in front of every command, so it falls back to running the command plainly, and the file
`~/.local/state/claude-pool-off` turns it off in open sessions. If the script is missing, every command is blocked.
The wrapper tells a command from a hook by an unset `CLAUDE_PROJECT_DIR`, which Claude Code doesn't document.
