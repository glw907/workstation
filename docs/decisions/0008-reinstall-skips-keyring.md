# A reinstall doesn't restore the keyring

## Status

Accepted

## Context

The age key reaches a host through an agent token in the keyring, and the keyring is inside the archive that
the key opens. It also holds the `gh` token, Claude's agent token, and 16 items for apps and a browser, one of
them the key to Authenticator's codes. Dakota's keyring service and file format are unread.

## Decision

Options: (1) restore `~/.local/share/keyrings` whole, the plainest; (2) restore nothing from it and set up each
credential again. We pick 2. Geoff, 2026-12-15: "Suggestion accepted." He makes both Proton agents new under the
host's name, by `SECOND-WORKSTATION.md` Part 1 step 4, deletes the old two after gate 3a, and signs in to `gh`
again. Authenticator's entries move by its encrypted backup, restored on pavilion before the wipe. A keyring
that fails to open breaks sign-in at login.

## Consequences

One sitting of sign-ins on the new system. While the laptop is down, pavilion's Authenticator holds the only
working second factor for Proton. Undoing it restores the folder from the archive within 30 days. Gate 2's
Authenticator row and gate 3a show it works.
