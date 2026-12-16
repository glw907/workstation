# A machine move archives the whole home and restores from a named list

## Status

Accepted

## Context

The October handoff bundle was an include list and missed files (`bluefin/SECOND-WORKSTATION.md`, "The handoff
bundle"). Geoff wants the rebuilt laptop "as close as possible, without bringing over any cruft."

## Decision

Options: (1) restore the whole home, the plainest, which carries the cruft; (2) archive only a chosen list,
which is October's mistake; (3) archive everything but an exclude list, and restore only
`bluefin/home-restore-list.txt`. We pick 3. `home-archive.sh` checks every list entry against the manifest
before the wipe, and `verify` runs on pavilion.

## Consequences

The archive is 16 GB, in R2 and on Geoff's external drive, for 30 days. A path missed by the list is fetched by
name within those days. Undoing it means a wider list. `tests/home-archive.test.sh` and gate 2 show it works.
