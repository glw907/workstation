# Browsers

- **Firefox** (the Flathub Flatpak, `org.mozilla.firefox`) is Geoff's daily browser on both <!-- host-ok -->
  hosts (Geoff, 2026-12-17), in Bluefin's stock look, with a fresh profile and Firefox Sync for
  bookmarks and history. It replaced Zen, which `bootstrap.sh` (`setup_remove_zen`) removes,
  profile included. `bluefin/firefox/policies.json` carries every Chromium policy that has a
  Firefox equivalent (the home button, spell-check service, and background mode have none)
  and installs Proton Pass. `setup_firefox` copies it into the Flatpak's
  `org.mozilla.firefox.systemconfig` extension folder under `/var/lib/flatpak/extension`,
  which the sandbox mounts at `/app/etc/firefox`, and makes Firefox the default browser. <!-- host-ok -->
  `flatpaks.txt` installs the app. Claude never drives Firefox, since Anthropic ships no
  Firefox build of the Claude extension. Firefox blocks every extension on Mozilla's own sites
  (`extensions.webextensions.restrictedDomains`, which covers `accounts.firefox.com` and
  `addons.mozilla.org`), so never test Proton Pass autofill there (2026-11-26).
- **The test and development browser** is the one `dev-browser` runs:
  Chrome where `/opt/google/chrome` exists, Chromium elsewhere. Claude Code drives its `Default` profile, never Geoff's, and never a Flatpak build. <!-- host-ok -->
  Chrome is Google's RPM unpacked there by `chrome-update`, which a weekly user timer runs
  once `bluefin/chrome-setup.sh` has made the folder; Chromium is the layered RPM on Classic
  (record 0006 in `docs/decisions`). `chromium-launch`, `chromium-shot`, and the Playwright
  MCP server all start the browser through `dev-browser`. On pavilion its user data directory,
  `~/.config/chromium`, has one profile, `Default`: Geoff checks his development work there, <!-- host-ok -->
  and Claude Code drives it (the claude-in-chrome native-messaging host, chrome-devtools MCP
  automation, and `chromium-shot`). The profile holds none of Geoff's daily sign-ins,
  which live in Firefox. Its one password manager is Proton Pass on thinkpad-x1's Chrome
  `Default` profile (Geoff, 2026-12-18), for the mail cleanup's account moves: it fills
  a sign-in and makes an `m.907.life` alias without a value entering a transcript. Pavilion
  has had this one profile since 2026-11-21. On thinkpad-x1 Chromium still holds one
  profile, `Profile 1` (2026-11-21), which carries the Claude extension beside Proton Pass
  and Floccus from before the move to Zen. Until it is replaced the same way (BACKLOG
  #109), a check there that needs a real Chromium click is a `[you]` step.
- **Chromium extensions are installed by hand.** Chromium policy is browser-wide and would
  reach every Chromium on the machine, test browsers included, so no policy force-installs
  an extension. The `Default` profile carries the Claude extension (Chrome Web Store id
  `fcoeoabgfenejglbffodgkkbkcdhcgfn`), and on thinkpad-x1 Proton Pass as well. Daily Proton
  Pass lives in Firefox, where `policies.json` installs it.
  On pavilion no Chromium profile carries a password manager, and no Chromium profile on
  either host carries a 1Password extension (no workstation runs 1Password since
  2026-10-19).
- **A Flatpak build of the browser Claude drives: never.** Claude's native-messaging hosts
  need to reach into the browser process directly, and Flatpak's sandbox blocks that. This
  is a hard incompatibility, so never suggest a Flatpak build as the test browser. Daily
  Firefox is a Flatpak because Claude never drives it, and Proton Pass needs no native
  messaging (2026-12-17).

## Showing Geoff a visual (Geoff, 2026-09-13, every repo)

Before-and-after renders, mockups, screenshots, and HTML pages built for a visual decision
open in Chromium by default, on both hosts, one tab per state, so he can tab between states, zoom,
and compare at full size. Send them as files in the conversation as well only when he is away
from the workstation. Artifacts are one-off tools: they open in Chromium and get no
cross-browser work. Sitting pages and mockups open in Chromium too (Geoff, 2026-10-18). For a page Claude
must drive itself through claude-in-chrome: the extension connects only once Chromium is running,
and it refuses `file://` URLs, so serve the directory from the scratchpad with
`python3 -m http.server <port> --bind 127.0.0.1` and open `http://127.0.0.1:<port>/...`, one
`navigate` plus `tabs_create_mcp` per state. `tabs_create_mcp` can fail transiently while a
tab is being dragged; retry it alone.

Chromium policy files (Kagi search and homepage, the built-in password manager and
autofill turned off, telemetry, and no default-browser prompt, since Firefox is the default) are
captured at
`bluefin/etc/chromium-policies/` and installed to `/etc/chromium/policies/managed/` for <!-- host-ok -->
Chromium, and by `bluefin/chrome-setup.sh` to `/etc/opt/chrome/policies/managed/` for Chrome. <!-- host-ok -->
Verify on first boot: `chrome://policy` in the layered Chromium lists all
managed policies as active. (The retired Mint-era `chromium-browser.md` carried
deeper verification recipes; it lives in git history, removed 2026-08-30.)
