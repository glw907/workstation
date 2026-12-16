# thinkpad-x1 runs Bluefin Dakota, and pavilion follows from its log

## Status

Accepted

## Context

Geoff, 2026-12-14: Dakota "is where all the development effort for bluefin is currently directed." A rebase
from Classic is unsupported, and the installer erases the disk. Dakota is in beta.

## Decision

Options: (1) stay on Classic, the plainest; (2) move pavilion first; (3) move thinkpad-x1 first, by script,
install, then correct. We pick 3. The laptop is the less critical machine, and its session log is what the
runbook for pavilion is written from. Every repo change stays inert on Classic while pavilion runs it.

## Consequences

Two systems are supported until pavilion moves: `bootstrap.sh` and `check-drift` branch on the image. Undoing it
is a Classic reinstall from the ISO pavilion holds, restored from the same archive. Gates 1 to 5 of
`docs/specs/2026-12-14-dakota-laptop-design.md` show whether it works.
