# The test browser is the one dev-browser runs: Chrome from Google's RPM where it is set up

## Status

Accepted

## Context

Dakota has no package layering, its Flatpak filter blocks Chrome, and a Flatpak browser can't reach
native-messaging hosts. Geoff, 2026-12-14: "we can move from Chromium to Chrome." Pavilion keeps layered
Chromium until it moves.

## Decision

Options: (1) keep layered Chromium, the plainest, which Dakota can't do; (2) Chromium in a distrobox, which
broke in five places on 2026-11-20; (3) Google's RPM unpacked into `/opt/google/chrome`, kept current by a
weekly user timer. We pick 3. One script, `dev-browser`, runs Chrome where `/opt/google/chrome/chrome` exists
and Chromium elsewhere, and every caller goes through it.

## Consequences

`/opt/google` belongs to the user, so the timer needs no root, and a process running as the user could change
the browser, as with Zen in `~/.local/zen`. The download is trusted by TLS to `dl.google.com`, as
`update-widevine` trusts it today. Undoing it repoints one script. Gate 4 shows it works.
