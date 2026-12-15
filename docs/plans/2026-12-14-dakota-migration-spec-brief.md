# Spec brief: move pavilion from Bluefin Classic to Bluefin Dakota

Superseded in part on 2026-12-14, later the same day: Geoff chose to move thinkpad-x1 first
(`docs/plans/2026-12-14-dakota-laptop-spec-brief.md`), so decisions 1 and 3 below are reversed, and decision 5
gives way to Google Chrome as the test browser. The rest stays as input to pavilion's spec, written after the
laptop's move.

This brief is for the spec writer, who starts with no context. Write the spec to
`docs/specs/2026-12-14-dakota-pavilion-design.md` in `~/.dotfiles`, by `building-from-specs`
(`references/writing-a-spec.md`, `references/planning-a-system.md`) and `dotfiles-pass`. Leave
`Status: proposed`. `docs/plans/2026-12-13-chain-tab-spec-brief.md` and its spec show the house form.

Don't dispatch the writer until Geoff's test boot results are folded into "Facts still pending" below.
Geoff, 2026-12-14: "I'll do the test boot later."

## Intent, in Geoff's words (2026-12-14)

- "I'd like to upgrade to Bluefin Dakota. I need a plan that will be minimally disruptive, and won't
  leave behind a bunch of cruft related to the old silverblue version."
- "I also want to make sure all the work done to make bluefin work on this HP hardware is preserved. I
  also want to be sure that I get a good gaming experience on the dakota setup."
- Why: "Because Dakota is where all the development effort for bluefin is currently directed."
- Approach picked: "Test install on pavilion now, with the checks."

## Settled decisions

Geoff's:

1. Pavilion moves now, as a gated pilot. A failed gate stops the move.
2. The backup's local copy goes on the ProGrade SD card in the USB-C reader, which Geoff said can be
   wiped. It is now exFAT, labeled `PAVBACKUP`, 117 GB, and empty. R2 (`workstation-backup` bucket)
   holds the off-site copy.

Claude's, stated to Geoff without objection:

3. thinkpad-x1 stays on Classic during the pilot and is the fallback machine. The repo serves both
   OSes until thinkpad-x1 moves, which is a later, separate spec.
4. The first install uses the standard `dakota-nvidia` image, which the unified ISO picks for this GPU.
   The Flatpak Steam and the Solasta modding setup restore unchanged. The `dakota-nvidia-gaming` image
   (native Steam, OGC kernel, gamescope session, GameMode, MangoHud) is a later, reversible switch. It is
   out of this spec except as a named follow-up.
5. Chromium, the test and development browser that Claude Code drives, runs in a Fedora distrobox
   exported to the host. Dakota has no package layering, and `~/.claude/docs/bluefin-admin/browsers.md`
   bans Flatpak browsers outright because native messaging can't cross the sandbox. The fallback is an
   upstream build unpacked in `~/.local`, the tier Zen and kitty already use. The spec names how
   `/etc/chromium/policies/managed/`, the claude-in-chrome native host, chrome-devtools MCP,
   Playwright's debugging pipe, `chromium-shot`, and `update-widevine` reach the browser.
6. Restore is selective, from a manifest, through the bootstrap. Nothing from the old system comes
   back wholesale. The 2026-08 Mint migration used this method (`docs/MIGRATION-BRIEF.md`, "Backup
   state").
7. The backup is broad and the restore is narrow. The archive is all of `/var/home/glw907` minus an
   exclude list, plus the root-owned files named below, age-encrypted, with a manifest. It is restored
   once to a scratch directory and compared before anything is erased. The October handoff bundle
   missed files because it was an include list (`bluefin/SECOND-WORKSTATION.md`, "The handoff bundle").

Proposed by Claude, for Geoff to confirm when he reads the spec:

8. Machine credentials are restored, not minted fresh: the SSH key, the `gh` login, and the host's
   Proton agent token. It is the same machine, and restoring is less disruptive. The runbook's
   mint-fresh rule was written for a second machine.
9. The backups are kept 30 days after the last gate passes. Then the R2 copy is deleted and the SD card
   goes back to Geoff.

## Verified facts, with sources

- No supported rebase from Classic. Dakota's Alpha 6 post says "You can't rebase to Dakota from
  another image ... reinstall from the ISO". The images page says "Rebasing between Bluefin and
  Bluefin Classic is not supported" (https://docs.projectbluefin.io/images). Dakota is in beta, and the
  full release is due in spring 2027 (https://docs.projectbluefin.io/blog/tags/dakota/).
- The installer (https://github.com/projectbluefin/dakota/blob/testing/docs/live-iso.md) erases the
  whole chosen disk to "an ESP and one btrfs root". It has no partition editor and no separate
  `/home`. You choose the disk. LUKS is on by default, with TPM2 or passphrase unlock and a recovery
  key. It offers Secure Boot key enrollment. Flatpaks download after the install, so it needs a network.
- Boot is systemd-boot with Type 1 BLS entries under `/EFI/Linux/bootc_composefs-<128 hex>/`, not a
  sealed UKI. There is no `rpm-ostree` and no supported per-machine kernel argument mechanism. A
  maintainer closed a `ujust kargs-add` PR and said "bootc currently has no API for manipulating
  per-machine kernel arguments" (https://github.com/projectbluefin/dakota/pull/1402). A hand edit of the
  loader entry's `options` line is the only local route. Nobody knows whether bootc carries a hand edit
  across an update.
- bootc #2585 (https://github.com/bootc-dev/bootc/issues/2585, open): some HP G10 laptop firmware
  hangs on the 163-character kernel path. The live ISO's own loader entry uses a 163-character path
  (measured), so a live boot that reaches the kernel tests pavilion's firmware.
- Pavilion's kernel arguments today (`rpm-ostree kargs`): `module_blacklist=hp_wmi,hp_bioscfg
  rd.driver.blacklist=nouveau modprobe.blacklist=nouveau nvidia-drm.modeset=1
  initcall_blacklist=simpledrm_platform_driver_init initcall_blacklist=intel_lpss_pci_driver_init`. The
  Dakota NVIDIA entry already ships the nouveau, modeset, and simpledrm ones. The HP pair is pavilion's
  own. Its reason is in `bluefin/SECOND-WORKSTATION.md`, "Hardware": an HP SSDT shadows `IC03`,
  `I2C3._PS3` aborts, and about 7 boots in 10 crash.
- On Dakota, `MFD_INTEL_LPSS_PCI` is a module, not built in (`files/linux/fdsdk-config.sh` in the
  Dakota repo). `intel-lpss-pci.ko.zst` sits inside the ISO's initramfs (measured with `lsinitrd`), so
  an `/etc/modprobe.d` file can't stop its early load. The fix on Dakota is
  `module_blacklist=intel_lpss_pci,hp_wmi,hp_bioscfg` on the kernel command line.
- The installer writes the installed loader entry without that argument, so the first reboot after
  install would crash about 7 times in 10. The runbook adds the argument to the installed ESP's entry
  from the live session before that reboot. Pressing `e` at the systemd-boot menu is the fallback.
- Flathub carries `org.freedesktop.Platform.GL.nvidia-620-85-02`, matching Dakota stable's NVIDIA
  driver, so the Flatpak Steam gets GPU GL (checked with `flatpak remote-ls`).
- Secure Boot is disabled on pavilion (`mokutil --sb-state`). Dakota issue #2017 says TPM unlock binds
  PCR 7 only.
- Pavilion disks: `nvme1n1`, a 476.9 GB SSD (the install target), and `nvme0n1`, the 27.3 GB Optane
  module. Both sit on one Intel H10 card (model strings `HBRPEKNX0202AH` and `HBRPEKNX0202AHO`). The
  Optane stays unused, as the runbook says. The add-in Wi-Fi card stays out.
- `/var/home` holds only `glw907` and `linuxbrew`. Home is 259 GB used. The exclude list starts from
  these disposable or re-creatable paths: `.cache` 37 G, `.npm`, `go`, mise and uv data, every
  `node_modules`, Steam game installs except Solasta, and `~/Music` 42 G. `~/Music` goes to R2 nightly
  through `music-backup`; confirm the R2 copy is complete before the wipe. Size the R2 upload; the last
  one was 2.5 GB.
- Paths the restore manifest must name, because an include list missed them before:
  - `~/Projects`, for stashes, worktrees, and gitignored `.env`/`.dev.vars`. On 2026-12-14
    `check-drift --work-only` showed unpushed work in 907-life and aksailingclub-org and uncommitted
    work in cairn-cms, fishwright, and household-it.
  - `.claude/projects` 6.2 G (transcripts are local only). Inspect `.claude/jobs` 14 G before classing.
  - `~/.local/secrets`, the age identity, `~/.local/share/keyrings`, and `~/.ssh`.
  - The Zen profile in `~/.config/zen`, and the Syncthing identity in `~/.local/state/syncthing`.
  - `~/.var/app` data for Dino, Gajim, Authenticator, and Obsidian, and the rest of
    `~/.local/share` (7.8 G).
  - The Steam Flatpak's `steamapps/common/Slasta_COTM` (UMM, `winhttp.dll`,
    `Mods/SolastaUnfinishedBusiness`, `Params.xml`), `steamapps/compatdata/1096530` (the DPI registry
    fix), `userdata` (the overlay setting), and `compatibilitytools.d` (GE-Proton). Also
    `~/Downloads/UnityModManager-0.27.10a`. The `solasta-modding` memory says why each matters.
  - Inspect `~/.local/state/self-hosting` 14 G and `~/.local/state/cairn-gate` 11 G before classing.
  - Root-owned: `/etc/NetworkManager/system-connections`, `/var/lib/samba`, and a `check-drift` run's
    `/etc` report.

## Facts still pending

These come from the test boot's probe (the `PROBE` partition on the USB stick) or the VM rehearsal.
Until then, the spec treats them as unknown:

- Whether the firmware loads the 163-character path, the module block holds, and `nvidia` loads on the
  GTX 1660 Super.
- Whether `/etc` is writable, and whether SELinux, `smbd`, `avahi-daemon`, distrobox, and Homebrew are
  present. Distrobox is a 2.0 release candidate on Dakota and had a `distrobox-export` regression.
- `bootc status`, the contents of `/usr/lib/bootc/kargs.d`, and the disk layout, which the installed
  system shows. The probe didn't collect them.

## Already done (2026-12-14)

- The Dakota stable ISO (`stable-20261210`, sha256 OK against the published `-CHECKSUM`) is on the
  SanDisk USB stick. The live loader entry is retitled "Bluefin Live (pavilion HP fix)" and carries
  `module_blacklist=intel_lpss_pci,hp_wmi,hp_bioscfg`. A third partition, `PROBE`, holds `probe.sh`
  (read-only checks, results to `PROBE/probe-out/<time>/`), the original entry, and a README with the
  one command to run. In the live session: `sudo bash /run/media/*/PROBE/probe.sh`.
- The SD card is formatted as above and empty.

## Structure the spec must respect

- Every task session runs on pavilion, so no task can span the wipe. Split the work:
  - Repo tasks, built by the chain before the wipe: the bootstrap's Dakota path, `check-drift` and
    `workstation-sync` taught both OSes, the backup and restore scripts, and the admin docs.
  - Rehearsals, also before the wipe. One is a Dakota VM (qemu and `virt-install` are on pavilion) that
    hand-edits the loader entry with a marker argument, takes an update by switching `:stable` to
    `:testing`, and shows whether the argument survives. The same VM runs the bootstrap's Dakota path
    once. The other is the Chromium distrobox, proven on Classic today with claude-in-chrome, the
    chrome-devtools and Playwright MCPs, and `chromium-shot`.
  - A runbook section, like `bluefin/SECOND-WORKSTATION.md` Parts 1 to 3: Geoff runs the backup, the
    install, and the first boot, and a Claude session on the new system runs the restore.
- Pavilion's roles each get a carry, drop, or replace verdict: the Samba music share
  (`bluefin/etc/samba/smb.conf.pavilion`, `sysusers.d/music-share.conf`), the Avahi name
  (`avahi-daemon.conf.pavilion`), GDM without auto-login (`gdm/custom.conf.pavilion`), and unattended
  TPM unlock with no keyboard. So does every file under `bluefin/etc/` and every kernel argument above.
  The zram drop-in (Dakota uses zswap) and the SELinux module are likely drops, which is the "no cruft"
  half.
- The gates, each able to fail, and what failing each one means:
  1. Test boot: the firmware loads the 163-character path, no `SOD3` or ACPI crash lines appear with the
     module block, and `nvidia` loads. Failure stops the move with nothing changed.
  2. Rehearsals: the VM shows the hand-edited argument surviving an update, and the Chromium distrobox
     passes its checks, or its fallback does. Failure stops the move before the wipe. If the argument
     doesn't survive, the spec picks among a small `/etc` unit that re-adds it to each new entry, a
     derived image with `/usr/lib/bootc/kargs.d`, and staying on Classic. It names who decides.
  3. The backup restores to scratch and compares clean, and the decryption key exists off pavilion
     (thinkpad-x1 or Proton Pass). Failure stops the move before the wipe.
  4. After install: the HP argument is in `/proc/cmdline`, `journalctl -b -k | grep -c SOD3` prints 0,
     the disk unlocks with no keyboard at boot, and the recovery key is in Proton Pass. The spec says
     whether to enroll Dakota's Secure Boot key.
  5. Gaming: the Flatpak Steam renders on the GPU, Solasta launches with Unfinished Business loaded, and
     the cursor DPI fix holds.
  6. After the first real update and reboot, gate 4's checks still pass.
- Cruft: the Classic-only pieces (`devmode`, `layer`, `layered-packages.txt`, rpm-ostree checks) stay
  while thinkpad-x1 needs them. Their removal is the thinkpad-x1 spec's job. Pavilion's restored home
  carries nothing from outside the manifest.
- Design scale: Geoff rejects ballooning designs (memory `design-scale`). Add no new monitoring, no
  image build pipeline, and no extra review rounds.

## Model

This spec settles an OS platform move and the Chromium mechanism, so it counts as an architecture
decision under `building-from-specs` "Models": Fable at high writes it, if `Current week (Fable)` reads
under 85 percent. Geoff hasn't heard this yet; tell him in one line at dispatch.
