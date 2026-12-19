# Evidence for the pavilion move to Dakota

This file holds the evidence behind `docs/specs/2026-12-17-dakota-pavilion-design.md`. The brief is
`docs/plans/2026-12-17-dakota-pavilion-spec-brief.md`. Every probe ran on 2026-12-17 on thinkpad-x1, which
already runs Dakota, so a probe of the host is a Dakota fact. Nothing here was run with `sudo`, nothing read
Proton Pass, and a hook denies Claude `pass-cli`, so its `--help` is unread. Pavilion wasn't reached from this
session: a value only pavilion holds reads "unread from the laptop". Home paths are written `~/...` or
`/var/home/<user>/...`, and household members appear by role.

## Hardware and the BIOS fault

From `bluefin/SECOND-WORKSTATION.md`, "Hardware".

| Fact | Value |
| --- | --- |
| Machine | HP Pavilion Gaming Desktop TG01-2xxx, 32 GB memory, GTX 1660 Super, BIOS F.24 |
| Disks | A 512 GB NVMe SSD and a 32 GB Intel Optane module. Optane pairing once hid the SSD; it was turned off in Windows. SATA Emulation stays on RAID, greyed out, and the installer works. Install to the SSD only |
| Leftover signatures | They hung the Classic installer's storage scan until `wipefs -a` cleared them |
| Add-in Wi-Fi card | The Intel 7265 card hangs `lspci`, the installer, shutdown, and boot. It stays out. Onboard Wi-Fi works |
| The fault | `I2C3._PS3` calls `SOD3 (IC03, ...)`, and a 96-byte HP SSDT declares `Device (\_SB.PC00.IC03)`, which shadows it. The method aborts on every boot and corrupts the ACPI object cache (`kernel BUG at mm/slub.c`). About 7 boots in 10 crash. Kernel bugzilla 221847, unfixed as of 2026-10-13 |
| The fix | Keep the LPSS driver from loading: a PCI device with no driver is never powered down, so `_PS3` never runs. Fedora builds the driver in, so Classic uses `initcall_blacklist=intel_lpss_pci_driver_init` |
| BIOS update | Not known to fix it: the bug's reporter saw it on F.21 and F.24. Forums name F.27 to F.31. A flash can't be undone. To check a new BIOS, dump the tables and look for `Device (IC03)` in a small SSDT |
| Classic's six arguments | `rd.driver.blacklist=nouveau`, `modprobe.blacklist=nouveau`, `nvidia-drm.modeset=1`, `initcall_blacklist=simpledrm_platform_driver_init`, `module_blacklist=hp_wmi,hp_bioscfg`, `initcall_blacklist=intel_lpss_pci_driver_init` (`SECOND-WORKSTATION.md:140-146`). The `hp_wmi` part stays from an earlier wrong diagnosis |
| Login | Auto-login has been off on pavilion since 2026-10-17: TPM unlocks the disk and the GDM password is the gate |

The fault sits in HP's ACPI tables, so a board from another maker wouldn't carry it. That is a purchase, and
the spec raises it only if the test boot fails with no other way through.

## What Dakota's source and issues say

Read with `gh api` on 2026-12-17. The move session reads each again on move day.

| Source | State | What it says |
| --- | --- | --- |
| dakota #2150 | closed, updated 2026-12-16 | `ujust kargs` is outdated: "editing the booted BLS entry on the ESP persists across `bootc upgrade`, no image layer needed" |
| dakota #1310 | open, updated 2026-10-09 | "no composefs-safe user-land kargs mutation path: persistent kernel parameters unsupported on Dakota" |
| dakota #2152 | closed | Removes the outdated `kargs` recipe |
| dakota #2017 | open, updated 2026-12-17 | The Secure Boot chain ends at systemd-boot and PCR 11 is zero, so TPM unlock can bind only PCR 7. That is the Secure Boot case. With Secure Boot off the installer binds no PCR: see "Source reads" |
| dakota #2068 | closed | The live installer failed on a disk with existing LVM, and the live session had no working admin password |
| dakota #2149 | open, updated 2026-12-16 | An existing LUKS install drops to emergency mode when the passphrase isn't typed within 90 seconds. It concerns passphrase unlock, which pavilion doesn't use |
| dakota PR #2082 | merged | "install on used disks, add passphrase unlock, fix live login". The testing ISO on the stick carries it |
| dakota #366 | closed | The NVIDIA image ships its kernel arguments in a `kargs.d` drop-in |
| bootc #2585 | open, updated 2026-11-06 | "composefs: Type 1 kernel path on the ESP is too long for HP G10 firmware, boot hangs" |
| bootc #2161 | open | "loader-entries: Add composefs support for set-options-for-source" |
| bootc #2114 | closed | Added `set-options-for-source` for the ostree backend |
| `files/just-overrides/system.just`, `testing` branch | read | `rebase-helper` builds `ghcr.io/projectbluefin/<variant>:<stream>` from the variants `dakota`, `dakota-nvidia`, `dakota-gaming`, `dakota-nvidia-gaming` and the streams `stable`, `testing`, `next`, then runs `sudo bootc switch "${TARGET}"`. It needs a terminal and asks with `gum`, so a session runs `bootc switch` itself. `/run/ublue-os/booted-image` holds the booted reference |
| `docs/live-iso.md`, `testing` branch | read | An ISO built from `dakota-nvidia` keeps the NVIDIA image reference when an NVIDIA GPU is present. The ISO carries no Flatpaks; they download after the install |

The laptop evidence file, `docs/research/2026-12-14-dakota-laptop.md`, holds the rest: the installer erases the
disk to an ESP and a btrfs root with LUKS, the recovery key shows only on the installer's last page, the home is
`/home/<user>`, Homebrew arrives through `brew-setup.service`, and `dakota-nvidia-gaming` ships Steam and
protontricks in the image.

## Probes on the laptop

| Probe | Result |
| --- | --- |
| Versions | bootc 1.17.6, systemd 262.2, Ghostty 1.4.0, Claude Code 2.1.352, age 1.4.0. The image is the `testing` tag, version 20261217 |
| `/proc/cmdline` | `initrd=\EFI\Linux\bootc_composefs-<128 hex>\initrd rw systemd.firstboot=no rhgb quiet lockdown=integrity`, four `zswap` arguments, `rootflags=x-systemd.device-timeout=infinity`, and `composefs.digest=v1-sha512-12:<128 hex>` |
| `/usr/lib/bootc/kargs.d/` | `10-boot-splash.toml`, `20-lockdown.toml`, `20-zswap.toml`. No `/etc/bootc` exists |
| Boot path length | `/EFI/Linux/bootc_composefs-` is 27 characters, the digest 128, and `/vmlinuz` 8: 163 |
| `bootc --help` | `upgrade`, `switch`, `rollback`, `edit`, `status`, `usr-overlay`, `install`, `container`, `loader-entries`, `uki-addon` |
| `bootc loader-entries set-options-for-source --help` | `--source <SOURCE> [--options <OPTIONS>]`: "Set or update the kernel arguments owned by a specific source. Each source's arguments are tracked via `x-options-source-<name>` keys in BLS config files." It "stages a new deployment". Leaving out `--options` removes the source. bootc #2161 says composefs support is still open |
| `bootc switch --help` | `bootc switch [OPTIONS] [TARGET]`, with `--apply` to restart |
| `bootc rollback --help` | Swaps the boot order and discards a staged entry. It warns that an automatic updater may undo it |
| `bootc status` | Refuses without root. Not run |
| ESP | `nvme0n1p1`, 2 GB, not mounted; `/boot` is empty. Reading a boot entry on the installed system takes `sudo` |
| `/proc/self/cgroup` in a Ghostty tab | `0::/user.slice/user-1000.slice/user@1000.service/app.slice/app-ghostty-surface-transient-<pid>.scope` |
| `systemctl --user show` on that scope | `MemoryMax=infinity`, `DropInPaths=` empty, `Slice=app.slice`. A Ghostty tab has no memory cap today |
| `ghostty +help` | Lists `+new-window` and `+new-tab` among its actions |
| `ghostty +new-tab --help`, `ghostty +new-window --help` | Printed nothing and exited 0. Each call opened a surface in the running Ghostty, in its own scope, so the action works from a command line and takes no `--help`. Three empty shells were left open; `claude-kill` refused them as another tab's |
| `oo7-daemon --help` | `-l, --login`: "Read a password from stdin, and use it to unlock the login keyring." `-r, --replace`: "Replace a running instance." `oo7-daemon` and `oo7-portal` run from `/usr/libexec`. No `gnome-keyring-daemon` exists |
| `secret-tool` | `secret-tool store [--collection='collection'] --label='label' attribute value ...` reads the secret on stdin |
| `gh auth login --help` | `--with-token`: "Read token from standard input". Unused since the GitHub token left the bundle |
| `command -v git`, then `command -v gh` | `/usr/bin/git`, in the image, and `gh` under Homebrew. A clone at first boot needs no `gh` |
| `git ls-remote` on the repo's HTTPS address, with no credential helper and no prompt | Prints `HEAD`'s hash. The repo clones with no sign-in |
| `bluefin/bootstrap.sh:376-381` | Without a `gh` sign-in on a host with no `rpm-ostree`, setup's one `gh` call, the `initiatives` clone, prints a note and returns 0. `home-restore-list.txt:12` restores `Projects`, so the folder is there before setup and the clone is skipped |
| `bluefin/Brewfile:11` | `gh`. Setup installs it at gate 6, before the closing sitting's device code |
| `gh auth status` | An expiring OAuth token that `gh` refreshes, held in the keyring |
| `systemd-creds --help` | `--with-key=` takes `host`, `tpm2`, `host+tpm2`; `--user` selects "user-scoped credential encryption" |
| `systemd-cryptenroll --help` | `--unlock-tpm2-device=PATH`, `--recovery-key`, `--tpm2-device=`, `--tpm2-pcrs=`, `--wipe-slot=` |
| `age --help` | `age --passphrase [-o OUTPUT] [INPUT]` and `age --decrypt [-o OUTPUT] [INPUT]`. Passphrase mode asks on the terminal. `age` comes from Homebrew, so a fresh install lacks it |
| `claude --help` | `--remote-control [name]`: "Start an interactive session with Remote Control enabled (optionally named)". Also `-n/--name`, `-r/--resume [value]`, `--permission-mode`, `--disallowedTools`, `--chrome` |
| `/etc/gdm/custom.conf` | `AutomaticLoginEnable=True` with the user's name |
| `wrangler r2 bucket lifecycle add --help` | `wrangler r2 bucket lifecycle add <bucket> [name] [prefix]` with `--expire-days` or `--expire-date YYYY-MM-DD` |
| Steam | The laptop has the Flatpaks `com.valvesoftware.Steam` and `com.github.Matoking.protontricks`, and no native `steam` |
| `~/Music` on the laptop | Empty: `du -sh` prints 0 |
| `busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/aliases/default org.freedesktop.Secret.Collection Locked` | `b false`, with the keyring open |
| `ls /sys/bus/pci/drivers/intel-lpss` | Exists on the laptop, where the driver is loaded. The driver's sysfs name is `intel-lpss`, whether it is a module or built in, so one path covers both forms |
| `ls /sys/module/kernel/parameters/` on kernel 7.3.9 | `panic`, `panic_on_warn`, `crash_kexec_post_notifiers`, and others; no `panic_on_oops`. See "Source reads" |
| `lsblk -rno PATH,PARTTYPE,PKNAME,SERIAL` | Without root the `PARTTYPE` column is empty, so finding an ESP by its GPT type (`c12a7328-f81f-11d2-ba4b-00a0c93ec93b`) is proven only under `sudo` |
| `bootctl --help` | `-p`/`--print-esp-path` prints a mounted ESP's path, and Dakota mounts none. `set-default` writes the `LoaderEntryDefault` EFI variable, which on the laptop would change the laptop's own boot |
| `journalctl -k -b` as a `wheel` member | Readable without `sudo`. A live-session user may differ, so `check` tests for a `Linux version` line and exits 2 without one |
| `wrangler r2 bucket lifecycle --help` | Subcommands `list <bucket>`, `add <bucket> [name] [prefix]`, `remove <bucket>`, `set <bucket>`. A rule on the prefix `pavilion/<date>/` expires the move's archive and nothing else. After 30 days `pavilion/latest` names a date whose objects are gone, until the next archive rewrites it |
| `rclone check --help` | `--one-way`: "Check one way only, source files must exist on remote" |
| `blkdiscard --help` | `blkdiscard [options] <device>`, with `-f` to force. A stick may ignore a discard, so the wipe also writes zeros and reads them back |
| `systemctl --user list-units 'app-*ghostty*'` | Ghostty's main unit is `app-com.mitchellh.ghostty.service`; each tab is `app-ghostty-surface-transient-<pid>.scope` |
| `ls ~/Downloads \| grep -i iso` | Nothing. Where the ISO file the stick was written from sits on the laptop is unread |
| systemd 262.2, `strings` on `systemd-cryptsetup` | Holds "falling back" messages for a TPM unlock that fails. The exact line a TPM unlock logs on success is unread, so gate 3 counts the fallback line and reads the slot list |

## The stick

It sat in the laptop during these probes: `sda1` 248 MB ESP, `sda2` 5.3 GB `dakota-live`, `sda3` 1 GB `PROBE`.

| Fact | Value |
| --- | --- |
| ISO | The Bluefin testing ISO, rewritten 2026-12-17, sha256 `823b4a173fc163a7ae847c6d6faa5cfa27e60fb621159ea6e5e18388f0ba1bbd` |
| `PROBE` | `README.txt` (the laptop's), `DAKOTA-MOVE.md`, `probe.sh`, `probe-laptop.sh`, `probe-out/laptop-20261217-001116/report.txt`, and `old/` with `README.txt` and `dakota-live.conf.orig` |
| `old/README.txt` | "Dakota test boot on pavilion, 2026-12-14. The boot entry on this stick adds `module_blacklist=intel_lpss_pci,hp_wmi,hp_bioscfg`." |
| Did that test boot run | No. `probe-out` holds only the laptop's report, and the older brief quotes Geoff on 2026-12-14: "I'll do the test boot later." |
| `old/dakota-live.conf.orig`, from the 20261210 NVIDIA ISO | `linux /EFI/Linux/bootc_composefs-<128 hex>/vmlinuz`, two more `initrd` lines, and an options line that already holds `rd.driver.blacklist=nouveau modprobe.blacklist=nouveau nvidia-drm.modeset=1 nvidia-drm.fbdev=1 plymouth.use-simpledrm=1`. The NVIDIA image supplies its own arguments, and it turns `simpledrm` on for Plymouth where Classic's argument blocks it |
| `probe.sh` | Written for pavilion's live boot. It records the kernel config's LPSS and HP lines, `lsmod`, `lspci -nnk`, the kernel log, counts of `SOD3`, `ACPI Error`, and `kernel BUG` lines, the NVIDIA driver's state, the TPM, Secure Boot, `bootctl status`, and the tools present. It isn't in the repo |
| Default entry | The plain `Bluefin Live` entry, with no HP argument, since 2026-12-14 |

## Music and what depends on it

dubplate's status file is `~/Projects/dubplate/docs/STATUS.md`. It says dubplate 0.8 targets orpheus, that
"no deploy has run", that the 0.8 library comes from pavilion's `~/Music`, that pavilion's Navidrome "retires
once dubplate launches", and that the `catalog` chain runs on pavilion, where three of its tasks read `~/Music`.
So dubplate isn't live, and pavilion's `~/Music` is still a source for work in flight.

Gate 2's dubplate check comes from three reads. dubplate's `BACKLOG.md:485` holds the open item `#207`,
"Bring pavilion's `~/Music` into dubplate on orpheus with `catalog`'s folder-admit command", which adds: "How
the files reach orpheus is the launch spec's call." `env/dubplate-server.env.template:38` sets
`DUBPLATE_LIBRARY_ROOT=/srv/music/library`. `scripts/deploy.sh` holds the default ssh target. So the library
no longer comes from pavilion's `~/Music` when #207 is closed, no dubplate session is live on pavilion, and
files sit under the library root on orpheus. dubplate's launch spec isn't written, so a check it names is
added on the day. `music-backup:39` is `exec rclone copy "$HOME/Music" r2:music-library/library --exclude
'.artist-images/.*.part'`, and gate 2's `rclone check` takes the same paths and exclude. Pavilion's `~/Music`
is 42 GB in 99 album folders, by the brief.

| Piece | Where | Verdict |
| --- | --- | --- |
| `fresh-tracks` | `bin/.local/bin/fresh-tracks`, `fresh-tracks.{path,service}`, `tests/test_fresh_tracks.py` | Goes. Imports from the share into `~/Music` through beets |
| The share | `bluefin/etc/samba/smb.conf.pavilion`, `bluefin/etc/sysusers.d/music-share.conf` (a no-login user for a household member), the `samba_share_t` label, and a rich rule in the `FedoraWorkstation` firewall zone | Goes, with `check-drift` lines 334 to 349 and `etc-drift.md` lines 49 to 71 |
| beets | The `beets` stow package, `bluefin/uv-tools.txt:13`, `bluefin/stow-packages.txt:8`, `bluefin/home-restore-list.txt:56` | Goes |
| Navidrome | `navidrome.service`, `bluefin/Brewfile:35` | Goes |
| `artist-photos` | `bin/.local/bin/artist-photos`, `artist-photos.{service,timer}`, two test files | Goes: it fills Navidrome's image folder |
| `music-backup` | `bin/.local/bin/music-backup`, `music-backup.{service,timer}`, `tests/test_music_backup.py`, and the read-write R2 token's rows in `secrets/registry.md` and `api-tokens.md` | Goes. Revoking the token and the fate of the `music-library` bucket are dubplate's, since the bucket is its library's offsite copy |
| `shanling-sync` | `bin/.local/bin/shanling-sync`, `tests/test_shanling_sync.py` | Goes: it mirrors `~/Music` to a player's card, and no host will hold `~/Music`. Not on Geoff's list, so it's a call |
| `rufin-awake` | `bin/.local/bin/rufin-awake`, `rufin-awake.service` | Stays. It holds a sleep inhibitor while the Rufin client plays, and reads no file under `~/Music` |
| `bash/.bashrc:216` | The MusicBrainz contact for dubplate's harness | Stays |
| `bluefin/Brewfile:78` | `libarchive`, whose comment names the retired music box's inbox scripts | Stays: `bin/.local/bin/chrome-update:52` calls `bsdtar`. The comment changes |
| `bluefin/Brewfile:32` | `vandelay`, pavilion only | Stays: it is mail work |

Each music unit carries `ConditionHost=pavilion`, so Classic pavilion runs them until the wipe. That is why
their removal waits for gate 2: dubplate live, R2 holding every file, and the archive verified by the
laptop. After that Classic needs none of them. A merge changes only the repo, and Classic doesn't run setup
again, so the installed units keep running for the hours before the wipe.

## Pavilion's `/etc` drops and their verdicts

`find bluefin/etc` lists the staged files. `check-drift` holds pavilion's legs at lines 310 to 358.

| File | Verdict on Dakota |
| --- | --- |
| `systemd/system/{maintain-projects,phonebook-gate,phonebook-nightly}.service` | Each has `ConditionHost=pavilion`, `Environment=HOME=/var/home/<user>`, and an `ExecStart` under that path: two hits a file. They take the `/home/<user>` spelling, since Dakota's passwd home is `/home/<user>`. `tests/phonebook-units.test.sh:48-49` asserts the old spelling and changes with them |
| `sudoers.d/cleanroom` | One rule: `<user> ALL=(cleanroom) NOPASSWD:SETENV: /usr/bin/python3 -I /var/home/<user>/.dotfiles/* _child *`. `cleanroom` runs `sudo -n -u cleanroom --preserve-env=<names> -- /usr/bin/python3 -I TOOL _child NAME STEP`, with `TOOL = Path(os.path.realpath(__file__))`. On Dakota `/home` and `/var/home` are both real paths, so `realpath` returns whichever spelling the caller started from, and sudo matches the path as typed. The file gets a rule for each spelling, and `tests/test_cleanroom.py` gains a case that builds the argument list for both |
| `avahi/avahi-daemon.conf.pavilion` | Stays if Dakota ships Avahi: it turns IPv6 off so Thread border routers stop causing `pavilion-3.local`. `workstation-sync` and SSH use `pavilion.local`. Whether Dakota ships `avahi-daemon` is unread; `probe-pavilion.sh` lists it |
| `gdm/custom.conf.pavilion` | Stays as the end state. During the move the auto-login file stands in |
| `samba/smb.conf.pavilion`, `sysusers.d/music-share.conf` | Go with the music |
| The firewall rule | Goes with the share. The zone name `FedoraWorkstation` is Fedora's; Dakota's firewall is unread, and nothing else on pavilion opens a port |
| `systemd/zram-generator.conf.d/10-larger-zram.conf`, `selinux/oomd-cgroup-kill.te`, `systemd/system/systemd-remount-fs.service` | Classic only. Dakota runs zswap and AppArmor. They go when the last Classic host goes |
| `chromium-policies/*.json` | Four files. Chrome's folder gets the same policies on Dakota, so the Chromium install path goes |
| The rest | `bluetooth/main.conf`, `modprobe.d/btusb-no-autosuspend.conf`, both `NetworkManager` files, `logind`, `resolved`, the two oomd drop-ins, `sysusers.d/cleanroom.conf`, `udev/51-android.rules`: as the laptop's move left them |

## The chain tab tools

`docs/STATUS.md`'s list of the laptop's loose ends doesn't hold this port. Three pieces key on Ptyxis.

| Piece | Today | On Dakota |
| --- | --- | --- |
| `bin/.local/bin/claude-as:44-49` | `chain --tab` runs `ptyxis --tab -T "$name" -d "$main" -- bash -lic '...'`. Without `ptyxis` it prints the command to run and exits 1 | `ptyxis` is absent, so every call falls back. `ghostty +new-tab` exists; whether it takes a working directory and a command is unread, because the action can't be asked for help |
| `bin/.local/bin/claude-kill:36` | Rule 5 matches `ptyxis-spawn-*.scope` | The scope is `app-ghostty-surface-transient-<pid>.scope`, so rule 5 never fires |
| `systemd/.config/systemd/user/ptyxis-spawn-.scope.d/10-memory-cap.conf` | `MemoryMax=18G`, `MemorySwapMax=4G`, written after a 24 GB runaway on pavilion on 2026-12-10 | No cap applies. systemd reads a drop-in folder named for a unit's dashed prefix, which is how the Ptyxis file and `app-flatpak-co.hyprlab.Hylki-.scope.d` already work, so `app-ghostty-surface-transient-.scope.d` is the same mechanism on a new name |

The handoff merged in pull request 332 with two findings open: a failing `ptyxis` prints no fallback, and a
status line that merely starts with "approved" passes.

`claude-as chain --tab` takes exactly one argument, an approved spec's path, and builds the fixed "Chains"
start prompt itself, so it starts a real chain and has no test mode. `references/chains.md`, "A tick",
launches any task with no parent or whose parent merged, and no rule limits a start to named tasks. The spec's
three starts therefore carry one sentence in their prompts, `Launch only these tasks: <names>.`, and starts A
and B open with `claude-as chain --name NAME PROMPT`. Start C has one task left, so it opens with `--tab`, and
that call is the tab tool's live check on Ghostty.

## Searches

`git grep -il` over the repo, 2026-12-17. "Live" leaves out `docs/specs`, `docs/plans`, `docs/research`,
`docs/decisions`, `docs/HISTORY.md`, the archive, eval results, and fixtures, which are history.

| Pattern | Files | Live | Disposition |
| --- | --- | --- | --- |
| `pavilion` | 160 | not counted | Too broad to list. The host-bound lines that matter are the units' `ConditionHost`, `check-drift` 310 to 358, `bluefin/Brewfile` 32 and 35, `bluefin/bootstrap.sh` 246 to 250, and `etc-drift.md`; each sits in a row above |
| `fresh-tracks` | 14 | 8 | `fresh-tracks`, `smb.conf.pavilion`, `etc-drift.md`, `scripts/check.sh`, `artist-photos.service`, `fresh-tracks.service`, `tests/test_artist_photos_units.py`, `tests/test_fresh_tracks.py`: all task 8 |
| `samba\|smb.conf\|smbd` | 11 | 6 | `check-drift`, `smb.conf.pavilion`, `bluefin/home-archive.sh:65`, `etc-drift.md`, `music-backup.service`, `tests/home-archive.test.sh`: task 8 |
| `beets` | 23 | 16 | `README.md`, the two `beets/` files, `artist-photos`, `fresh-tracks`, `smb.conf.pavilion`, `home-restore-list.txt`, `stow-packages.txt`, `uv-tools.txt`, `etc-drift.md`, `docs/STATUS.md`, `secrets/registry.md`, two units, two tests: task 8 |
| `navidrome` | 17 | 13 | `coverrule.py`, `artist-photos`, `Brewfile`, `scripts/check.sh`, `secrets/registry.md`, three units, two tests: task 8. `vps-conventions/SKILL.md` and two `docs/model-review` files name the retired music box and stay |
| `music-backup` | 8 | 6 | `music-backup`, `api-tokens.md`, `scripts/check.sh`, `secrets/registry.md`, the unit, the test: task 8 |
| `Music` | 41 | 29 | Adds `check-drift`, `shanling-sync`, `Brewfile`, `music-share.conf`, `fresh-tracks.path`, `music-backup.timer`, `tests/test_shanling_sync.py` to task 8. `BACKLOG.md`, `bash/.bashrc`, `rufin-awake`, and `rufin-awake.service` stay |
| `chromium` | 79 | 48 | Task 9 takes the install path: `bluefin/layered-packages.txt`, `bluefin/bootstrap.sh` 223 to 233, `bluefin/home-archive.sh:51`, `chromium-browser.desktop`, `update-widevine`, the two `widevine-update` units, `check-drift`, the four policy files' Chromium target, and the doc lines that say pavilion runs Chromium. `chromium-launch` and `chromium-shot` keep their names: both already start whatever `dev-browser` picks, and a rename would touch every caller for no change in behaviour. `.gitignore`, `cleanroom`, `sportsyou`, and `tooling/mcp-servers.json` name a profile folder or a flag and stay |
| `ptyxis` | 51 | 29 | Task 3 takes `claude-as`, `claude-kill`, the drop-in, `tests/claude-as.test.sh`, `tests/test_claude_kill.py`, and `oom-defense.md`. Task 9 takes the Ptyxis halves once no host runs it, with `claude/.claude/CLAUDE.md`, `terminal-capture.md`, and `gnome-settings.txt`. `kitty.conf`, the Ghostty config, `claude-block-pass`, `pass-sitting`, and `proton-pass/SKILL.md` mention it in comments; task 9 reads each |
| `has_rpm_ostree` | 19 lines in `bootstrap.sh` and `check-drift` | 19 | Task 9 removes the Classic side of each |

`scripts/check.sh:149` is the pytest leg's path pattern. It names `artist-photos`, `fresh-tracks`,
`music-backup`, and `shanling-sync` among the scripts, and holds two unit patterns, `music-backup\.` and
`navidrome\.service|fresh-tracks\.service|artist-photos\.(service|timer)`. All six leave it in task 8.

## The laptop log's lessons, and where each lands

`bluefin/dakota-move-log.md` has about 90 rows. These are the ones that ask for a runbook change.

| Lesson | Where it lands |
| --- | --- |
| Name the ISO build and test a good first boot | Gate 1 records the ISO's checksum and build; the card names both |
| Checksum the ISO, and run `sudo true` in the live session | `hp-fix.sh stick` takes the ISO file's sha256 into `stick-facts.tsv`, gate 1 logs it, and `hp-fix.sh installed` runs under `sudo` and starts with `check` |
| Set the host name with `hostnamectl` once `sudo` works | `move-start.sh`, before anything reads the host name |
| Put long first-boot commands in a script (#180) | `move-start.sh` on the stick |
| Launch the session from a short repo script with its start prompt | `move-start.sh` on the new system. The card gives the old system's launch as one line |
| `claude-sudo-setup` before any push | `move-resume.sh` fills the cache at each login. Pavilion's session pushes nothing before owner step 19 |
| One opening sitting | Owner steps 3 to 7 |
| Facts file and the helper's public SSH key on the stick | The facts file goes in the bundle and holds the key. The key reaches pavilion as the second line of the `verified-by` marker the laptop's `verify` writes to R2 |
| Remote Control on both hosts from step zero | Owner step 3, and `move-start.sh` passes `--remote-control` |
| A sitting script in the repo that skips finished steps and deletes the old agents last | `move-kit.sh sitting`. It runs after the archive is uploaded and verified, since the agents fetch the archive's key. It renews each agent in place and deletes none, so the lesson's "last" has nothing left to order |
| The wipe waits for a machine check of two named copies | Gate 2 |
| The stick is made only after `verify` prints OK | `move-kit.sh sitting` writes the bundle last, and refuses without the marker. `stick` runs before it and copies only scripts |
| A helper brief in the repo | `bluefin/move-helper-brief.md` |
| Install `mise` early | `move-start.sh` |
| Syncthing counts skip `.stversions` | The instructions' count comparison |
| The launch installs the `claude-code@latest` cask | `move-start.sh` |
| Name each item's vault | The instructions name vaults, never item titles |
| Start the session in a folder with no history, such as `~/move` | `move-start.sh` |
| Authenticator and Firefox sign-in in the opening sitting | Left after the install: both need the new system. They are owner steps 15 and 18 |
| The session keeps `docs/STATUS.md` current, and resuming is "continue the move" | `move-resume.sh`'s prompt. Pavilion's session pushes nothing before owner step 19, so it keeps `~/move/steps.md`, and the laptop's session keeps `docs/STATUS.md` and the log |
| Fetch the key after the download (#173) | Unchanged in `home-archive.sh`; #173 stays on touch |
| `ip -4 -brief addr`, `sudo blkid -t TYPE=crypto_LUKS -o device`, `claude-pass find PATTERN` | The instructions use each |
| The archive's default path is `~/.local/state/home-archive` | The kit and the helper brief use it |
| MOK enrollment | Left out: Secure Boot is off on pavilion |
| The external drive | Left out: the laptop's move dropped it. The second copy is the laptop's download |
| The `claude-refs` gate leg is host-aware (log row 13) | Half done. The check has a `host-ok` marker, and 13 lines still lack it, so the gate exits 1 on Dakota. Task 1 marks them |
| Firefox is stock with `user.js` | Already on `main` |

The laptop's launch carried eight deny rules, and pavilion's launch carries the same eight: `Bash(pass-cli *)`,
`Bash(secret-tool lookup *)`, `Bash(secret-tool search *)`, `Bash(keyctl *)`, `Bash(wl-paste *)`,
`Read(//dev/shm/**)`, `Grep(//dev/shm/**)`, and `Read(~/.local/share/proton-pass-cli/**)`. The restart file
adds two: `Read(~/.local/state/dakota-move/**)` and `Grep(~/.local/state/dakota-move/**)`.

## Geoff's answers

All from 2026-12-17, as the brief quotes them.

- "My goal is to learn from the thinkpad migration to make the experience much smoother."
- "The samba music share should be eliminated, the home directory should be cleaned and pruned before the
  migration."
- "During the migration, I'll install dakota, then claude code. I'll establish a remote control session with
  the thinkpad. The installer medium will have instructions for claude, and all the passwords it needs to get
  started. The goal is minimal work on the part of the user, with claude code driving the pavilion setup after
  it's been wiped."
- "I'll migrate Pavilion once dubplate is up and running, so we won't need to worry about music."
- "We'll need to test the hp setup first, which I'm assuming we can just do with the bootable usb-c drive.
  Once that's proven we can do 2", where 2 is the gaming image.

Standing: "minimally disruptive, and won't leave behind a bunch of cruft"; "all the work done to make bluefin
work on this HP hardware is preserved"; "good gaming experience". The brief's nine decisions are his, with one
correction from the coordinating session after the first draft: in decision 5's list of the bundle's contents
his one choice was the account password, and the rest were Claude's defaults. The same session moved
`music-retire`'s merge to gate 2. Of the
three approaches he passed over two: patching the laptop's card with the roles swapped ("far too many steps"),
and baking the arguments into a derived image, which the design-scale rule excludes.

## The restart, as designed and not yet run

The brief asks for a rehearsal on the laptop before the spec names commands. This session may not change system
state, so nothing below has run. Task 2 builds the script, and the rehearsal follows its merge.

| Question | Design | Rests on |
| --- | --- | --- |
| Where the password lives between restarts | `~/.local/state/dakota-move/account`, mode 0600 in a 0700 folder, on the LUKS disk | Assembled. A TPM-bound `systemd-creds --user` credential was weighed: with auto-login on, whoever holds the running machine can decrypt it, so it adds nothing |
| What starts Claude again | An XDG autostart entry that runs `move-resume.sh` at each auto-login | The laptop already starts `sportsyou.desktop` this way |
| How the keyring opens | `move-resume.sh` pipes the password to `/usr/libexec/oo7-daemon --login --replace`, then polls the default collection's `Locked` property over `busctl` each second for `b false`, for up to 30 seconds | Documented in `oo7-daemon --help`. Unrehearsed: nobody has run it under GDM auto-login, where the laptop asks for the keyring password once a boot |
| How `sudo` works | `move-resume.sh` writes the password to `/dev/shm/claude-sudo-$UID`, the file `claude-askpass` prints | Read from source: `claude-askpass`, `claude-sudo-setup` |
| What the session resumes | `ghostty -e claude --resume NAME --remote-control NAME --permission-mode auto`, with the prompt "continue the move". `arm` takes the name and the folder, so the laptop's rehearsal and pavilion's move use one script | `claude --help`. Whether a resumed session keeps its Remote Control listing is unrehearsed |
| What ends it | The cleanup deletes the file, the autostart entry, and the auto-login drop | btrfs is copy-on-write, so a delete doesn't promise the blocks are gone. They stay inside LUKS |

Record 0008 says a reinstall restores nothing from the old keyring, and that holds here: the bundle carries
credentials made new before the wipe, never a copy of the old keyring.

Proton throttles an agent after about four quick sign-ins, so the sitting spaces its calls 150 seconds apart, as
the laptop's did. The laptop's card said "No agent is renewed in place", and its commands were `pass-cli agent
create NAME --expiration 3m --vault "Age key"` for the scripts agent, and `pass-cli agent create` with one
`pass-cli agent access grant` per row of the grant map for the Claude agent. Pavilion's sitting renews instead.

pass-cli's docs page, `https://protonpass.github.io/pass-cli/commands/agent/`, read 2026-12-17:

| Command | What the page says |
| --- | --- |
| `agent create <NAME> --expiration <EXPIRATION> [--vault <VAULT_NAME>]` | Expirations `1h`, `1d`, `1w`, `1m`, `3m`, `6m`, `1y`. The output is JSON with `token` and `instruction` fields. "This is the only time the token value is shown" |
| `agent renew <NAME> --expiration <EXPIRATION> [--output human\|json]` | "Issues a new token for the agent with a new expiration date. The old token stops working immediately. Access grants are preserved." |
| `agent list [--output human\|json]` | Lists agents with their expiry |
| `agent access grant <NAME> (--share-id \| --vault-name) [--role viewer\|editor\|manager]` | One grant a call |

The page doesn't say whether two agents may share a name, so a create-then-delete order can't be planned from
it. `renew` keeps the name and the grants: `secrets/proton-grants.tsv` holds nine `pavilion-claude` rows and
one `pavilion-scripts` row, and none needs remaking. Its cost is that the old token dies at the renewal, before
the new one is proven. The sitting covers that by storing each new token in Classic pavilion's keyring at once,
under the services `ws-pass-key` and `claude-pass` read (`proton-pass-agent` and `proton-pass-agent-claude`,
with the host attribute, and the expiry under `proton-pass-agent-expiry`), and by proving each with one read
before it writes the bundle. A failed proof stops the sitting, and `sitting --again` renews once more. Whether
pavilion's installed `pass-cli` has `agent renew` is unread, since the hook denies the command. If it lacks it,
`sitting` stops before the bundle. `secret-receive` takes a value with `zenity --entry --hide-text`, and the
sitting's dialogs do the same.

Dakota's installer leaves two LUKS slots under TPM unlock: a password slot holding its own recovery key, shown
only on its last page, and the `tpm2` slot ("Source reads"). Under question 2's default nobody saves the
installer's key. `disk-key.sh enroll` adds a `recovery` slot whose key goes to the `Infrastructure` vault
through `claude-pass` on stdin, `test` reads it back and gives it to `cryptsetup open --test-passphrase`, and
`drop-installer` wipes the password slot once gate 4 has shown the TPM unlock holds across a restart. The
laptop's owner typed the laptop's key into a vault that no agent opens. Under that answer for pavilion, Geoff
types the installer's key into Proton Pass on the laptop and tests it on pavilion, two counted steps, and the
installer's slot stays.

## Process reads

| Read | Result |
| --- | --- |
| `task-report --repo workstation --since 2026-10-15` | Actual median 23 minutes, p90 105, over 68 tasks; planned median 69.5; fix rounds median 1, p90 3; 85 planning misses in 40 of 257 merged pull requests |
| `claude-show-merge --ask-only glw907/workstation` | Among its globs: `bluefin/**`, `scripts/**`, `secrets/**`, `bash/.bashrc`, `claude/.claude/CLAUDE.md`, `check-drift`, `claude-kill`. Every task here touches one, so every task is Ask |
| `claude-sessions` | Two interactive sessions in `~/.dotfiles`: the one that dispatched this spec, and one named "Home directory cleanup" |
| Usage, from the brief | 70 percent of the week for all models and 32 for Fable on 2026-12-17, resetting 2026-12-18 |
| Denials log, last 30 days | Nine rows. Classes a task here could meet: writing and running a probe script from a scratch folder (2026-11-20), an edit to the live `~/.claude/settings.json` (2026-11-24), `git add` with `git commit` of `CLAUDE.md` on `main` (2026-12-11), and a polling loop over an output file (2026-12-17) |
| Open pull requests | 342, `playback-merge-terms`, changes how a chain merges. None touches `bluefin/DAKOTA-MOVE.md` or claims record 0009 |
| `docs/decisions/` | 0001 to 0008. The next free number is 0009 |
| `git log -- bluefin/DAKOTA-MOVE.md` | Last commit `813fa005`. The laptop spec's task 6 hasn't run, so its rewrite hasn't landed |
| `.claude/skills/dotfiles-pass/SKILL.md` | `check-drift`, `secrets/**`, and `bash/.bashrc` are secrets paths: a second reviewer reads the change |

## Backlog sweep, scoped

`BACKLOG.md` has two milestones, `claude-config-alignment` and `dev-speed`. This work closes neither.

| Item | Verdict |
| --- | --- |
| #180 Put a move card's long first-boot commands in a script | Fold into task 5: `move-start.sh` |
| #176 Read the static host name for the GDM drop, and probe sudo once per setup | Fold its first half into task 6, which touches `bluefin/bootstrap.sh:250` and `check-drift:312`; both call `hostname` today. Its `sudo` half stays, reworded |
| #174 Two blind spots in `check-drift`'s `/etc` leg | Fold its first half into task 6. `etc_pair` runs `diff` as the user even when `sudo -n true` succeeds, so the mode 0440 `/etc/sudoers.d/cleanroom` reads as changed on every run, and gate 7's `check-drift` line couldn't pass. The second half stays, reworded |
| #173 Harden `ws-pass-key`'s cache path | Keep: no task touches `ws-pass-key` |
| #175 Check Chrome's RPM signature | Keep: no task touches `chrome-update` |
| #163 Pavilion's nightly `cairn-tripwire.service` fails with status 127 | Keep, and read again after the move: a fresh install may clear it |
| #109 Chromium trim | The laptop spec closes it at its gate 4. Task 9 finishes what it left for pavilion |

## Choices screened

Zimmermann's seven tests, by `planning-a-system.md`. Four pass. Screened out, one line each: the gaming image
(undone by `bootc rollback`); the stream pavilion lands on (undone by `bootc switch`); the kit as one script (a
script); the 30-day keep (a number, already in record 0007); `chromium-launch` keeping its name (a rename).

Task 1 writes records 0009 to 0012 with the status line `Accepted`.

### Proposed record 0009

```markdown
# A move's credentials ride the installer stick in one passphrase-locked bundle

## Status

Proposed

## Context

The house rule keeps secrets in the age store and Proton Pass only. The laptop's move followed it and cost Geoff
two sittings after the install. Geoff, 2026-12-17: "The installer medium will have instructions for claude,
and all the passwords it needs to get started."

## Decision

Options: (1) Geoff types each secret after the install, the plainest; (2) a fresh Proton sign-in on the new
install fetches them; (3) one `age` passphrase-mode bundle on the stick, opened by a script. We pick 3. The
bundle holds two renewed Proton agent tokens and the account password. Only a script opens it, and
Claude never reads it. For the move's length the account password also sits in one 0600 file on the encrypted
disk, so a restart needs nobody.

## Consequences

This is a dated exception to the rule, and it ends when the move does: the stick is wiped, the password
file is removed, and auto-login goes off. A stick lost mid-move exposes a passphrase-locked file. Undoing it
means wiping the stick and renewing the two agents. Record 0008 holds: nothing comes from the old keyring.

For pavilion's move this record supersedes five passages. In 0007: "`verify` runs on pavilion" (the laptop
runs `verify --host pavilion`), and "on Geoff's external drive" (the second copy is the laptop's download;
the 30 days stand, for the dated archive). In 0008: "He makes both Proton agents new under the host's name
... deletes the old two after gate 3a" (the sitting renews both in place before the wipe and deletes
none), "restored on pavilion before the wipe" (Authenticator's backup is imported from the laptop after the
install), and "pavilion's Authenticator holds the only working second factor" (the laptop's does).
```

### Proposed record 0010

```markdown
# Pavilion's boot arguments come from a script in the repo, never from an image

## Status

Proposed

## Context

Pavilion's BIOS crashes about 7 boots in 10 unless a kernel argument keeps the LPSS driver out. Classic set
it with `rpm-ostree kargs`. Dakota has no such command: `bootc loader-entries set-options-for-source` exists
but lacks composefs support (bootc #2161), and Dakota #2150 and #1310 disagree on whether an edited entry
lasts.

## Decision

Options: (1) type the argument at the boot menu, the plainest; (2) build a derived image with a `kargs.d`
drop-in; (3) `bluefin/hp-fix.sh`, which writes the arguments into a boot entry and checks the result. We
pick 3. Option 2 is an image pipeline for one machine. The script uses `bootc`'s own command once composefs
supports it.

## Consequences

bootc 1.17.6 builds a staged entry's options from the booted entry's line on disk, so an edit should carry
forward. Every new boot entry is still a risk until the laptop's marker test shows it. If it doesn't, a
small unit in `/etc` runs the script on each staged entry at shutdown. The string also holds `oops=panic
panic=10`, so any oops on pavilion restarts it after 10 seconds, where it would otherwise stall. Undoing it
is deleting the script and the unit. `hp-fix.sh check` is the evidence at every gate.
```

### Proposed record 0011

```markdown
# Pavilion's disk unlocks by TPM, with Secure Boot off

## Status

Proposed

## Context

Pavilion runs chains with nobody at the keyboard, so it has to reach its login screen alone. With Secure Boot
off, Dakota's installer binds the TPM slot to no PCR, and a unit it enables binds PCR 7 once Secure Boot is on
(the installer's source; Dakota #2017 describes the Secure Boot case). Geoff chose TPM on 2026-12-17.

## Decision

Options: (1) a passphrase at every boot, the plainest; (2) TPM with Secure Boot off; (3) TPM with Secure Boot
on. We pick 2. Option 1 stops every unattended restart. Option 3 adds a key enrollment on
hardware whose firmware is already the weak point.

## Consequences

TPM protects a disk taken out of the machine, and nothing more: with no PCR bound, the disk unlocks for
anything that boots on this board, so someone holding the machine could reach a root shell at boot. Turning
Secure Boot on later lets Dakota's reseal unit bind PCR 7 without a new enrollment. A recovery key in Proton
Pass is the way back in, tested as read back from there, and the installer's own key slot is removed. The
login password stays the gate once auto-login is off.
```

### Proposed record 0012

```markdown
# Music leaves the workstation when dubplate goes live

## Status

Proposed

## Context

Pavilion holds the music library, a Samba inbox, beets, a stopgap Navidrome, and a nightly backup. dubplate on
orpheus is replacing all of it. Geoff, 2026-12-17: "The samba music share should be eliminated", and "I'll
migrate Pavilion once dubplate is up and running, so we won't need to worry about music."

## Decision

Options: (1) keep the music stack on Classic pavilion, the plainest; (2) carry it to Dakota; (3) drop it from
the workstation once dubplate is live. We pick 3. Pavilion's move waits for dubplate, and nothing
music-related is restored or rebuilt.

## Consequences

The repo loses `fresh-tracks`, the share, beets, Navidrome, `artist-photos`, `music-backup`, and
`shanling-sync`, with their tests and drift checks. The pieces run on Classic until the wipe. Their
removal merges just before it, once dubplate is live and R2 holds the library: a merge changes only the repo.
Undoing it is a revert and a library pull from R2. The `music-library` bucket and its tokens become dubplate's
to keep or retire.
```

## Where the brief and the machine differ

| Brief | Machine |
| --- | --- |
| dubplate's status is at `~/Projects/dubplate/STATUS.md` | It is at `~/Projects/dubplate/docs/STATUS.md` |
| No supported per-machine way to set a kernel argument | `bootc loader-entries set-options-for-source` exists in bootc 1.17.6. Its composefs support is open as bootc #2161, so it is the route to try first and not yet the route to rely on |
| The fix script keeps the NVIDIA and `simpledrm` arguments unless the image makes one unnecessary | The NVIDIA ISO's own entry already holds the NVIDIA arguments and `plymouth.use-simpledrm=1`. The script adds only the HP arguments, and `check` reports the others |
| Geoff installs Claude Code, or the first-boot command does | The command does: it is one step fewer |
| After the install, about seven owner steps | Ten, owner steps 11 to 20: the brief's seven, with the login and Wi-Fi it lists beside them, and a GitHub device code, pavilion's first GitHub sign-in |
| Rehearse the restart on the laptop before naming commands | Not run: the writing session may not change system state. Task 2's rehearsal settles it. The laptop's disk opens with a passphrase (`lsblk` shows `nvme0n1p2` under a `crypt` device, and the laptop's log row for its first install says passphrase unlock), so every laptop restart needs Geoff for that. Its `/etc/gdm/custom.conf` already has `AutomaticLoginEnable=True`, from the repo's `bluefin/etc/gdm/custom.conf`, so the rehearsal changes no login setting. `custom.conf.pavilion` keeps auto-login off, which is why `move-start.sh` installs the laptop's file and setup holds the GDM drop until gate 7 |
| The laptop runs a marker argument through its next update | Not run, for the same reason. It follows task 1's merge |
| The stick's HP entry must be added back | True, and the stick's `probe.sh` isn't in the repo either. Task 1 adds both |
| Chain-tab tools: check the laptop's loose ends | They don't cover it. Task 3 does |
| A `ROADMAP.md` to sweep | None exists. `BACKLOG.md`'s milestones stand in |
| Removing the music pieces waits on dubplate and the wipe | `music-retire` is built before the wipe and merged last at gate 2, hours before it. Once dubplate is live, R2 holds every file, and the laptop has verified the archive, Classic pavilion needs nothing from those pieces. A merge changes only the repo, and Classic doesn't run setup again. `start.sh` clones `main` after the merge, so setup can't rebuild them. The approval is an ordinary merge, outside the owner-step count, and install day needs no laptop at hand |
| The bundle holds a GitHub token (decision 5) | It holds none. `bluefin/home-restore-list.txt` has no `.dotfiles` line, so the restore leaves the first-boot clone of `main` alone. The laptop's session writes and lands the log's rows, and pavilion clones the public repo over HTTPS, so pavilion needs no GitHub credential before the closing sitting's device code. Pavilion's session writes its finished steps to `~/move/steps.md`, which the laptop's session reads over SSH. The owner steps fall from 22 to 20 with this and the gate 2 merge |
| The move's end removes the GitHub token | No token exists to remove. Gate 7 reads `gh auth status` for the device code's sign-in |
| Home pruned before the archive | Pruned by leaving things out of the archive, never by deleting. The installer erases the disk, and a delete in a Syncthing folder would reach the laptop |
| Solasta's files come back with the restore | Only part. `home-restore-list.txt:69-71` restores Steam's `config`, `userdata`, and `steamapps/compatdata`, and `home-archive-exclude.txt:19-22` leaves out `steamapps/common`, `steamapps/shadercache`, `ubuntu12_32`, and `ubuntu12_64`. The mod files sit in the game folder under `steamapps/common`, so task 4's `solasta-mods.sh save` copies them out first: the `Mods` folder, the `UnityModManager` folder under `Solasta_Data/Managed`, `winhttp.dll`, and `Params.xml`, as the 2026-12-14 brief lists them. Proton-GE sits in the Flatpak's `compatibilitytools.d`, and the cursor fix in `compatdata/1096530/pfx` |
| The laptop helper checks pavilion at the end | Dakota's image has `sshd` (`/usr/bin/sshd`), disabled and inactive. `move-start.sh` enables it. `.ssh` is line 3 of the restore list, and `restore` extracts over what is there (`home-archive.sh:502-503`), so an `authorized_keys` in Classic pavilion's archive would replace the one `start.sh` wrote. Whether Classic pavilion has that file is unread from the laptop, so the instructions put the laptop's key back after the restore if it is gone |
| The gate is green before a task starts | `bash scripts/gate.sh` exits 1 on thinkpad-x1: 50 of 51 legs pass, and `claude-refs` prints 13 dead references in four docs, twelve of them to paths only Classic has. Unread on pavilion |
| One question for Geoff, the TPM caveat | Two: the recovery key's vault is his call too |
| One chain, with tasks waiting on the test boot and the rehearsal | Three chain starts. A tick launches a child when its parent merges and reads no log row, so the waits on gate 1, `T-restart`, and gate 7 are chain starts Geoff is asked for, never `Parent:` lines |
| `panic_on_oops=1 panic=10` on the kernel command line | `panic_on_oops` is a sysctl, not a kernel parameter of that name. The early parameter is `oops=panic`, so the string carries `oops=panic panic=10` ("Source reads") |
| `host-ok` on twelve lines | Twelve references on ten lines: `oom-defense.md` lines 91 and 164 hold two each |
| The sitting makes two new agents | It renews the two in place ("The restart, as designed") |
| The kit's stages end `sitting`, then `stick` | `stick` runs first: the wipe at gate 7 checks the stick's serial and size against the facts file, the facts file rides the bundle, and `sitting` writes the bundle straight to the stick |
| Home pruned before the archive (overlap) | A session named "Home directory cleanup" was live in this checkout while the spec was written. Its work isn't read here, and task 4's survey may overlap it |

## The done items' values today

Read on 2026-12-17 from `main` at `0a48041f`.

| Command | Today |
| --- | --- |
| `ls docs/decisions \| grep -c -E '^00(09\|10\|11\|12)'` | `0` |
| `ls bluefin/hp-fix.sh`, and the same for `probe-pavilion.sh`, `dakota-pavilion-log.md`, `move-resume.sh`, `move-kit.sh`, `move-start.sh`, `move-helper-brief.md`, `move-instructions.md`, `disk-key.sh`, `home-survey.sh`, and the five new test files | `No such file or directory` for each |
| `grep -c 'hp-fix' scripts/check.sh` | `0` |
| `grep -c 'ghostty' bin/.local/bin/claude-as`, then `claude-kill` | `0`, then `0` |
| `ls systemd/.config/systemd/user \| grep -c 'app-ghostty'` | `0` |
| `grep -c 'ptyxis' bin/.local/bin/claude-as`, then `claude-kill` | `2`, then `2` |
| `grep -c '/var/home/' bluefin/etc/systemd/system/*.service bluefin/etc/sudoers.d/cleanroom tests/phonebook-units.test.sh` | `2` for each of the three units, `1` for the sudoers file, `3` for the test |
| Task 8's search, done item 5: the six patterns plus `shanling-sync` and `artist-photos`, and `git grep -lw Music`, over live paths, `sort -u` | `34` files |
| `git ls-files \| grep -c -E PATHS`, task 8's pattern | `30` |
| `grep -c -i -E 'music\|samba\|fresh tracks' bin/.local/bin/check-drift` | `10`, at lines 334 to 347 |
| `git grep -il chromium` over live paths | `62` with the done item's own path list |
| `grep -v '^#' bluefin/layered-packages.txt \| grep -c .` | `1` |
| `grep -c 'has_rpm_ostree' bluefin/bootstrap.sh bin/.local/bin/check-drift`, summed | `19` |
| `grep -c -i 'pavilion' bluefin/DAKOTA-MOVE.md` | `21` |
| `grep -c 'with roles swapped' docs/specs/2026-12-14-dakota-laptop-design.md` | `1`, at line 413 |
| `grep -c 'Fedora 45' claude/.claude/CLAUDE.md`, then `grep -c 'Ptyxis'` | `1`, then `1` |
| `bash scripts/gate.sh`, on thinkpad-x1 | `gate exit: 1`: 51 legs run, and only `claude-refs` fails. The laptop spec recorded `gate exit: 0` on 2026-12-16, before the laptop's move |
| `python3 scripts/check-claude-refs.py check --root . 2>&1 \| grep -c dead-reference`, on thinkpad-x1 | `13`: one in `MEASURES.md` (an absolute home path), two in `browsers.md`, three in `etc-drift.md`, seven in `oom-defense.md` |
| `bash tests/claude-as.test.sh`, `tests/phonebook-units.test.sh`, `tests/home-archive.test.sh`, `tests/bootstrap-dakota.test.sh`, `tests/check-drift-pins.test.sh` | exit 0 for each |
| `bash scripts/check.sh --plan \| grep -x hp-fix` | nothing, exit 1. The plan's legs include `claude-as`, `phonebook-units`, `home-archive`, `bootstrap-dakota`, `check-drift-pins`, and `pytest` |
| `grep -c -x '.local/share/beets' bluefin/home-restore-list.txt`, then `grep -c -x '.local/state/solasta-mods'` on the same file | `1`, then `0` |
| `grep -c hostnamectl bluefin/bootstrap.sh bin/.local/bin/check-drift` | `0` and `0` |
| `grep -c -E '^\| O[0-9]+ ' bluefin/DAKOTA-MOVE.md` | `0` |
| `grep -c -E 'navidrome\|beets' bluefin/Brewfile bluefin/uv-tools.txt bluefin/stow-packages.txt` | `2`, `2`, `1` |
| `find systemd/.config/systemd/user -type f \| grep -c -E 'fresh-tracks\|music-backup\|navidrome\|artist-photos'` | `7` |
| `grep -c '_child' bluefin/etc/sudoers.d/cleanroom`, then `grep -c avahi bin/.local/bin/check-drift` | `1`, then `2` |
| `grep -c '^pavilion-claude' secrets/proton-grants.tsv` | `9`, each with the expiry `2027-01-20`. The one `pavilion-scripts` row's expiry column reads `keyring`: `ws-pass-key` keeps that date under `proton-pass-agent-expiry` |
| `for f in docs/decisions/000{7,8}-*.md; do grep -A2 -x '## Status' "$f" \| tail -1; done` | `Accepted` twice: the form task 1's item 1 reads. No record says `Superseded` today |
| `grep -c -F '#207' ~/Projects/dubplate/BACKLOG.md` | `1`, open, at line 485 |
| `ls` of the four music scripts, `beets`, `bluefin/etc/samba`, and `bluefin/etc/sysusers.d/music-share.conf` | All seven exist |
| `ls` of the zram drop-in folder, `bluefin/etc/selinux`, and the remount mask | All three exist |
| `grep -c '#180' BACKLOG.md` | `1`, at line 58; #176 is at line 61 |

## Source reads

Each read is a tag or branch named here, on 2026-12-17. The stick's build may differ from the `testing` branch,
so gate 1's probe greps the live installer for the two facts the plan leans on.

### Dakota's installer

`projectbluefin/dakota`, branch `testing`, `files/live-iso/installer/daemon.py`.

| Fact | What the file does |
| --- | --- |
| LUKS slots under TPM unlock | A password slot holding a recovery key the installer makes and shows only on its last page, and a `tpm2` slot |
| The TPM binding | With Secure Boot on, `--tpm2-pcrs=7`. With Secure Boot off, no PCR: it writes `/etc/dakota-tpm-reseal-pending` and enables `dakota-tpm-reseal.service`, whose `ConditionSecurity=uefi-secureboot` holds it until Secure Boot is on, when it reseals to PCR 7 |
| The installed entry's arguments | Taken from the live `/proc/cmdline`, minus `initrd=`, `systemd.mask=`, `root=`, `rootfstype=`, `rootflags=`, `composefs.digest=`, `BOOT_IMAGE=`, `dakota.live`, `ro`, `rw`, and `nomodeset`. Booting the stick's HP entry therefore hands the HP arguments to the installed system, and `hp-fix.sh installed` verifies and repairs |
| The new ESP | A copy of the live ESP, from which the installer deletes the two live entries, `live.cpio`, and the `.cer` file. An entry the stick gained, `dakota-live-hp.conf`, and a `default` line in `loader.conf` are copied to the internal disk, so `installed` removes both |
| The finish marker | The installer writes `/etc/dakota-live-cleanup-pending` in the live session when the install is done. `installed` waits for it |
| The live root | Moved mid-install, so `findmnt /` can't name the stick. `installed` excludes the stick by the serial in `stick-facts.tsv` |

### bootc's staging

`bootc-dev/bootc`, tag `v1.17.6`, the composefs backend's `boot.rs`, `finalize.rs`, `rollback.rs`, `state.rs`.

| Fact | What the source does |
| --- | --- |
| At stage time | `write_type1_entries` writes the new entry under `loader/entries.staged/`. Its `options` come from the booted entry's `options` line on disk, with the `composefs.digest=` value swapped. An argument must be in the booted entry before an update stages to carry |
| At shutdown | `bootc-finalize-staged.service` has `ExecStop=/usr/bin/bootc composefs-finalize-staged`, which exchanges `loader/entries.staged` and `loader/entries` |
| Task 6's unit | A oneshot with `RemainAfterExit=yes` and `After=bootc-finalize-staged.service` stops before that unit does, so its `ExecStop` edits the staged entry before the exchange |
| Status | `bootc status --format json` holds `.status.staged.composefs.verity`, `.status.booted.image.imageDigest`, and `.status.booted.image.image.image`. It needs root. The entry's `composefs.digest=` value is `v1-sha512-12:<128 hex>`, and `staged` matches the entry whose value contains the staged `verity` digest. The builder confirms the two are the same hex; if they aren't, `staged` matches on the entry's folder name |
| Rollback | Swaps the entries' order, and writes no new options |

### Kernel parameters

`Documentation/admin-guide/kernel-parameters.txt`, kernel.org, `master`: "`oops=panic` [KNL,EARLY] Always panic
on oopses. Default is to just kill the process, but there is a small probability of deadlocking the machine.
This will also cause panics on machine check exceptions. Useful together with panic=30 to trigger a reboot."
A `panic=` value above zero is the seconds before a restart. `panic_on_oops` is the sysctl
`kernel.panic_on_oops`, and `/sys/module/kernel/parameters/` on kernel 7.3.9 lists `panic`, `panic_on_warn`,
and `pause_on_oops` but no `panic_on_oops`. The same doc's `sysctl.*=` entry would take
`sysctl.kernel.panic_on_oops=1`, but it is set "right before loading the init process", and pavilion's crash
comes before that. `oops=panic` is marked `EARLY`, so the string uses it.

The panic pair rides the same string as the fix, so an entry that lost the string has lost both. A sysctl
drop-in (`kernel.panic_on_oops=1`, `kernel.panic=10`) would outlive a lost entry, but pavilion's crash comes
early in boot and nothing shows the sysctl is applied first. It isn't in the plan.

## Task 1's files

### `hp-fix.sh`, verb by verb

| Verb | Inputs the tests set | Notes |
| --- | --- | --- |
| all | `HP_FIX_ARGS`, `HP_FIX_ESP` | The ESP is the partition with GPT type `c12a7328-f81f-11d2-ba4b-00a0c93ec93b` on the disk under the root, from `lsblk -rno PATH,PARTTYPE,PKNAME,SERIAL`, mounted on a private folder and unmounted on exit |
| `stick DEVICE ISO` | a fixture ESP and `PROBE` | Writes `PROBE/stick-facts.tsv`: `serial`, `size` (bytes), `iso_sha256`, `iso_name`, `entry`. The 2026-12-17 ISO's sha256 is in "The stick" |
| `installed [--now]` | `HP_FIX_MARKER`, `HP_FIX_POLL`, `HP_FIX_TIMEOUT` | Fixture: two ESPs, one on the disk whose serial the facts file names, and one stale entry dated before the script's start |
| `staged`, `remove` | a stub `bootc` that prints a status with or without a staged digest | One line an entry, `kept` or `added`, then the staged digest and image or `staged: none` |
| `check [--digest VALUE]` | `HP_FIX_CMDLINE`, `HP_FIX_KLOG`, `HP_FIX_SYSFS` | Exit 2 with no `Linux version` line; exit 1 on a missing word of the constant, a `SOD3` line, a `kernel BUG` line, the `intel-lpss` driver folder, or a digest that differs |

### The log

`bluefin/dakota-pavilion-log.md` is one table, `| Key | Verdict | Value | Notes |`. A verdict is `pass` or
`fail`, and a row check is a fixed-string `grep -c -F '| G1 | pass |'`. `O` rows read `pass` when the step is
done, and `X` rows read `fail`. `T-marker` reads `pass` with the value `kept` or `fail` with `lost`. `G5` may
read `fail` with `rolled back`, and the move goes on. The `G1` row's value is the stick's `iso_sha256` and
`serial`; the `O5` row's value is the renewed `pavilion-claude` agent's expiry date and nothing else.

### The `host-ok` lines

`python3 scripts/check-claude-refs.py check --root .` on thinkpad-x1 prints 13 dead references. One is
`MEASURES.md`'s absolute home path, reworded to the `~/Projects/` form. The other twelve sit on ten lines.

| File under `claude/.claude/docs/` | Line | Path cited |
| --- | --- | --- |
| `bluefin-admin/browsers.md` | 21 | `~/.config/chromium` |
| `bluefin-admin/browsers.md` | 59 | `/etc/chromium/policies/managed/` |
| `bluefin-admin/etc-drift.md` | 8 | `/etc/chromium/policies/managed/` |
| `bluefin-admin/etc-drift.md` | 31 | `/usr/etc/bluetooth/main.conf` |
| `bluefin-admin/etc-drift.md` | 47 | `/usr/etc/avahi/avahi-daemon.conf` |
| `oom-defense.md` | 91 | `/usr/lib/systemd/user/slice.d/10-oomd-per-slice-defaults.conf` and `/usr/lib/systemd/oomd.conf.d/10-oomd-defaults.conf` |
| `oom-defense.md` | 106 | `/etc/systemd/user.conf.d/` |
| `oom-defense.md` | 118 | `/etc/systemd/zram-generator.conf.d/10-larger-zram.conf` |
| `oom-defense.md` | 144 | `/etc/systemd/user.conf.d/10-oom-continue.conf` |
| `oom-defense.md` | 164 | The same two as line 91 |

The marker already appears 4 times in `browsers.md` and 13 in `etc-drift.md`.

### Records 0007 and 0008, the passages 0009 supersedes

| Record | Line | Passage | For pavilion's move |
| --- | --- | --- | --- |
| 0007, Decision | 17 | "`verify` runs on pavilion" | The laptop runs `verify --host pavilion` |
| 0007, Consequences | 21 | "in R2 and on Geoff's external drive, for 30 days" | No external drive. The second copy is the laptop's download, and the 30 days stand for the dated archive |
| 0008, Decision | 16 | "He makes both Proton agents new under the host's name ... deletes the old two after gate 3a" | The kit's `sitting` renews both in place before the wipe and deletes none |
| 0008, Decision | 18 | "Authenticator's entries move by its encrypted backup, restored on pavilion before the wipe" | The backup is imported from the laptop at owner step 18 |
| 0008, Consequences | 23 | "While the laptop is down, pavilion's Authenticator holds the only working second factor" | While pavilion is down, the laptop's does |

Both records keep the status `Accepted`. Each passage gains `(Superseded by 0009 for pavilion's move.)` on its
own line of the paragraph, so `grep -c` prints `2` for 0007 and `3` for 0008.

## Tasks 4 and 5

### The survey's lists

`home-survey.sh list` sorts each top-level entry of `$HOME`. An entry on neither list reads `decide`.

| Verdict | Entries |
| --- | --- |
| `keep`: `bluefin/home-restore-list.txt` names it or a path under it | `.bash_history`, `.clasprc.json`, `.claude`, `.config`, `.contacts`, `corpus`, `Documents`, `.gnupg`, `.local`, `Pictures`, `Projects`, `.ssh`, `.var`, `.vdirsyncer` |
| `drop`: caches and tool data | `.cache`, `.npm`, `go`, `.dotnet`, `.java`, `.homebrew`, `Android`, `.android`, `.emulator_console_auth_token`, `Downloads`, `Desktop`, `.mozilla`, `.subversion`, `.vscode`, `.zprofile`, `.zshrc` |
| `drop`: setup rebuilds it | `.dotfiles`, `.bashrc`, `.profile`, `.gitconfig`, `.bash_blog_functions`, `.bash_logout`, `.bash_profile`, `Public`, `Templates`, `Videos`, `Music`, `.claude.json` |

`bluefin/home-archive-exclude.txt` today: `./.cache`, `./.npm`, `./.local/share/containers`,
`./.local/share/flatpak`, `./.local/share/mise`, `./.local/share/pnpm`, `./.local/share/uv`,
`./.local/share/Trash`, `./Android`, `./.android/avd`, `./go/pkg`, `./.local/share/go/pkg`, `./Downloads`,
`./home-archive`, `./.local/state/dakota-move`, `./.var/app/*/cache`, the four Steam paths
(`steamapps/common`, `steamapps/shadercache`, `ubuntu12_32`, `ubuntu12_64`), `node_modules`, and `.svelte-kit`.

The answers file is `~/.local/state/home-archive/answers.tsv`: a path, a tab, and `keep` or `drop`, one line
for each `decide` entry. It rides inside the home tar, with its hash in `manifest.txt`, and `upload` also puts
it at `<host>/<date>/answers.tsv`. `restore` reads the R2 object, or the copy in a `--from` folder, because it
needs the answers before it extracts the tar. `check-list` reads the local file.

### Solasta's pieces

The Flatpak game folder is `~/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common/Slasta_COTM`,
app 1096530. `save` copies `winhttp.dll`, `doorstop_config.ini`, `Solasta_Data/Managed/UnityModManager/` (with
`Config.xml` and `Params.xml`), and `Mods/SolastaUnfinishedBusiness/`: Unity Mod Manager 0.27.10a and the
Unfinished Business mod. The prefix is `steamapps/compatdata/1096530/pfx`, and Proton-GE sits in
`compatibilitytools.d`. `place` reads `steamapps/libraryfolders.vdf` for the library that lists app 1096530,
and `--wait` reads `steamapps/appmanifest_1096530.acf` for `StateFlags` `4`, Steam's "fully installed".

### The kit's facts files

| File | Written by | Fields |
| --- | --- | --- |
| `PROBE/stick-facts.tsv` | `hp-fix.sh stick`, on the laptop | `serial`, `size`, `iso_sha256`, `iso_name`, `entry` |
| `~/.local/state/move-kit/facts.tsv`, which rides the bundle | `move-kit.sh`, on Classic pavilion | `archive_date`, `archive_sha256` (of the archive's `manifest.txt`), `marker_key` (`pavilion/<date>/verified-by-thinkpad-x1`), `verifier_host`, `verifier_pubkey`, `stick_serial`, `stick_size`, `iso_sha256`, `agent_expiry`, `stream` |

The marker object's first line is the sha256 of the archive's `manifest.txt` and its second the verifying
host's public SSH key. `upload` removes every `verified-by-*` object under its date, so a second `archive`
voids an older marker even on the same day. The bucket is `workstation-backup`, read by key through
`home-archive.sh`'s `r2_get`.

`move-kit.sh check` prints one line a fact: the marker's hash, each token's proof read, the five files on
`PROBE`, and the stick's serial, size, and checksum against the facts file and the log's `G1` row.

### The ten deny rules, as exact strings

`Bash(pass-cli *)`, `Bash(secret-tool lookup *)`, `Bash(secret-tool search *)`, `Bash(keyctl *)`,
`Bash(wl-paste *)`, `Read(//dev/shm/**)`, `Grep(//dev/shm/**)`, `Read(~/.local/share/proton-pass-cli/**)`,
`Read(~/.local/state/dakota-move/**)`, `Grep(~/.local/state/dakota-move/**)`.

## Task 8's files

`git ls-files | grep -E PATHS` prints these 30, which the task removes.

| Group | Files |
| --- | --- |
| Scripts | `bin/.local/bin/artist-photos`, `fresh-tracks`, `music-backup`, `shanling-sync` |
| beets | `beets/.config/beets/config.yaml`, `beets/.config/beets/plugins/coverrule.py` |
| `/etc` drops | `bluefin/etc/samba/smb.conf.pavilion`, `bluefin/etc/sysusers.d/music-share.conf` |
| Units, under `systemd/.config/systemd/user/` | `artist-photos.service`, `artist-photos.timer`, `fresh-tracks.path`, `fresh-tracks.service`, `music-backup.service`, `music-backup.timer`, `navidrome.service` |
| Tests | `tests/test_artist_photos.py`, `test_artist_photos_units.py`, `test_fresh_tracks.py`, `test_music_backup.py`, `test_shanling_sync.py` |
| Fixtures, under `tests/fixtures/artist-photos/` | `apple-page-bravo.html`, `bandcamp-page.html`, `deezer-albums-3001.json`, `deezer-albums-3002.json`, `deezer-search-charlie.json`, `discogs-artist-1001.json`, `itunes-lookup-2001.json`, `itunes-search-bravo.json`, `musicbrainz-alpha.json`, `wikidata-Q1001.json` |

Lines the task edits in files that stay:

| File | Lines | What goes |
| --- | --- | --- |
| `scripts/check.sh` | 149 | Four script names and two unit patterns in the pytest leg's path pattern |
| `bin/.local/bin/check-drift` | 334 to 349 | The share's leg: two `etc_pair` calls, the label check, the firewall check |
| `bluefin/Brewfile` | 33 to 35 | Two comment lines and the `navidrome` line. Line 78's comment changes |
| `bluefin/uv-tools.txt` | 9 to 13 | Four comment lines and the `beets` line |
| `bluefin/stow-packages.txt` | 8 | `beets` |
| `bluefin/home-restore-list.txt` | 56 | `.local/share/beets`, removed in task 4 |
| `bluefin/home-archive.sh` | 65 | `etc/samba/smb.conf` in the root-owned list |
| `tests/home-archive.test.sh` | 62, 64, 158, 161, 165, 288 | The Samba fixture and its assertions |
| `claude/.claude/docs/bluefin-admin/etc-drift.md` | 49 to 71 | The share's entry |
| `README.md`, `docs/STATUS.md` | 88, 9 | `beets` |
| `scripts/secrets/local-line.sh` | 12 | A comment that names `artist-photos` as a reader |
| `claude/.claude/docs/cloudflare-estate/api-tokens.md` | 34, 64, 67 | The music bucket's token rows, marked dubplate's |
| `secrets/registry.md` | the music token rows | The same |

Files that may still match task 8's search afterwards: `secrets/registry.md` and `api-tokens.md`, for the
token rows; `claude/.claude/skills/vps-conventions/SKILL.md`, which names the retired music box; and what
tasks 4 to 7 add or may add, `bluefin/home-archive-exclude.txt`, `bluefin/home-survey.sh`,
`tests/home-survey.test.sh`, `bluefin/move-kit.sh`, `tests/move-kit.test.sh`, `bluefin/DAKOTA-MOVE.md`,
`bluefin/README.md`, `bluefin/move-helper-brief.md`, `bluefin/move-instructions.md`, and the log,
`bluefin/dakota-pavilion-log.md`, whose gate 2 and gate 6 rows name the music checks. Today the search
prints 34 files: 19 of the 30 removed, and the 15 that stay, which are the 14 in the table above and
`vps-conventions/SKILL.md`. `bash/.bashrc:216` and `rufin-awake` match none of the patterns.
