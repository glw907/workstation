# Spec-writer brief: rebuild thinkpad-x1 as Bluefin Dakota, then rewrite the runbook from it

Geoff settled this design in a brainstorm on 2026-12-14. Nobody is at the terminal while you work, so ask
nothing. A question only Geoff can answer goes in a short "Questions for Geoff" section after the spec's opening
paragraph, with the option the spec is drafted on, so his yes approves the spec as written.

## What to write

One spec, `docs/specs/2026-12-14-dakota-laptop-design.md`, at `Status: proposed`, written by
`claude/.claude/skills/building-from-specs/references/writing-a-spec.md` and
`references/planning-a-system.md`. Write its evidence to `docs/research/2026-12-14-dakota-laptop.md`. Work in
the worktree `/var/home/glw907/.dotfiles/.claude/worktrees/dakota-laptop-spec`, on branch
`dakota-laptop-spec`. Commit nothing and push nothing; the session that dispatched you reviews the draft first.

Read first: `building-from-specs` `SKILL.md` ("Chains", "Models", "In place of a question"),
`references/writing-a-spec.md`, `references/planning-a-system.md`, `.claude/skills/dotfiles-pass/SKILL.md`,
`docs/plans/2026-12-14-dakota-migration-spec-brief.md` (this morning's pavilion brief: its verified Dakota facts
carry over, its machine choice does not), `bluefin/README.md`, `bluefin/bootstrap.sh`,
`bluefin/SECOND-WORKSTATION.md`, `docs/MIGRATION-BRIEF.md` ("Backup state"),
`claude/.claude/docs/bluefin-admin/browsers.md`, the `claude-infra` skill (the global `CLAUDE.md` browser line
and `claude/.claude/mcp-servers.json` are in scope), `docs/decisions/`, and `BACKLOG.md`.
`docs/specs/2026-12-13-chain-tab-handoff-design.md` shows the house form.

## Intent, in Geoff's words (2026-12-14)

- "I'd like to update the runbook so that it can rebuild the worksation as bluefin dakota. ... My goal is to
  test on this laptop, update and then update the runbook based on the experience."
- Why the laptop goes first: "The laptop is less critical for me, since it's mostly a remote use machine. The
  pavillion is my primary development and gaming tool."
- "My goal is to have the install rebuild so the use experience is as close as possible, without bringing over
  any cruft."
- The earlier why, from the pavilion brief: "Because Dakota is where all the development effort for bluefin is
  currently directed."

## Settled decisions

Geoff's:

1. thinkpad-x1 moves first, by approach 1 below ("1."). Pavilion stays on Classic as the working machine and
   waits for the laptop's lessons. This reverses decisions 1 and 3 of the pavilion brief. That brief stays as the
   input to pavilion's later spec, which owns the HP kernel argument, NVIDIA, gaming, Samba, and Avahi.
2. Approach 1, "script, install, then correct": a small build adds the bootstrap's Dakota path, a backup with a
   restore list, and a session log; Geoff probe-boots the stick and installs; a Claude session on the new system
   runs setup and the restore and logs every miss; a final pass rewrites the runbook from that log for pavilion.
   Passed over: the pavilion brief's full gated pilot moved to the laptop (its VM rehearsal tests a kernel
   argument this laptop doesn't need), and a hand install with the scripts written afterwards (pavilion would
   be the first machine to run the scripted path).
3. Google Chrome replaces Chromium as the test and development browser that Claude drives: "we can move from
   Chromium to Chrome." On Dakota it is Google's RPM unpacked into `/opt/google/chrome`, kept current by a
   timer. Zen stays the daily browser, unchanged.
4. He approved the played-back design below with "No. That's fine."

Claude's, stated in the playback without objection:

5. Every repo change is inert on Classic. `workstation-sync` applies `main` to pavilion daily, and pavilion is
   the working machine for the whole move.
6. The backup is broad and the restore is narrow. The archive is all of `/var/home/glw907` minus an exclude
   list (caches, Steam game installs, `node_modules`, re-creatable tool data), plus root-owned files (saved Wi-Fi
   networks in `/etc/NetworkManager/system-connections`, this host's `/etc` drops), age-encrypted, with a
   manifest. It goes to R2 (`workstation-backup`), and pavilion confirms it decrypts and matches the manifest.
   The decryption key is kept off the laptop. The restore takes only what a named list says; everything else
   comes fresh from the bootstrap. The October handoff bundle missed files because it was an include list
   (`bluefin/SECOND-WORKSTATION.md`, "The handoff bundle"); the restore list is checked against the archive's
   manifest before the wipe.
7. The restore list is decided entry by entry, never from a guessed list. The research file carries one table
   that classes every top-level entry of `~`, `~/.config`, `~/.local/share`, `~/.local/state`, and `~/.var/app`
   as restore, rebuilt by the bootstrap, or drop, with a reason each. The drop pile goes under "Questions for
   Geoff" so he sees what won't come back. The listing on 2026-12-14 shows why: `~/.config` holds leftovers from
   1Password, Brave, Opera, Vivaldi, Edge, three Chrome channels, and VS Code beside real credentials
   (`rclone`, `gws`, `gcloud`, `gh`, `age`, `.clasprc.json`, `.gnupg`). `~/Projects` items count too:
   gitignored `.env` and `.dev.vars`, stashes, local-only branches, and the uncommitted work in cairn-cms and
   dubplate. Name which parts of `~/.claude` and `~/.claude.json` come back, since the `claude` stow package
   owns much of `~/.claude`. Machine credentials (SSH key, `gh` login) are restored, not minted fresh, since it is
   the same machine. Steam comes back as account data only; games reinstall on demand.
13. Password and security setup is critical (Geoff, 2026-12-14: "Getting the password/security setup is
    critical. (Proton Pass, age, browser, etc.)"). The archive is encrypted to the workstation age key, which
    lives in Proton Pass and reaches a host through `ws-pass-key`, using the host's Proton agent token stored
    in GNOME Keyring. The keyring is in the archive, so the restore can't bootstrap its own key. The fresh
    system gets a new agent token from Geoff (`ws-pass-key --store`, as the quick card already says) before
    `restore` runs; that one credential is minted fresh, and the old token is revoked once gate 3 passes. Read
    `restore_fetch_key` (`bluefin/bootstrap.sh`), `bin/.local/bin/ws-pass-key`, the `proton-pass` skill, and
    `~/.claude/docs/bluefin-admin/secrets.md`, and write the key path step by step in the spec, including what
    happens if the token step fails. The security gate (gate 3a below) is its own gate.
8. The install keeps the hostname `thinkpad-x1`, the username `glw907`, and a passphrase unlock at boot as today.
   Secure Boot stays on and Dakota's key is enrolled, if the installer offers it.
9. The USB stick gets a second boot entry without the HP argument, made from `PROBE/dakota-live.conf.orig`, so
   the stick still serves pavilion later. The laptop's test boot runs `probe.sh` with Secure Boot on. The
   probe's summary lines about HP and NVIDIA are harmless here; add laptop checks only if the spec needs them.
10. The Classic-only pieces (`devmode`, `layer`, `layered-packages.txt`, rpm-ostree checks) stay while pavilion
    needs them; their removal belongs to pavilion's spec. Draft the browser switch this way: Chrome is installed
    and proven on this laptop while it still runs Classic, before the wipe, which is the only test of Chrome
    before Dakota. Pavilion's switch is a listed per-host step Geoff starts, never something `workstation-sync`
    does on its own, because pavilion is the working machine. Put this under "Questions for Geoff" with the
    alternative (Chrome on Dakota only, Classic untouched until each host moves).
11. Backups are kept 30 days after the last gate passes, then the R2 copy is deleted.
12. `docs/STATUS.md` is corrected by the dispatching session, not the spec: pavilion waits.

## Verified facts

Laptop, read on 2026-12-14: ThinkPad X1 Carbon Gen 9, Tiger Lake Iris Xe, Intel AX201 Wi-Fi, one 238.5 GB NVMe
(LUKS, btrfs, 600 MB ESP, 2 GB `/boot`), Secure Boot enabled (`mokutil --sb-state`), no custom kernel arguments
(`rpm-ostree kargs` shows only the root, LUKS, and keymap ones). The touchpad is I2C HID (`i2c_hid_acpi`,
`hid_multitouch`) behind the Intel LPSS controller, which is why the stick's HP entry, which blocks
`intel_lpss_pci`, is wrong for this machine. Home is 174 GB used, 58 GB free: `.cache` 31 G, `.var/app` 37 G
(Steam 34 G, rufin 2 G), `.local/share` 20 G, `~/Projects` 14 G, `.claude/projects` 64 M, `~/Music` empty. The
58 GB free rules out restoring to scratch on the laptop; pavilion holds the verification copy. `check-drift
--work-only`: cairn-cms 3 uncommitted, dubplate 1 uncommitted, household-it and initiatives behind origin.
Laptop-only `/etc` drops: `bluefin/etc/systemd/logind.conf.d/10-lid-ignore.conf` and `gdm/custom.conf`
(auto-login). Chromium policies in `/etc/chromium/policies/managed/`: `kagi-search.json`,
`no-google-telemetry.json`, `password-manager.json`.

Chrome on Dakota, from a Claude session on 2026-11-20 that pulled the Dakota `stable-20261106` image and
inspected it (transcript `~/.claude/projects/-var-home-glw907--dotfiles/dec1a805-9e7f-45b8-9d63-bce39561f9e2.jsonl`):
Chrome needs 32 shared libraries and the image ships all of them; `/opt` links to `/var/opt` and is writable;
Playwright looks for `/opt/google/chrome` by default, so the path override in the MCP config goes away; Chrome
bundles Widevine, so `update-widevine` becomes the Chrome updater or retires; the policy files move to
`/etc/opt/chrome/policies/managed/` unchanged; Chrome's updater is a package repo Dakota can't use, so a timer
replaces it; `chromium-shot`, `chromium-launch`, `cleanroom`, `sportsyou`, `maintain-projects`, and the docs need
repointing. The check was static: Chrome was never run on Dakota (sandbox, GPU, and Wayland untested). Dakota's
Flatpak filter blocks the Chrome Flatpak, and Flatpak browsers can't reach native-messaging hosts. The same
session found Chromium in a Fedora distrobox broke in five places (native host path, `/etc` policies, the
Playwright pipe, codecs, system D-Bus).

`grep -rln -i chromium bin/.local/bin claude/.claude/docs bluefin` lists 22 files on `main` today, among them
`check-drift`, `bootstrap.sh`, `browsers.md`, `software-tiers.md`, `command-map.md`, and the global
`CLAUDE.md` line that names Chromium. `rpm-ostree` appears in `check-drift` and `claude-tierguard`. Run your own
searches for the file list; these are starting points.

Dakota platform facts (rebase unsupported, installer erases the whole disk to an ESP and one btrfs root, LUKS on
by default, systemd-boot, no `rpm-ostree`, no package layering, developer tools through Homebrew, distrobox a 2.0
release candidate) are in the pavilion brief with sources. Dakota is in beta; the full release is due in spring
2027 (https://docs.projectbluefin.io/blog/tags/dakota/). The latest stable named in the docs is
`stable-20261201`; the stick holds `stable-20261210`.

## Facts still pending, from the laptop's test boot

Whether the live ISO boots with Secure Boot on; whether the touchpad, Wi-Fi, and suspend work; whether `/etc` is
writable; whether distrobox, Homebrew, podman, SELinux, and `age` are present; whether the installer offers a
passphrase-only unlock and Secure Boot enrollment. Whether the Zen tarball in `~/.local/zen` runs on Dakota is
also untested. The spec treats these as unknown and names the probe or gate that settles each.

## Structure the spec must respect

- No task spans the wipe. Repo tasks run before it, built by a chain on this laptop or on pavilion. The install
  and the restore are runbook steps: Geoff at the keyboard for the backup, the test boot, the install, and the
  first boot; then an interactive Claude session on the new system runs setup and the restore and writes the
  session log, like `bluefin/SECOND-WORKSTATION.md` Parts 1 to 3. The runbook rewrite is a task after the move,
  built from the log, and says so in its `Parent:` or in the spec's sequence.
- The gates, each able to fail, and what failing each means:
  1. Test boot: the live session boots, and the touchpad and Wi-Fi work. Read `live-iso.md`'s Secure Boot
     enrollment flow first: if the documented path is to boot with Secure Boot off, install, enroll, then turn
     it back on, the gate follows that path, and a refusal to boot with it on is not a failure.
  2. Backup: pavilion decrypts the archive and its manifest checks; the key exists off the laptop; every
     restore-list path is in the manifest; `check-drift --work-only` shows nothing unpushed that the archive
     lacks. Failure stops the move before the wipe.
  3. After install and restore: Secure Boot is on, the passphrase unlocks the disk, the recovery key is in
     Proton Pass, the bootstrap's verification checklist passes, and `check-drift` runs clean on Dakota.
  3a. Security, its own gate: `ws-pass-key --status` prints `path=proton` with the new token, the cached age
     key's public key matches `AGE_PUBKEY`, `secrets/sync.sh` fills `~/.local/secrets`, `claude-pass` reads an
     item, the GNOME Keyring unlocks at login, `sudo -A` works through `claude-askpass`, SSH reaches the
     household servers, `gh auth status` passes, the Proton Pass extension is signed in and filling in Zen, and
     Chrome's managed policies show in `chrome://policy` with its password manager off. The old agent token is
     revoked after this gate passes. Failure stops the restore at that line, and the laptop is not used for
     credentials until it is fixed.
  4. Experience: a checklist of what Geoff uses on this laptop, each line able to fail. At least Zen with its
     profile and theme, kitty, Ptyxis, the GNOME settings and dock, Syncthing paired with pavilion, Claude Code
     with its history, `sudo -A`, `workstation-sync --status` ok, claude-in-chrome on Chrome, the Playwright
     and chrome-devtools MCPs, the screenshot tool that replaces `chromium-shot`, one site repo's gate, and
     cairn-cms's fast lane (these exercise the browser references in other repos).
  5. After the first Dakota update and reboot, gate 3 still passes.
- If the install fails partway, the laptop is reinstalled from the Classic ISO by the existing quick card and
  restored from the same archive. Say what in the archive makes that possible, and where the Classic ISO comes
  from.
- Size the archive and pavilion's free space, and say who runs the verification on pavilion and from where.
- Other repos name `chromium-browser` (the Nov 20 session listed `page-checks.mjs`, dubplate's `run.ts`, and
  `print.sh`). Search `~/Projects`, excluding `node_modules` and worktrees, and pick a shim or a repoint.
- Cruft: the restored home carries nothing outside the restore list.
- Design scale: Geoff rejects ballooning designs (memory `design-scale`). No new monitoring, no image build
  pipeline, no VM rehearsal, no extra review rounds.

## Model

Fable at high writes this spec: it settles an OS platform move and the browser mechanism, an architecture
decision under `building-from-specs` "Models", and `Current week (Fable)` read 3 percent on 2026-12-14. Name the
build model for each task by that section.
