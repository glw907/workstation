# Evidence for the thinkpad-x1 move to Bluefin Dakota

Spec: `../specs/2026-12-14-dakota-laptop-design.md`. Brief: `../plans/2026-12-14-dakota-laptop-spec-brief.md`.

Every read here ran on thinkpad-x1 on 2026-12-14, while it ran Bluefin DX (Classic); the reads behind "Geoff's
answers" and the four sections after it ran on 2026-12-15. Nothing was installed, written to the USB stick or
the external drive, backed up, or read from Proton Pass or Authenticator's files. Household members are named
by role, and one account address and a few file names are left out, because this repo is public.

## What Dakota's source says

Read from `projectbluefin/dakota`, branch `testing`, with `gh api`. The stick holds `stable-20261210`, which may
differ, so gate 1 settles each inferred line.

| Fact | Source | Kind |
| --- | --- | --- |
| The installer erases the whole disk to an ESP and one btrfs root, with LUKS on by default | `docs/live-iso.md` | Documented |
| "Unlock at Startup" offers Automatically (TPM) or With a passphrase, typed at every start | `docs/live-iso.md` | Documented |
| Both unlock choices get a recovery key, shown only on the final page as text and a QR code, and "forgotten when the user leaves the final page" | `docs/live-iso.md` | Documented |
| Flatpaks download after the install, so the first session needs a network and has no browser in the dock for a while | `docs/live-iso.md` | Documented |
| The ISO's ESP holds Fedora's Microsoft-signed shim as `EFI/BOOT/BOOTX64.EFI`, `mmx64.efi`, Dakota's signed systemd-boot as `grubx64.efi`, and `Enroll Dakota Secure Boot key.cer` | `files/live-iso/build.py` lines 425 to 495, `elements/bluefin/fedora-shim.bst` | Read from source |
| The installer queues the key with `mokutil --import`, password `dakota`, when its Secure Boot option is on and the key is not enrolled; "A Secure Boot key that cannot be queued does not fail the install" | `files/live-iso/installer/daemon.py` lines 880 to 950 | Read from source |
| The later path is `ujust enroll-secure-boot-key`, then MokManager: "Enroll MOK", "Continue", "Yes", password `dakota`, "Reboot" | `files/secure-boot/dakota-secure-boot`, `files/just-overrides/system.just` | Read from source |
| What the stick does when booted with Secure Boot on and no key enrolled | no doc states it | Inferred: shim opens MokManager, and the key is enrolled from the `DAKOTA` volume |
| The stick's entry carries NVIDIA kernel arguments, so it is the `dakota-nvidia` ISO. On a machine without NVIDIA the installer rewrites `.origin` to the plain image, and `dakota-nvidia-switch.timer` starts `uupd.service` two minutes after startup. The machine runs the NVIDIA image until that update is applied and it restarts | `docs/live-iso.md`, `PROBE/dakota-live.conf.orig` | Documented, and read from the stick |
| No `rpm-ostree`; `/opt` links to `/var/opt` | pavilion brief; 2026-11-20 session | Carried over |
| Where the user's home sits | `files/bindmounts/home.mount` binds `/var/home` at `/home` (`What=/var/home`, `Where=/home`), and `elements/bluefin/migrate-var-home-passwd.bst` rewrites the account's home to `/home/<user>` | Read from source, on branch `testing`. The home is `/home/glw907`. `/var/home/glw907` still opens there; only text compared with `$HOME` or the working folder differs. `~/.claude/projects` names its folders after the path, so the restored `-var-home-glw907-*` folders are reached through links (see "The rework, 2026-12-15") |

## The USB stick

`lsblk`: `sda1` 248M (ESP, not mounted), `sda2` 5.3G `dakota-live`, `sda3` 1G `PROBE`. Read only:

- `PROBE/README.txt`: one command, `sudo bash /run/media/*/PROBE/probe.sh`, and "Do not run the installer."
- `PROBE/dakota-live.conf.orig`: title `Bluefin Live`, version 20261210, with `dakota.live`, the nouveau and
  `nvidia-drm` arguments, `lockdown=integrity`, and a `composefs.digest`. It has no HP argument, so the laptop's
  entry is this file under a new title.
- `PROBE/probe.sh` checks `smbd avahi-daemon distrobox podman brew flatpak getenforce sestatus restorecon age
  rclone rsync ujust bootc systemd-cryptenroll mokutil gamemoded steam`. It doesn't check `zenity`, `secret-tool`,
  `rpm2cpio`, `cpio`, `bsdtar`, `git`, `jq`, the touchpad, Wi-Fi, whether `/etc` and `/opt` are writable, the
  keyring service, or the image name. The spec's `probe-laptop.sh` adds those, and `command -v` for `gh` and
  `rpm-ostree`, since gate 1 passes only on what the reports hold.

The repo holds no copy of `probe.sh` (`git grep -l probe.sh` lists only eval results and record 0001).

## Chrome

From the 2026-11-20 session the brief names: Chrome needs 32 shared libraries and `stable-20261106` ships all of
them; the check was static, because the classifier refused to run a downloaded binary in a container; "Chrome
for Testing" can't serve, since the Claude extension needs regular Chrome; that session's later plan to make
Firefox the daily browser is superseded by Zen and isn't carried here.

Read today:

| Check | Result |
| --- | --- |
| `file /usr/bin/chromium-browser` | A Bash script, so Playwright already starts the browser through a wrapper |
| `ls /opt/google/chrome/chrome` | Missing; `/opt -> /var/opt`, owned by root |
| `ls /etc/opt/chrome` | Holds `native-messaging-hosts` only; no `policies` |
| `ls /etc/chromium/policies/managed/` | Three files: `kagi-search.json`, `no-google-telemetry.json`, `password-manager.json`. The repo has a fourth, `development-browser.json` |
| `sysctl user.max_user_namespaces` | `61767`, so Chrome's namespace sandbox can run on Classic without the setuid helper |
| `brew info zenity libsecret` | Both are Homebrew formulae (4.2.2 and 0.21.8.2), a source for `zenity` and `secret-tool` if Dakota lacks them |
| `claude/.claude/tooling/mcp-servers.json` | Playwright runs with `--executable-path /usr/bin/chromium-browser`. No `chrome-devtools` server is in the manifest |
| `workstation-sync` `enable_timers` | Enables every `*.timer` in the `upkeep` and `systemd` packages on each host, so a new timer reaches pavilion on its own |
| `workstation-sync` `apply_stow` | "A plain stow only adds links", so a renamed script leaves a dead link on pavilion |
| `update-widevine` | Downloads `https://dl.google.com/linux/direct/google-chrome-stable_current_x86_64.rpm`, caches its ETag, unpacks with `rpm2cpio \| cpio`. `chrome-update` reuses this |

`grep -rli chromium` in the worktree: 66 files. The ones that change:

| File | Change |
| --- | --- |
| `bin/.local/bin/chromium-launch`, `chromium-shot` | Call `dev-browser` in place of the Chromium binary |
| `bin/.local/bin/cleanroom`, `bin/.local/share/cleanroom/settings.json`, `probe-commands.md` | The script fills `@BROWSER@` in the probe list; the settings also allow Chrome's own path. See "The cleanroom" |
| `claude/.claude/tooling/mcp-servers.json` | Playwright's path becomes `dev-browser` |
| `applications/.../chromium-browser.desktop` | Gains `TryExec`, so it hides where Chromium is absent |
| `upkeep/.../widevine-update.service` | Gains a condition on `/usr/bin/chromium-browser` |
| `claude/.claude/CLAUDE.md`, `docs/bluefin-admin/browsers.md` | Wording |
| `bluefin/bootstrap.sh`, `bin/.local/bin/check-drift` | Per-host policy folder, in task `dakota-bootstrap` |
| `bluefin/README.md`, `SECOND-WORKSTATION.md`, `stow-packages.txt`, `software-tiers.md`, `command-map.md`, `etc-drift.md`, `bluefin-admin.md`, `google-sheets/SKILL.md`, `docs/STATUS.md` | After the move, in task `runbook-rewrite` |

Dismissed: `maintain-projects` (it installs Playwright's own Chromium for repo tests), `sportsyou` (it calls
`chromium-launch`), `update-widevine` (Classic only, kept), `layered-packages.txt` and `gnome-settings.txt`
(Classic or cosmetic, left to pavilion's spec and the log), `settings.json` and the root `README.md` (the
`chromium-shot` name stays), `widevine-update.timer` (its service gets the condition), and 37 records: backlog,
history, plans, research, specs, eval results, fixtures, `.gitignore`, `secrets/registry.md`, and three docs
that mention it in passing. That is 21 files that change, 8 live ones that stay, and 37 records.

### The cleanroom

A room can't run `dev-browser`, so the first draft's "allow and name `dev-browser`" was wrong:

- `bin/.local/bin/cleanroom` `clean_path()` returns the mise Node folder, `/home/linuxbrew/.linuxbrew/bin`,
  `/usr/bin`, and `/bin`. `~/.local/bin` isn't on it.
- `bin/.local/share/cleanroom/settings.json` lists `/var/home/glw907` and `/home/glw907` under the sandbox's
  `denyRead`, so the script's absolute path can't be read from a room either.
- The same file allows `Bash(/usr/bin/chromium-browser *)` and `Bash(chromium-browser *)`, and
  `probe-commands.md` line 62 runs `chromium-browser --headless --no-sandbox --screenshot=...`.
- `fill_probe_list` already swaps `@RUN_DIR@`, `@HOME@`, `@NAME@`, `@USER@`, `@CANARY@`, and `@SECRETS@`.

So `cleanroom` fills one more placeholder, `@BROWSER@`, with `/opt/google/chrome/chrome` where that is
executable and `/usr/bin/chromium-browser` elsewhere, and the settings gain
`Bash(/opt/google/chrome/chrome *)`. `/opt` is outside `denyRead`. Whether the room's sandbox runs Chrome from
there is unproven until a room runs on Dakota.

### Telling Chrome from Chromium

Run here on Chromium 158, headless, against a scratch page and a scratch profile:

| Read | Result |
| --- | --- |
| `chromium-browser --version` | `Chromium 158.0.8127.88 Built from source for Fedora release 45` |
| `navigator.userAgent` | Ends `HeadlessChrome/158.0.0.0 Safari/537.36`: it says Chrome in Chromium |
| `navigator.userAgentData.brands` | `Not.A/Brand` 24 and `Chromium` 158, and nothing else |

The plain user agent can't prove Chrome ran. Gate 4 uses `dev-browser --version` printing `Google Chrome`, and
a brand list that holds a brand besides `Chromium` and the placeholder. Chrome's side of that is its documented
behavior and wasn't run here, since no Chrome is installed.

### `update-widevine`, the pattern `chrome-update` follows

Its ETag file is `${XDG_CACHE_HOME:-$HOME/.cache}/update-widevine/etag`. Line 30 skips the download only when
the ETag matches and the hint file exists, and lines 67 and 68 save the ETag after the work. `chrome-update`
keeps both rules: it skips only when the binary exists, and saves the ETag only after the swap. Its
`CHROME_ETAG_CACHE` override lets a test, and done item 4, stay off the real cache file.

`rpm-ostree` in live files: `check-drift` 2, `claude-tierguard` 8, `bootstrap.sh` 3, `command-map.md` 4,
`software-tiers.md` 2, `update-cadence.md` 2, `tests/test_claude_tierguard.py` 11. Only `check-drift` line 301
runs it on every host, so only that leg gets a guard now.

Other repos under `~/Projects`, without `node_modules`, worktrees, and docs:

| Repo | Hits | Disposition |
| --- | --- | --- |
| ecxc-ski | 2 | `docs/handouts/strength-stations/print.sh:10` runs `chromium-browser --headless`; repoint to `dev-browser` |
| household-it | 1 | `scripts/webmail-check.py:18` sets `CHROMIUM = "/usr/bin/chromium-browser"`; repoint to `dev-browser` |
| approval-queue | 0 live | `page-checks.mjs` reads the `CHROMIUM` variable or Playwright's own browser; no change |
| dubplate | 7, all docs | `web/scripts/rendered/run.ts` uses Playwright's own channel; no change |
| initiatives | 27, all records | No change |

A shim can't cover an absolute path, so both scripts are repointed.

## The key's path, as the code has it

- `ws-pass-key` reads the host's agent token from the keyring (`secret-tool`, service `proton-pass-agent`, host
  from `hostname -s`), fetches the key from vault `Age key`, item `Age key (workstation)`, field `key`, and
  caches it at `/dev/shm/.age-key-$UID` (`CACHE="${CACHE:-/dev/shm/.age-key-$(id -u)}"`), refilling it when
  it is empty. So `shred -u` on that file makes the next read go through Proton. `--store` takes a token in a
  `zenity` dialog. `--status` prints `path=proton|none host=H expires=DATE days=N`.
- `claude-pass` reads Claude's own agent token (service `proton-pass-agent-claude`, same host attribute).
- `secrets/proton-grants.tsv` holds `thinkpad-claude` (editor on five vaults on 2026-12-14 and on nine
  since 2026-12-16, expires 2027-02-02) and `thinkpad-scripts` (viewer on `Age key`).
- `bluefin/bootstrap.sh` `restore_fetch_key` checks `age-keygen -y` on the cached key against `AGE_PUBKEY`,
  which line 613 defines. `age-keygen --help`: `age-keygen -y [-o OUTPUT] [INPUT]` prints an identity file's
  recipient, which is the paper-copy check.
- `scripts/secrets/sync.sh --verify`: "Diff targets vs registry; exits non-zero if mismatch". It checks each
  worker with the token from the local file and never decrypts the store.
- The vault map (`proton-pass` skill, line 20) gives `Private` as "accounts only Geoff signs in to". Geoff
  alone read it until 2026-12-16, when Claude's agents got editor on it. The disk's recovery key goes
  there, and a rule, not the grant, now keeps Claude off that item: the spec's question 3.
- `cryptsetup --help` lists `--test-passphrase` and `open <device>`; `lsblk -o PATH,FSTYPE` marks the
  `crypto_LUKS` device. `bootc status` needs root on Classic ("This command must be executed as the root
  user"), so its digest line wasn't read here.
- pass-cli's agent page (<https://protonpass.github.io/pass-cli/commands/agent/>): `agent renew <NAME>
  --expiration <EXPIRATION>` "Issues a new token for the agent with a new expiration date", and "The old token
  stops working immediately." `agent delete <NAME>` "Permanently deletes an agent." `agent list [--output
  human|json]` lists agents. The page doesn't say whether two agents may share a name, or whether the list
  shows grants. So Geoff lists the agents before he makes one, and an agent already under the new name is
  deleted first. He reads the list himself and gives the session the old names; its output goes to no file and
  no Claude session reads it. The grant map is the record of what the old ones held.
- `SECOND-WORKSTATION.md` Part 1 step 4 is the proven flow on a fresh machine: Geoff signs in to `pass-cli` in a
  throwaway session, makes the tokens, and stores them with `ws-pass-key --store` and `secret-tool store`.
- Proton throttles an agent after about four quick sign-ins: wait 25 minutes, then space calls 150 seconds
  (`proton-pass` skill).
- `claude-block-pass` refuses a bare `pass-cli` in a Claude session. It refused `pass-cli --version` during this
  read, so every `pass-cli` step is Geoff's.
- `bootstrap.sh` `phase_setup` (line 906) runs every step, prints `FAILED: <step>` for each that fails, prints
  the checklist, and exits 1 at the end. It doesn't stop at a failed step. `setup_projects_repos` (line 305)
  runs `gh repo clone glw907/initiatives ... || return 1` when the clone is missing, and `gh` and `pass-cli`
  both come from `bluefin/Brewfile`, so no `gh` login can come before `setup_brew`. On Dakota the step returns 0
  with a note when `gh auth status` fails. Since the rework of 2026-12-15 the session installs `gh` by name
  and Geoff signs in at sitting one, before the restore and the one `setup` run, so the note is a fallback.
- `print_checklist` (line 515) has an "Image:" block with `rpm-ostree status` and `docker --version` lines, and
  names `bootstrap.sh restore` at line 596. The `restore)` case arm is at line 959.

## The keyring

Classic runs `oo7-daemon` 0.7.3. The files are `~/.local/share/keyrings/{login.keyring, login.keyring.migrated,
user.keystore, v1/login.keyring}`. GDM logs in automatically (`AutomaticLoginEnable=True`), and the login
collection reads `Locked: false`. Whether Dakota's keyring opens the same way is gate 3a's line.

Labels and attributes only were read. Drafted disposition, with the keyring not restored:

| Items | Count | After the move |
| --- | --- | --- |
| Flatpak "Application key" entries (Rufin twice, Authenticator, Fastmail, Bazaar, Obsidian, one with no app id) | 7 | Each app makes a new one. Authenticator's key opens the file that holds its codes, so the codes move by its encrypted backup: see "Authenticator" |
| "Chrome Safe Storage Control", "Chromium Safe Storage" (Chromium), "Chromium Safe Storage" (Proton Pass app) | 3 | Dropped with the Chromium profile; Chrome makes its own |
| "obsidian Safe Storage" | 1 | Obsidian makes a new one |
| Hylki mail account. Attributes: `application` (`rust-keyring`), `service` (`co.hyprlab.Hylki`), `target` (`default`), `username` (the mail address). Label: `ADDRESS@co.hyprlab.Hylki:default (keyring v3.6.3)` | 1 | Claude signs in again from Proton Pass at key path step 13, or Geoff at sitting two |
| GNOME Online Accounts WebDAV credential. Attributes: `goa-identity` (`webdav:gen0:account_ID`), `xdg:schema` (`org.gnome.OnlineAccounts`). Label: `GOA webdav credentials for identity account_ID` | 1 | Claude adds the account again at key path step 13, or Geoff at sitting two, as the bootstrap checklist says |
| A cairn test variable | 1 | Dropped |
| `gh:github.com` | 2 | `gh auth login` again |
| "Proton Pass agent token (thinkpad-x1)" and its expiry | 2 | A new agent, `pass-cli agent create thinkpad-x1-scripts`, then `ws-pass-key --store` |
| "Proton Pass claude agent" | 1 | A new agent, `pass-cli agent create thinkpad-x1-claude`, its nine grants (five until 2026-12-16), then `secret-tool store` |

`gh auth status`: signed in as the repo owner, "(keyring)", scopes `gist`, `read:org`, `repo`, `workflow`.

## The home directory, entry by entry

Classes: **restore** (on the restore list), **rebuilt** (the bootstrap, stow, or the app makes it), **drop** (in
the archive for 30 days, not brought back). Sizes are apparent sizes.

### `~`

| Entry | Class | Reason |
| --- | --- | --- |
| `.ssh` | restore | The machine's key and `known_hosts` |
| `.gnupg` | restore | Public ring and trust database |
| `.clasprc.json` | restore | `clasp` sign-in |
| `.bash_history` | restore | Shell history |
| `.contacts`, `.vdirsyncer` | restore | Synced contacts and their sync state |
| `Documents` (1.4G), `Pictures` (714M), `corpus` (905K) | restore | Geoff's files |
| `Projects` (13G) | restore, in part | See "Projects" |
| `.claude`, `.config`, `.local`, `.var` | by part | Tables follow |
| `.dotfiles` | rebuilt | Cloned fresh by the quick card |
| `.bashrc`, `.profile`, `.gitconfig`, `.bash_blog_functions` | rebuilt | Stow links |
| `.bash_logout`, `.bash_profile`, `Public`, `Templates`, `Videos`, `Music` (empty) | rebuilt | The new account's own |
| `.claude.json` | rebuilt | Claude Code writes it at first sign-in, and `claude-tooling-sync apply` adds the servers |
| `.cache` (29G), `.npm` (12G), `go` (1.9G), `.dotnet`, `.java`, `.homebrew` | drop | Caches and tool data |
| `Android` (9.5G), `.android` (2.6G), `.emulator_console_auth_token` | drop | The Android SDK, an emulator image, and its token; reinstalled on demand |
| `Downloads` (6.3G) | drop, and left out of the archive | Thirty downloads, among them the Classic ISO (5.57 GB), a music archive, and game mods. Geoff, 2026-12-15: "You can delete everthing in Download." Nothing is deleted before the wipe; the folder goes with the disk |
| `Desktop` | drop | One Chromium web-app launcher |
| `.mozilla`, `.subversion`, `.vscode`, `.zprofile`, `.zshrc` | drop | Leftovers of tools not in use |

### `~/.claude`

| Entry | Class | Reason |
| --- | --- | --- |
| `projects` (66M), `history.jsonl` | restore | Session history and each project's memory |
| `settings.local.json` | restore | This machine's own settings |
| `agents`, `CLAUDE.md`, `docs`, `gather-dotfiles.sh`, `output-styles`, `rules`, `skills`, `tooling` | rebuilt | Stow links |
| `settings.json` | rebuilt | `claude-tooling-sync apply` |
| `.credentials.json` | rebuilt | The first launch signs in, before the restore runs in that same session |
| `plugins` (88M), `chrome` | rebuilt | `SECOND-WORKSTATION.md` Part 2's plugin step, and `claude --chrome` |
| `backups`, `cache`, `commands` (empty), `critic`, `daemon`, `daemon.log`, `feedback`, `file-history`, `gh-pr-status-cache.json`, `jobs` (42M), `.last-cleanup`, `paste-cache`, `policy-limits` temp file, `session-env`, `sessions`, `shell-snapshots`, `state`, `telemetry`, `workflows` (empty) | drop | Run state of past sessions |

### `~/.config`

| Entry | Class | Reason |
| --- | --- | --- |
| `age` | restore | A club's own age key, apart from the workstation's |
| `gcloud`, `gws`, `google-workspace`, `gh` | restore | Sign-ins and settings; the `gh` token itself is in the keyring |
| `zen` (379M) | restore | The daily browser's profile: extensions, sign-ins, theme |
| `cairn`, `poplar`, `glow`, `jrnl`, `jrnl-md`, `khard`, `git` | restore | Small tool settings |
| `autostart` | restore | `sportsyou.desktop` |
| `monitors.xml`, `mimeapps.list`, `gtk-3.0` | restore | Display layout, default apps, file-manager bookmarks |
| `beets`, `kitty`, `mise`, `systemd`, `vale` | rebuilt | Stow links, timers the bootstrap enables, `vale sync` |
| `dconf`, `glib-2.0`, `gnome-initial-setup-done`, `.gsd-keyboard.settings-ported`, `user-dirs.*` | rebuilt | `bluefin/gnome-settings.txt` through `setup_gnome_settings`, and the new session |
| `org.gnome.Ptyxis` | drop | Dakota has no Ptyxis. Its settings are carried to Ghostty: see "The terminal" |
| `BraveSoftware`, `google-chrome`, `google-chrome-beta`, `google-chrome-unstable`, `google-chrome-for-testing`, `microsoft-edge`, `microsoft-edge-dev`, `opera`, `vivaldi`, `vivaldi-snapshot` | rebuilt | 291-byte native-messaging stubs that `claude --chrome` writes, not browser leftovers |
| `chromium` (663M), `chromium-headless` (218M) | drop | Chrome starts a clean `Default` profile with only the Claude extension |
| `mozilla` (599M) | drop | Firefox, retired 2026-10-18 |
| `1Password`, `op`, `fastmail`, `Code`, `gsconnect` | drop | Retired tools; `gsconnect` pairs a phone Geoff doesn't have |
| `evolution`, `goa-1.0` | drop | Online Accounts is added again, since its credential lived in the keyring |
| `go`, `ibus`, `menus`, `mozc`, `nautilus`, `gtk-4.0`, `procps`, `pulse`, `rclone`, `.wrangler`, `monitors.xml~` | drop | Empty, caches, or defaults |

### `~/.local`

| Entry | Class | Reason |
| --- | --- | --- |
| `bin`: the nine plain files `bluefin/untracked-bin.txt` lists | restore | Hand-installed tools the repo records by name |
| `bin`: links | rebuilt | Stow, `uv`, kitty |
| `kitty.app`, `zen` (416M) | rebuilt | `setup_kitty`, `setup_zen` |
| `secrets` | rebuilt | `scripts/secrets/sync.sh --local`, from the age store |
| `state/syncthing`: `cert.pem`, `key.pem`, `config.xml` | restore | The device identity and folder setup; without them pavilion's pairing breaks |
| `state/syncthing`: `index-v2`, the web certificate, the lock | drop | The index rebuilds from a scan. A restored index could read a missing file as a deletion and send it to pavilion |
| `state/poplar`, `state/approval-queue`, `state/workstation-sync`, `state/monitor-subscribe`, `state/prompt-audit`, `state/repo-organization` | restore | Tool state the tools read back |
| `state/claude-denials.jsonl`, `state/claude-kill.jsonl`, `state/claude-respawn-idle.jsonl` | restore | Logs the process reads for 30 days |
| `state`: `cairn-gate-archive`, `cairn-gate-economy`, `cairn-run-gate`, a household member's calendar backup of 2026-10-24, `browser-mail-retire-2026-10-19`, `trash-2026-08-30` (39M), `workstation-prepurge-2026-08-30.bundle`, `beets-import-2026-09-23.log`, `dnf5.log`, `gh`, `gnome-session@gnome.state`, `lesshst`, `mise`, `pnpm`, `wireplumber` | drop | Old run records and caches |
| `share`: `beets`, `cairn` (89M), `dubplate` (96M), `ecxc-race-data` (19M), `phonebook`, `nautilus`, `icc` | restore | Tool data and a display profile |
| `share/org.gnome.Ptyxis` (palettes) | drop | The one palette in use becomes two Ghostty theme files in the repo: see "The terminal" |
| `share`: `applications` links, `cleanroom`, `icons`, `man`, `systemd`, `vale`, `flatpak`, `kitty`, `mise`, `pnpm`, `uv` | rebuilt | Stow and the bootstrap |
| `share/keyrings` | drop | See "The keyring" and record 0008 |
| `share/sportsyou-chromium` (186M) | drop | A Chromium profile Chrome can't read; sportsyou is signed in once, at key path step 13 or 15 |
| `share/containers` (16G) | drop | Images are pulled again |
| `share`: `applications` own files, `backgrounds`, `desktop-directories`, `evolution`, `gnome-settings-daemon`, `gnome-shell`, `gvfs-metadata`, `ibus-typing-booster`, `mime`, `nautilus-python`, `pki`, `proton-pass-cli`, `recently-used.xbel`, `sounds`, `thunderbird-gnome-theme`, `Trash`, `ublue`, `vitest` | drop | Session state, empties, a retired mail theme, one web-app launcher |

### `~/.var/app`

| Entry | Class | Reason |
| --- | --- | --- |
| `app.rufin.rufin` `data` (2.0G) | restore | The music player's library data |
| `co.hyprlab.Hylki` `config` and `data` | restore | Mail settings; the account signs in again |
| `config` of `md.obsidian.Obsidian`, `org.jeffvli.feishin`, `io.github.janbar.noson`, `com.discordapp.Discord` | restore | App settings |
| `com.valvesoftware.Steam`: `config`, `userdata`, `compatdata` (768M) | restore | Account data and game saves |
| `com.valvesoftware.Steam`: the other 33G | drop | Games reinstall on demand |
| `com.belmoussaoui.Authenticator` | drop | The folder can't come back without the keyring's key. Its entries move by the app's encrypted backup, which sits in `Documents`: see "Authenticator" |
| `com.fastmail.Fastmail` (177M), `io.github.kolunmi.Bazaar`, `io.github.screwys.Rufin`, `com.mattjakeman.ExtensionManager`, `io.missioncenter.MissionCenter`, `it.mijorus.smile`, the GNOME apps | drop | Caches and defaults. Fastmail's folder is left over: the app isn't installed here |

`bluefin/flatpaks.txt` lists apps this laptop doesn't have (Plexamp, Dino, Gajim, Solaar, Protontricks, qobine)
and lacks one it has (Bazaar). The log records which the Dakota session installs. An earlier draft of
this line also named Fastmail and noson; `flatpak list --app` on 2026-12-15 shows neither installed.

### Projects

`~/Projects/workstation` is a link to `~/.dotfiles`. Eleven repos are clean with nothing unpushed. The rest:

| Repo | What only this disk holds |
| --- | --- |
| cairn-cms (9.0G, 7.2G of it agent worktrees) | Three untracked paths; 8 unpushed commits on three branches; 13 branches with no upstream, 11 of them `worktree-agent-*` from 2026-10-12; 19 worktrees, three detached spikes dirty (6, 11, and 10 files); four ignored local paths |
| dubplate | One untracked folder; ignored staging, photo candidates, and captures |
| workstation | 2 unpushed commits on two branches; 6 branches with no upstream; one worktree record for a missing `/tmp` path |
| household-it | A second checkout beside it, in a folder whose name starts `household-it-`, on a branch named for a household member that is gone from `origin`, with 1 dirty file, `docs/systems/workstations.md`. It is 2.3M. Once move step 2's work check places that file, the folder leaves the restore |
| `puppy/notes.md`, `.claude/agent-memory` | Not repos. `notes.md` moves to `~/Documents` at move step 2, and `puppy` (8.4K) leaves the restore |

No `.env` or `.dev.vars` file exists (`find`, one `.env.example`). `node_modules` total 9.0G.

The restore takes `~/Projects` whole, without `node_modules`, `.svelte-kit`, `*/.claude/worktrees`, `puppy`,
and the second `household-it` checkout, so each
main checkout returns with its ignored files, stashes, and local branches. `git worktree prune` then clears the
dead records. The agent worktrees stay in the archive.

## Syncthing

`config.xml` names two folders: `claude-memory` at `~/.claude/projects` and `documents` at `~/Documents`. Both
are on the restore list whole, and pavilion holds the same files. No Syncthing runs during the restore:
Homebrew's isn't started yet, and Dakota's own unit is disabled by preset. The restore brings back the three
identity files, and the last step of `bootstrap.sh setup` starts it (`setup_syncthing` runs
`brew services start syncthing`), so the first scan builds a new index from the restored files.

Syncthing stays stopped on the laptop from `create` to the wipe, so the archive is the laptop's last word on
both folders. Before it starts again, gate 4 compares `find` counts of the two folders with pavilion's. Pavilion
keeps syncing and its own sessions add files in between, so the gate asks that the gap be explained by files
made since `create`, and that pavilion's counts be no lower after the first scan. The manifest's `find` counts
apply the exclude list, which drops `node_modules` and `.svelte-kit` at every depth.

## The two lists, as task `home-archive` writes them

Every path was checked on this laptop: each restore line exists, and none is a link. The restore list measures
8.8 GB.

`bluefin/home-restore-list.txt`:

```text
# Paths under $HOME that home-archive.sh restore brings back. Nothing else returns.
# A line that starts with ! is left out of the restore; in it, * matches within one path part.
.ssh
.gnupg
.clasprc.json
.bash_history
.contacts
.vdirsyncer
Documents
Pictures
corpus
Projects
!Projects/*/.claude/worktrees
!Projects/puppy
!Projects/household-it-*
.claude/projects
.claude/history.jsonl
.claude/settings.local.json
.config/age
.config/gcloud
.config/gws
.config/google-workspace
.config/gh/config.yml
.config/zen
.config/cairn
.config/poplar
.config/glow
.config/jrnl
.config/jrnl-md
.config/khard
.config/git
.config/autostart
.config/monitors.xml
.config/mimeapps.list
.config/gtk-3.0
.local/bin/NumberLink.AppImage
.local/bin/harper-ls
.local/bin/marksman
.local/bin/odin4
.local/bin/perfspike
.local/bin/poplar
.local/bin/samfusdl
.local/bin/sportsyou-notify
.local/bin/tellgrader
.local/state/syncthing/cert.pem
.local/state/syncthing/key.pem
.local/state/syncthing/config.xml
.local/state/poplar
.local/state/approval-queue
.local/state/workstation-sync
.local/state/monitor-subscribe
.local/state/prompt-audit
.local/state/repo-organization
.local/state/claude-denials.jsonl
.local/state/claude-kill.jsonl
.local/state/claude-respawn-idle.jsonl
.local/share/beets
.local/share/cairn
.local/share/dubplate
.local/share/ecxc-race-data
.local/share/phonebook
.local/share/nautilus
.local/share/icc
.var/app/app.rufin.rufin/data
.var/app/co.hyprlab.Hylki/config
.var/app/co.hyprlab.Hylki/data
.var/app/md.obsidian.Obsidian/config
.var/app/org.jeffvli.feishin/config
.var/app/io.github.janbar.noson/config
.var/app/com.discordapp.Discord/config
.var/app/com.valvesoftware.Steam/.local/share/Steam/config
.var/app/com.valvesoftware.Steam/.local/share/Steam/userdata
.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/compatdata
```

`bluefin/home-archive-exclude.txt`:

```text
# Left out of the archive. A line that starts with ./ is a path under $HOME, where * matches
# one path part. Any other line is a name left out at every depth.
./.cache
./.npm
./.local/share/containers
./.local/share/flatpak
./.local/share/mise
./.local/share/pnpm
./.local/share/uv
./.local/share/Trash
./Android
./.android/avd
./go/pkg
./Downloads
./home-archive
./.var/app/*/cache
./.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common
./.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/shadercache
./.var/app/com.valvesoftware.Steam/.local/share/Steam/ubuntu12_32
./.var/app/com.valvesoftware.Steam/.local/share/Steam/ubuntu12_64
node_modules
.svelte-kit
```

## Today's drift lines

`check-drift` prints five `!` lines on thinkpad-x1, all repo state: one clone behind `origin`, cairn-cms with 3
uncommitted paths, dubplate with 1, and household-it and initiatives behind `origin`. It also prints five `x`
lines and exits 1: `grant extra` for `thinkpad-x1-claude` on `ASC`, `Infrastructure`, `Projects`, and
`Test accounts`, and for `thinkpad-x1-scripts` on `Age key`. `check-drift:159` takes the map's rows for
`<host>-claude` and `<host>-scripts`, the host is `thinkpad-x1`, and `secrets/proton-grants.tsv` names the rows
`thinkpad-claude` and `thinkpad-scripts`, so no row matches. Claude's agent here also shows no share on
`Age key`, which the map lists. The new agents are made under the host's name with the map's grants. Task
`runbook-rewrite` renames the rows once the old agents are deleted. The 2026-12-16 section holds that day's
run. Gates 3 and 5 pass when the check prints no `x` line and no `!` line outside repo state.

## Archive size

`du --apparent-size` with the exclude list, read again on 2026-12-15 once `Downloads` joined it: **16.10 GB**,
which is 15.00 GiB. The list of 2026-12-14, which left out only `Downloads/bluefin`, measured 17.19 GB.
Excluded: `.cache`, `.npm`, `.local/share/{containers,flatpak,mise,pnpm,uv,Trash}`, `Android`, `.android/avd`,
`go/pkg`, `Downloads`, every `node_modules` and `.svelte-kit`, Steam's `steamapps/common`, `shadercache`,
`ubuntu12_32`, `ubuntu12_64`, and each Flatpak's `cache`. At 250 MB a chunk that is at most 65 objects before
compression. The laptop has 58 GB free, so the archive is built on it. The drive needs 17 GB free.
Pavilion has a 476.9 GB disk with 259 GB used by the pavilion brief; `ssh pavilion.local` was refused today, so
`verify` reads `df` first.

The proven pattern is the October handoff in `SECOND-WORKSTATION.md`: 250M chunks, `npx -y wrangler r2 object
put` and `get` with `--remote`, bucket `workstation-backup`. That handoff encrypted the tarball once and split
the result ("The tarball is encrypted to the workstation age key", then "split into four chunks in R2"), so
only the first chunk of an archive starts with `age-encryption.org/v1`. The test checks that chunk and the
manifest for the header, and every uploaded file for a marker string the fixture plants.

## Geoff's answers, 2026-12-15

The spec's first draft asked six questions. Geoff answered by number, and added two items the same day.

| Asked | Geoff's words | Where it lands |
| --- | --- | --- |
| 1. After the automatic login, does the laptop ask for the keyring password before Proton Pass or `gh` work? | "yes" | Dakota copies today's arrangement: GDM auto-login on, and a keyring password typed once. Gate 3a's keyring row; task 3 change 8 |
| 2. Where does his Proton second factor live outside both machines? | "It lives in the Gnome Authentictoar." | It lives on this laptop only. Move step 1, gate 2's Authenticator row, key path steps 2 and 7, gate 3a, and "When it goes wrong" |
| 3. Start the keyring fresh? | "Suggestion accepted." | Record 0008, accepted |
| 4. What stays behind? | "You can delete everthing in Download." | `Downloads` is on the exclude list. Nothing is deleted before the wipe. The other drop lines stand |
| 5. Chrome before the wipe? | "I only use Chromium for testing with the claude plugin, and that can easily be re-created with Chrome." | No proof on Classic. Chrome is set up on Dakota only, and gate 4 is its proof |
| 6. Should two sensitive files, named only to Geoff, stay where they are? | "yes." | No step moves or deletes either. The one under `Documents` is restored and keeps syncing. Anything under `Downloads` goes with the disk, by answer 4 |
| Added | "Also, we'll need to make sure any unique terminal settings move to the new Bluefin default." | "The terminal" below; task 3 changes 9 to 11; gate 4's terminal row |
| Added | "I do have an external drive I can plugin for backup purposes if that's helpful." | "The external drive" below; `copy DIR` and `--from DIR` in task 2 |

The session Geoff talks to made one more call: Geoff reads the old agents' names out himself, so the list's
output is saved to no file and read by no Claude session.

## Authenticator

Proton's second factor is a code in GNOME Authenticator on this laptop. Read here, by name only: the Flatpak
`com.belmoussaoui.Authenticator` 4.6.2 from Flathub, which `bluefin/flatpaks.txt` lists, with
`data/keyrings/default.keyring` and `data/authenticator/authenticator.db` in its folder under `~/.var/app`.
Neither file was opened. Tag 4.6.2 (2025-03-25) is the newest. Whether pavilion has the app wasn't read.

The source at that tag, under <https://gitlab.gnome.org/World/Authenticator/-/raw/4.6.2/>:

- `src/models/keyring.rs`: each token is a keyring item, made with `create_item(label, &attributes,
  base64_encoded_token.as_bytes(), true)` under the attributes `application` and `type` = `token`. A sandboxed
  app's items sit in its own keyring file, which opens with the "Application key" the host keyring holds. The
  database holds no tokens. So the folder can't be restored without the host keyring, which record 0008
  leaves behind.
- `src/backup/aegis.rs`: `impl Backupable for Aegis` and `impl Restorable for Aegis` each set `const
  ENCRYPTABLE: bool = true`. The backup is the Aegis format, with scrypt and AES-256-GCM. It is the one export
  the app encrypts; its other formats write the secrets in the clear.
- `data/resources/ui/window.ui` and `backup_dialog.ui`: the main menu's "Backup & Restore" opens a dialog with
  a "Backup" group and a "Restore" group. `preferences.ui` has no backup page.
- `src/widgets/backup/dialog.rs`: each encryptable format's row holds a field titled "Key / Passphrase".
  `backup_into_file` reads it with `T::ENCRYPTABLE.then(|| self.encryption_key(...)).flatten()`, and
  `encryption_key` returns the field's text. An empty field therefore gives an empty password, not none: the
  file is still written, and it opens with no password. Move step 1 says the field must be filled.

The path: Geoff exports on the laptop with a password, the file reaches pavilion by `Documents`, and he
restores it there. Gate 2 passes only when pavilion shows the same number of entries and the same code for
each. On Dakota he restores the same file. Nobody has run the import; move step 1 runs it on pavilion while the
laptop is untouched. The export's password is the one question left for Geoff.

## The GDM drop and the remount mask

`bluefin/etc/gdm/custom.conf` turns auto-login on for `glw907`, and the live `/etc/gdm/custom.conf` matches
it. `check-drift:361` defines `etc_pair`, which prints an `x` line, "differs from staged copy (or is absent)",
for a missing file. Lines 378 to 382 pair `custom.conf.pavilion` on pavilion and `custom.conf` elsewhere, and
line 383 pairs `bluefin/etc/systemd/system/systemd-remount-fs.service`, a link to `/dev/null`, on every host.
No script installs either: `setup_etc_drops` installs the Chromium policies and `51-android.rules`, and
`SECOND-WORKSTATION.md` lines 208 to 226 install the two by hand. On a fresh Dakota both would be absent, and
gate 3 would fail on two `x` lines.

Commit `31875e20` (2026-09-03) says why the mask exists: the unit "fails on every boot because the composefs
overlay root refuses remount options (rhbz#2348934, bootc-dev/bootc#971)". That is a fault of Classic's image.
So task 3 installs the GDM drop on Dakota and pairs the mask only where `rpm-ostree` exists, and gate 3 logs
`systemctl --failed`, which shows whether Dakota has the fault. On Classic today that command lists
`bootloader-update.service`, `rpm-ostree-countme.service`, and `uupd.service`.

## The terminal

Today's Ptyxis settings, from `dconf dump /org/gnome/Ptyxis/`:

```text
[/]
default-columns=uint32 110
window-size=(uint32 110, uint32 24)

[Profiles/2871e8027773ae74d6c87a5f659bbc74]
palette='catppuccin-dynamic'
```

Ptyxis's `use-system-font` is `true`, and `org.gnome.desktop.interface monospace-font-name` is
`'JetBrains Mono 11'`. Neither is in `bluefin/gnome-settings.txt`, which names Ptyxis twice: first in
`favorite-apps`, and in keybinding 7's command, `ptyxis --new-window -- bash -lc "phone-check --pause"`.

Dakota's default terminal is Ghostty, and Ptyxis isn't on the image. From `projectbluefin/dakota`, branch
`testing`:

- `files/dconf/06-dakota-keybindings`: "bluefin-common's 02-bluefin-keybindings sets custom0/custom1 to
  /usr/bin/ptyxis which is not installed in dakota. Override to use xdg-terminal-exec (Ghostty)." Both
  bindings, Ctrl+Alt+T and Ctrl+Alt+Return, run `/usr/bin/xdg-terminal-exec`.
- `patches/common/0002-ghostty-dual-theme.patch`: "Dakota uses Ghostty as its primary terminal emulator".
- `elements/bluefin/ghostty.bst` builds Ghostty 1.4.0, and `elements/bluefin/xdg-terminal-exec.bst` v0.14.4.

From `projectbluefin/common` at `0b0653b1942d`: `gnome-xdg-terminals.list` holds
`com.mitchellh.ghostty.desktop`, and `system_files/shared/etc/skel/.config/ghostty/config.ghostty` is the
default a new account gets. Classic has no such file.

The file task 3 stows as `ghostty/.config/ghostty/config.ghostty`. Its setting lines are Bluefin's default in
Bluefin's order, with four changed and one added; the task writes its own comments:

```text
theme = light:catppuccin-dynamic-light,dark:catppuccin-dynamic-dark
gtk-single-instance = true
window-theme = ghostty
window-subtitle = working-directory
window-padding-color = extend
window-padding-balance = true
resize-overlay = never
keybind = f11=toggle_fullscreen
mouse-hide-while-typing = true
shell-integration-features = ssh-env,ssh-terminfo
notify-on-command-finish = never
notify-on-command-finish-action = no-bell,notify
window-padding-x = 8
window-padding-y = 4
window-width = 110
window-height = 24
font-size = 11
```

| Line | Bluefin's default | Here | Why |
| --- | --- | --- | --- |
| `theme` | `light:Catppuccin Latte,dark:Catppuccin Mocha` | the two theme files below | Today's palette isn't the stock one |
| `window-width` | `132` | `110` | Today's `default-columns` |
| `window-height` | `36` | `24` | Today's `window-size` |
| `notify-on-command-finish` | `unfocused` | `never` | `calm-desktop.md`: "A new app gets its own interruptions turned off at install" |
| `font-size` | absent, so 12 | `11` | Today's system monospace size |

Ghostty 1.4.0's source, under <https://raw.githubusercontent.com/ghostty-org/ghostty/v1.4.0/>:

- `src/config/Config.zig`: `window-width` and `window-height` count grid cells, and the comment warns that the
  GTK window can come out inexact. `theme = light:X,dark:Y` follows the desktop's light and dark setting. A
  theme named without a path is looked up in `$XDG_CONFIG_HOME/ghostty/themes` first. `font-size` defaults
  to 12 on Linux, `notify-on-command-finish` to `never`, and `term` to `xterm-ghostty`.
- `src/font/embedded.zig` embeds JetBrains Mono, so the built-in font is today's font.
- `src/cli/show_config.zig`: `ghostty +show-config` prints the settings that differ from the defaults, which
  is what gate 4 reads.

Catppuccin is on Dakota, as Ghostty's stock "Catppuccin Latte" and "Catppuccin Mocha". They aren't today's
colours: the stock Latte differs at palette 0, 7, 8, and 15, and both stock themes differ in palette 9 to 14
and in the cursor. Today's palette is `~/.local/share/org.gnome.Ptyxis/palettes/catppuccin-dynamic.palette`,
named "Catppuccin Dynamic". Task 3 writes it as `themes/catppuccin-dynamic-light` and
`themes/catppuccin-dynamic-dark`, each with `background`, `foreground`, `cursor-color`, then `palette = 0=`
to `palette = 15=`, in that order:

| Key | Light | Dark |
| --- | --- | --- |
| `background` | `#EFF1F5` | `#1E1E2E` |
| `foreground` | `#4C4F69` | `#CDD6F4` |
| `cursor-color` | `#4C4F69` | `#CDD6F4` |
| `palette` 0 | `#5C5F77` | `#45475A` |
| 1 | `#D20F39` | `#F38BA8` |
| 2 | `#40A02B` | `#A6E3A1` |
| 3 | `#DF8E1D` | `#F9E2AF` |
| 4 | `#1E66F5` | `#89B4FA` |
| 5 | `#EA76CB` | `#F5C2E7` |
| 6 | `#179299` | `#94E2D5` |
| 7 | `#ACB0BE` | `#BAC2DE` |
| 8 | `#6C6F85` | `#585B70` |
| 9 | `#D20F39` | `#F38BA8` |
| 10 | `#40A02B` | `#A6E3A1` |
| 11 | `#DF8E1D` | `#F9E2AF` |
| 12 | `#1E66F5` | `#89B4FA` |
| 13 | `#EA76CB` | `#F5C2E7` |
| 14 | `#179299` | `#94E2D5` |
| 15 | `#BCC0CC` | `#A6ADC8` |

A Ptyxis profile's key is a UUID path. Had Dakota kept Ptyxis, a new profile's palette would be set by reading
`org.gnome.Ptyxis default-profile-uuid` and writing `palette` at
`org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/<uuid>/`. With Ghostty there is no profile to find.

`bluefin/gnome-settings-dakota.txt` holds two lines. The first is the shared `favorite-apps` line with
`'com.mitchellh.ghostty.desktop'` where `'org.gnome.Ptyxis.desktop'` stands. The second is keybinding 7's
`command`, as `'xdg-terminal-exec bash -lc "phone-check --pause"'`. The shared file doesn't change, since
pavilion keeps Ptyxis. Whether `xdg-terminal-exec` opens a new window while Ghostty runs as a single instance
is for gate 4.

What depends on the terminal in the `bash` stow package: `bash/.bashrc:39` sets `color_prompt` for
`xterm-color|*-256color`, which `xterm-ghostty` doesn't match, so the coloured prompt would be lost; task 3
adds it. Line 69 sets the tab title for `xterm*|rxvt*`, which does match. Nothing else in the package reads
`TERM`, and it holds no `VTE` hook. One comment names Ptyxis: at line 166 the `claude` wrapper titles the tab
with the project's name by an OSC 0 escape, and notes that "Ptyxis appends the command line itself". Ghostty
shows the title as sent, and its shell integration can set titles too, so gate 4 checks that a title holds.

Three pieces outside `bash` key on Ptyxis and aren't ported here: `claude-as chain --tab` runs `ptyxis --tab`
and exits 1 without it; `claude-kill` rule 5 matches `ptyxis-spawn-*.scope`; and
`systemd/.config/systemd/user/ptyxis-spawn-.scope.d/10-memory-cap.conf` caps a tab at 18 GB. Ghostty's scope
is `app-ghostty-surface-transient-*.scope` (`src/apprt/gtk/cgroup.zig:20`). Gate 4 logs what each does.

## The external drive

The drive holds a second copy of what R2 holds: the encrypted chunks and the encrypted manifest, never the
plain manifest. It needs 17 GB free and a filesystem both systems mount with no added package.

| Filesystem | Classic | Dakota | Fit |
| --- | --- | --- | --- |
| exFAT | `exfat` module present | `EXFAT` in the kernel config, and `fs/exfat` in the initramfs module list | Yes. No ownership to carry, so either user reads it |
| FAT32 | `vfat` module present | `VFAT` | Yes. A 250 MB chunk is far under its 4 GB file limit |
| ext4, btrfs, XFS | built in or present | `BTRFS` and `XFS` in the same list, `EXT4` options at lines 203 and 204 | They mount, but files carry the old user's ownership |
| NTFS | `ntfs3` module present | `NTFS3` | Mounts on both |

Dakota's side is `files/linux/fdsdk-config.sh` lines 1638 to 1640 on branch `testing`, which build `XFS BTRFS
EXFAT VFAT F2FS ISO9660 UDF NTFS3`. Mounting needs the kernel module only; `exfatprogs`, which Classic has, is
for making and checking the filesystem. So exFAT qualifies on Dakota by its source. The stick is
`stable-20261210`, so gate 1 proves it by mounting the drive in the live session, and a miss makes R2 the
restore's source. The drive's present filesystem wasn't read, and no step formats it.

## Process reads

| Read | Result |
| --- | --- |
| `task-report --repo workstation --since 2026-10-15` | Actual median 21 minutes, p90 105; planned median 65; fix rounds median 1; local gates median 8.5 |
| `check-backlog --due` | Printed nothing |
| `claude-show-merge --ask-only glw907/workstation` | `settings.json`, `CLAUDE.md`, `rules/**`, `tooling/**`, three skills, `dotfiles-pass/**`, `.github/**`, `scripts/**`. Each task touches one, so each is Ask |
| `claude-sessions` | One live session, the interactive one in `~/.dotfiles` that dispatched this spec |
| `claude -p "/usage"` | 22 percent of the week for all models on day 3 of 7; Fable 5 |
| Denials log, last 30 days | 8 rows. Classes a task could meet: running a downloaded binary in a container (2026-11-20), reading Zen's profile storage (2026-11-26), an edit to the live `~/.claude/settings.json` (2026-11-24), `git add` with `git commit` of `CLAUDE.md` on `main` (2026-12-11) |
| `.claude/skills/dotfiles-pass/SKILL.md` | `check-drift` and `secrets/**` are secrets paths: a second reviewer reads the change |

## Backlog sweep, scoped

| Item | Verdict |
| --- | --- |
| #20 Retire `bootstrap.sh restore` | Fold into `home-archive`: the phase is deleted and `home-archive.sh restore` takes its place |
| #70 Nested quotes at `check-drift:196` | Fold into `dakota-bootstrap`, which touches the file |
| #109 Trim thinkpad-x1's Chromium | Done by the move: Chrome's fresh `Default` profile carries only the Claude extension. Close at gate 4 |
| #18 Remove the host kitty install | Keep. `setup_kitty` still runs on both hosts, and gate 4 checks kitty |
| #48 The thinkpad Do Not Disturb drift | Keep. Its trigger is a session on thinkpad-x1; gate 3's `check-drift` run on Dakota is that session's evidence |
| #126 Proton Pass tokens | Keep. The key path makes new agents and renews none |
| #146 Secrets scripts' checks | Keep. No task touches `scripts/secrets/` |
| #8 Pull request CI | Keep. No task touches `dotfiles-pass` |

## Choices screened

Zimmermann's seven tests, by `planning-a-system.md`. Four pass. Screened out, one line each: the helper names
stay (no test; undone by a rename); 250 MB chunks and R2 (the existing pattern); new agents, with none renewed
(the runbook's own flow); `~/Projects` restored whole (undone by a clone); the Classic ISO held on
pavilion (a download); weekly timer (a number).

The task writes records 0005 to 0008 with the status line `Accepted`. Geoff accepted record 0008 on 2026-12-15.

### Proposed record 0005

```markdown
# thinkpad-x1 runs Bluefin Dakota, and pavilion follows from its log

## Status

Proposed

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
```

### Proposed record 0006

```markdown
# The test browser is the one dev-browser runs: Chrome from Google's RPM where it is set up

## Status

Proposed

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
```

### Proposed record 0007

```markdown
# A machine move archives the whole home and restores from a named list

## Status

Proposed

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
```

### Proposed record 0008

```markdown
# A reinstall doesn't restore the keyring

## Status

Proposed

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
```

## Where the brief and the machine differ

- `claude/.claude/mcp-servers.json` doesn't exist; the file is `claude/.claude/tooling/mcp-servers.json`.
- dubplate's `run.ts` needs no change. The live hits are `print.sh` and `webmail-check.py`.
- The repo has four Chromium policy files; three are installed here.
- `~/.config/rclone` is empty, so it holds no credential.
- The browser folders in `~/.config` are Claude Code's native-messaging stubs, not browser leftovers.
- `Current week (Fable)` read 5 percent, not 3.
- The manifest holds no `chrome-devtools` server; gate 4 checks Playwright and claude-in-chrome.
- Decisions 7 and 13 can't both hold: see record 0008, which Geoff accepted on 2026-12-15.
- The grant map names the laptop's agents `thinkpad-claude` and `thinkpad-scripts`. `check-drift` builds
  `thinkpad-x1-claude` and `thinkpad-x1-scripts` from the host, so it exits 1 here today.
- `claude-pass --status` prints no expiry, so the new agent's date reaches the map through the move log.
- A room can't run `dev-browser`: see "The cleanroom".
- `gh` isn't known to be on Dakota's image; here it comes from the Brewfile.

## The done items' values today

Each command a done item names ran on 2026-12-14 in this worktree. The spec's Today cells hold the results: `37`
and `5` for the two `restore` searches, `3` and `3` for the helpers, `0` for each cleanroom, wording, condition,
and host search, `6` for the grant map's old names (`10` since 2026-12-16), `2` for `SC2140`, nothing for the
`--plan` searches, and `13` for the key-path count run against the spec itself, which the rework of
2026-12-15 made `15`. Decision record 0004 holds one line that reads `Accepted`, the form done item 8 counts.
In the reworded items a search
for two words uses `grep -e A -e B`, because `\|` inside a table cell reads as the table's own bar once
rendered.

Task 3's four new items ran on 2026-12-15: `0` for `xterm-ghostty` in `bash/.bashrc`; `No such file or
directory` for the searches of `bluefin/gnome-settings-dakota.txt`, `config.ghostty`, and the two theme files;
nothing from `git diff --stat origin/main -- bluefin/gnome-settings.txt`; and nothing, with exit 1, from
`grep -x ghostty bluefin/stow-packages.txt`.

## Brainstorm decisions, 2026-12-15 (spec paused until the brainstorm ends)

Geoff's words, in order:

- "My general goal would be to install claude code on the new machine and have it drive the rebuild."
- "My goal is also to get authentication for everthing out of the way cleanly and quickly so claude can handle the rest of the install with minimal input." Two sittings: one at the start, one at the end.
- "My goal is to use this laptop to test the process, and then get the some done on pavillion, with the same 'idiomatic dakota' setup."
- "I'll want the same roster of flatpack app, probably most of the brew installs, and the same quiet desktop."
- "When I'm done, it should feel like the same workstation, or at least something very close to it." Rule drawn from it: an idiomatic change goes in only where daily use wouldn't notice it.
- "We can remove unused or unnessary brew installs." and "The new setup gives us an opporunity for a bit of gentle housecleaning." Claude proposes, Geoff strikes; nothing is deleted from the laptop before the backup.
- Asked whether to drop eight Brewfile entries, Geoff said "yes": `socat`, `ttyd`, `chafa`, `pandoc`, `git-filter-repo`, `gofumpt`, `hugo`, `bats-core`. Evidence: no Bash run in either host's transcripts (laptop from 2026-11-16, pavilion from 2026-11-10) and no script caller in `~/.dotfiles` or `~/Projects` on either host. Kept on evidence: `ffmpeg`, `magick`, `wireshark` (tshark), `openjdk@17`, `libarchive` (bsdtar) by pavilion's runs; `imapsync`, `yamllint`, `baresip`, `zbar`, `xdotool` by script callers.

Method findings from the paused writer (2026-12-15), for the rework: Dakota's `$HOME` is `/home/glw907` (bind mount plus passwd rewrite, dakota PR 1117), so Claude's project folders are renamed on restore and bootstrap reads `$HOME`; `stow`, `gh`, and `proton-pass-cli` are installed by name before sitting one; zenity on Dakota is unconfirmed, with `brew install zenity libsecret` as the fallback; restarts resume the session by name; a restored `.config/gh` must not overwrite sitting one's sign-in.
- Sync until pavilion moves. Geoff: "They can stay in sync. I was mostly used worried about settings friction between the two different versions of bluefin." Syncthing, `workstation-sync`, and the secrets store keep running. Every Dakota change is gated on the OS, never the host name, and pavilion's `check-drift` must stay clean after each merge. Claude's memory folders keep their `-var-home-glw907-*` names in Syncthing; the laptop reaches them through local `-home-glw907-*` links that Syncthing ignores, until pavilion moves.
- Research verdicts folded in by Claude (invisible in daily use): `$HOME` spelling; `term-headless` rebuilt on `registry.fedoraproject.org/fedora-toolbox:45` with an end-of-life warning in `kitty-headless-shot`; zram drop, SELinux module, and restorecon legs skipped on Dakota. Kept the same: Flatseal, Warehouse, Impression, Smile, Simple Scan, and Refine join `flatpaks.txt`; Brewfile entries Dakota ships stay until pavilion moves; one Syncthing unit; any uupd or Bazaar notice silenced at gate 4. Pavilion's spec decides the gaming image. Repos: `household-it`'s stale second checkout stays behind after the work check; `puppy/notes.md` moves to `~/Documents`.

## The rework, 2026-12-15: Claude Code first

The spec was reworked on 2026-12-15 from the decisions above. This section holds what the rework rests on.

### Dakota's source, read again

Read with `gh api` from `projectbluefin/dakota`, branch `testing`, and `projectbluefin/common`, branch `main`.
Lines marked "report" come from the research report the dispatching session ran, which read the same two
repos, and weren't read again here.

| Fact | Source |
| --- | --- |
| The home is `/home/<user>`: a bind mount of `/var/home` at `/home`, and a rewrite of the account's home | `files/bindmounts/home.mount` (`What=/var/home`, `Where=/home`), `elements/bluefin/migrate-var-home-passwd.bst`. The report names PR 1117; `gh api` shows that number under another title, so the two files are the source |
| Homebrew ships packed, and a unit unpacks it at first boot | `elements/bluefin/brew.bst` takes `ublue-os/brew`, which holds `/usr/share/homebrew.tar.zst`, `brew-setup.service`, and `/etc/profile.d/brew.sh` |
| `sudo` is sudo-rs, pinned at v0.2.16 | `elements/bluefin/sudo-rs.bst`, ref `v0.2.16-0-g2213dbc`. sudo-rs's `CHANGELOG.md` lists `-A / --askpass`, "under control of the `SUDO_ASKPASS` environment variable", under 0.2.11 (2025-12-16). Classic has sudo 1.9.17p2 |
| Dakota builds its own Syncthing, v2.2.0, with a user unit that a preset disables, and a shell extension that starts it on demand | `elements/bluefin/syncthing.bst`, its `80-syncthing.preset` (`disable syncthing.service`), `elements/bluefin/shell-extensions/syncthing-toggle.bst`. The laptop's Homebrew Syncthing is also v2.2.0 |
| The stock Flatpak list sits where `check-drift` reads it | `elements/bluefin/common.bst` copies common's `system_files/bluefin/usr/` into the image. Common's `usr/share/ublue-os/homebrew/system-flatpaks.Brewfile` holds 31 apps, the same 31 its `usr/share/flatpak/preinstall.d/*.preinstall` files install. Firefox is among them and Thunderbird isn't |
| Swap is zswap plus a swap file, with no zram | `elements/bluefin/zswap-config.bst`, `elements/bluefin/swapfile.bst`, `files/swapfile/`, `elements/oci/layers/bluefin-stack.bst` |
| AppArmor is the active security module | `elements/bluefin/virtualization.bst` |
| The `devmode`, `dx-group`, and `install-dev` recipes are gone | PR 2139, "chore(ujust): remove vestigial devmode, IDE, and flutter recipes", merged 2026-12-16T03:21:02Z. The stick is older, so nothing here depends on their absence |
| No DX variant; `podman`, `distrobox` 2, `skopeo`, `incus`, `libvirt`, `git`, and `just` ship in every image, and Docker in none | report |
| `tmux` comes from common's Homebrew preinstall; the `dakota-nvidia-gaming` image ships Steam and protontricks natively | report |
| Dash-to-dock ships, so the three `dash-to-dock` lines of `bluefin/gnome-settings.txt` have a schema to set | `elements/bluefin/shell-extensions/dash-to-dock.bst`, in a folder of sixteen extensions. `setup_gnome_settings` returns 1 on the first key that fails, and gate 3 would show it |
| Whether the image has `zenity` and `secret-tool` | Unread. Dakota's source maps zenity to an element outside the image's own stacks. Gate 1's probe records both, and key path step 6 installs a missing one from Homebrew |

### Claude Code

- `claude --help`, version on this laptop: `-n, --name <name>`; `-r, --resume [value]`, "Resume a conversation
  by session ID or name"; `-c, --continue`; `--permission-mode <mode>` with choices `acceptEdits`, `auto`,
  `bypassPermissions`, `manual`, `dontAsk`, and `plan`. Whether a fresh sign-in on a new machine offers `auto`
  wasn't tested, which is the spec's open question.
- The stock session on Dakota starts in `/home/glw907`, so its transcript goes to
  `~/.claude/projects/-home-glw907/`. Classic's home session used `-var-home-glw907`, which holds one
  transcript and a `memory` folder. Transcripts are named by UUID. So the restore writes nothing into the
  running session's folder, and the link step skips the name `-home-glw907` because a real folder holds it.
  The restore does replace `~/.claude/history.jsonl`, the prompt history, under the session.
- `ls ~/.claude/projects | grep -c '^-var-home-glw907'` prints `343` here.
- `bash/.bashrc:138-141` runs `cd -P .` in the `claude` wrapper, to turn `/home/...` into `/var/home/...` on
  Classic, where `/home` is a link. On Dakota `/home` is a mount, so the command changes nothing, every
  session's folder is named `-home-glw907-*`, and the comment is corrected in task 3.
- Nobody has run Claude Code against a linked project folder, or a stock session through a restore and a setup.
  Both are in the spec's Assumptions table with the check that settles each.

### The memory folder and its ignore file

`bin/.local/bin/workstation-syncthing` writes `.stignore` in `~/.claude/projects` as three lines: `!/*/memory`,
`!/*/memory/**`, and `*`. Its `write_ignore` rewrites the file whenever the content differs. A link at the top
level matches neither `!` line, and `*` already ignores it. The spec therefore adds no line for the links, and
the decisions' "links that Syncthing ignores" holds as the file stands. Syncthing never follows a link. The
linked folders' memory syncs once, under the `-var-home-glw907-*` names.

A project first opened on pavilion after the move has no link on the laptop until `setup` runs again. A laptop
session there would make a real `-home-glw907-*` folder, and its memory would reach pavilion under that name.
Task 6 records this for pavilion's spec.

### The sudo helpers

`claude-askpass` prints `/dev/shm/claude-sudo-$(id -u)`. `claude-sudo-setup` fills that file from a `zenity`
dialog, and a restart empties it. `bash/.bashrc:130` exports `SUDO_ASKPASS`, which a stock session lacks until
`bash` is stowed and a new shell starts, so the session names the variable on each command. `bootstrap.sh`
calls plain `sudo` at lines 114, 167, and 182 to 195, and `sudo -A` at 343. The restore's saved-networks step
and `chrome-setup.sh` also call `sudo`, so all three scripts follow the one rule in the spec's start
conditions.

### The home path in the repo

`git grep -l /var/home/glw907` finds 448 files. Outside `docs/`, eval results, and fixtures there are 25. Eight
change the path's spelling: the two settings files, the four desktop files, `kitty.conf`, and `bootstrap.sh`.
`tests/test_cleanroom.py` gains assertions, and task 6 rewrites the docs it lists.

| Files | Disposition |
| --- | --- |
| `claude/.claude/settings.json` (lines 36, 37, 80, 380, 395, 396) | Task 4: twins. Three allow rules and three classifier lines |
| `bin/.local/share/cleanroom/settings.json` (lines 109, 125, 133 have one spelling; 87 and 118 already have twins at 88 and 119) | Task 4: twins. The home is denied whole in both spellings, so the state folder's two lines are belt and braces; the mise path under `allowRead` is the one a room on Dakota needs |
| The four desktop files under `applications/`, and `kitty/.config/kitty/kitty.conf:43` | Task 4: `/home/glw907`, which Classic resolves through its link |
| `bluefin/bootstrap.sh` (lines 527 and 855) | Task 3 for 527; task 2 deletes 855 with the restore phase |
| `bluefin/etc/systemd/system/{maintain-projects,phonebook-gate,phonebook-nightly}.service`, `bluefin/etc/sudoers.d/cleanroom`, `bluefin/etc/samba/smb.conf.pavilion` | Stay. Installed under `/etc` on pavilion alone; a change shows as drift there until a `sudo` reinstall, and `tests/phonebook-units.test.sh:48` asserts the line. Pavilion's spec |
| `bin/.local/bin/cairn-docs-cycle` (prompt text, line 45), two `survey` skill files, `BACKLOG-ARCHIVE.md`, `bluefin/SECOND-WORKSTATION.md`, `etc-drift.md`, `selinux.md` | Stay. Prose or records; task 6 rewrites the docs it lists |
| Five tests | `claude-memory-write-check.test.sh` already covers both spellings; `test_cleanroom.py` gains the twins' assertions in task 4; the rest stay |

### Lists

- The six Flatpak IDs, from `flatpak list --app` here: `com.github.tchx84.Flatseal`,
  `io.github.flattool.Warehouse`, `io.gitlab.adhami3310.Impression`, `it.mijorus.smile`, `org.gnome.SimpleScan`,
  `page.tesk.Refine`. Classic's stock list on this laptop holds 43 apps, these six among them, and common's
  holds none of the six. `check-drift`'s Flatpak leg unions the stock list with `bluefin/flatpaks.txt`, so a
  listed app that is also stock is no drift on Classic.
- `bluefin/Brewfile` lines 38 and 41 end in ``if `hostname`.strip == "pavilion"``. `brew bundle check` honors
  the condition, and `check-drift`'s leaves leg reads only the name, by `grep -oP '^brew "\K[^"]+'`. The two
  new lines use `unless File.executable?(...)`, which tests the image, not the host. `/usr/bin/zenity` and
  `/usr/bin/secret-tool` both exist on Classic.
- `check-drift` flags "installed leaves not in the Brewfile", so the eight dropped formulas show on pavilion
  until move step 4 uninstalls them. `bats-core`'s Brewfile comment names musicbox's suites;
  `find ~/Projects ~/.dotfiles -name '*.bats'` finds none here.
- `check-drift` has no zram, `semodule`, or oomd leg. `grep -c -i -e zram -e semodule -e selinux -e oomd`
  prints `1`, a comment about Samba's label. `bootstrap.sh` installs neither, so no code changes for them.
- `distrobox list`: `term-headless`, exited, image `registry.fedoraproject.org/fedora:41`.
  `kitty-headless-shot` line 101 creates it from `fedora:41`. Fedora's `/etc/os-release` carries
  `SUPPORT_END=YYYY-MM-DD`, which the new warning reads from inside the box.
- `~/.config/gh` holds `config.yml` and `hosts.yml`. `config.yml` carries one alias and no token; `hosts.yml`
  wasn't read. `gh auth status` reports the token in the keyring. The restore list takes `config.yml` alone.
- `scripts/secrets/sync.sh --local` decrypts with `age` and the key `ws-pass-key` caches, and calls no `npx`.
  `/usr/bin/zstd` exists on Classic. So the restore from a folder needs `tar`, `zstd`, `age`, and the stowed
  `bin` package, and runs before `setup`.

### The new done items' values

Run on 2026-12-15 in this worktree, on Classic. `0` for `sudo -A true` and for `bind mount`; `2` for
`/var/home/glw907` in `bluefin/bootstrap.sh`; `0` and `2` for the `[^r]/home/glw907` searches of the two
settings files, and `6` and `5` for `/var/home/glw907` in them; five files from `git grep -l` over
`applications` and `kitty`; `8` and `0` for the two Brewfile searches; `0` for the Flatpak IDs; `0` and `0`
for `fedora-toolbox:45`, and `0` for `SUPPORT_END`; `0` for the two new step names and for
`BOOTSTRAP_HOLD_SYNCTHING`; nothing, with exit 1, for `dakota-idiom` in `check.sh --plan`; and `No such file
or directory` for `tests/dakota-idiom.test.sh` and `bluefin/DAKOTA-MOVE.md`. The key-path count on the spec
is now `15`.

### What the fresh reader of 2026-12-15 found

A reader with no context checked the reworked spec against the repo. These facts settled its findings.

- The repo's scripts fetch each R2 object by name, with `npx -y wrangler r2 object get --remote`
  (`bluefin/bootstrap.sh:680`, `SECOND-WORKSTATION.md:246`), and list nothing. Whether `wrangler` can list a
  bucket wasn't read. So that pavilion finds the laptop's dated folder by a fetch alone, `upload` writes the
  date to `<host>/latest`, and `verify` and `restore` take `--host`.
- `bluefin/SECOND-WORKSTATION.md:155-159` warns that a first launch of Claude Code makes a real
  `~/.claude/skills`, "which stops stow linking the repo's skills as one directory". `stow_clear_conflicts`
  (`bootstrap.sh:60`) parks regular files only. On this laptop six folders of `~/.claude` are links into the
  repo: `agents`, `docs`, `output-styles`, `rules`, `skills`, and `tooling`. Key path step 13 moves a real one
  aside before `setup`.
- A Claude Bash call inherits the environment the session started with. `bootstrap.sh:593` says the same of
  the shell that ran `setup`: "mise/npx are not on its PATH". `~/.config/mise/config.toml` sets `node = "lts"`
  globally, so `mise exec --` gives a command `npx`, and `mise` itself comes from Homebrew, which is on `PATH`
  from first boot. Dakota's default `PATH` wasn't read, so the session names `$HOME/.local/bin` itself.
- Syncthing carries `~/Documents` whole and, of `~/.claude/projects`, only the `memory` folders, so the counts
  Geoff reads out on pavilion are of those. The laptop is frozen at `create`, so a whole restore holds at
  least pavilion's total less the files pavilion gained since, and at most the total.
- `kitty.conf:43` strips the home with `.replace('/var/home/glw907', '~')`. Two calls,
  `.replace('/var/home/', '/home/').replace('/home/glw907', '~')`, shorten both spellings.
- `scripts/check.sh:93-105` excludes `check-drift` from SC2140 alone, for one nested-quote finding.
- `Brewfile:42-46` asks for `brew pin proton-pass-cli`. `claude-pass` passes `item list`, which prints titles.
- Backlog item #165 is placed "on touch" at `claude/.claude/docs/bluefin-admin/secrets.md`.
- Unread: whether pavilion has the six Flatpaks installed. They are in Classic's stock list on this laptop.

### What the second fresh reader of 2026-12-15 found

A second reader with no context read the reworked spec. These facts settled its thirteen findings.

- `bin/.local/bin/ws-pass-key:82-88` makes one folder per run with `mktemp -d`, exports it as
  `PROTON_PASS_SESSION_DIR`, and on exit runs `pass-cli logout` and removes the folder. Its header says "No
  standing session is left behind." `claude-pass`, `pass-count`, `pass-sitting`, and `secret-receive` export
  the same variable. A bare `pass-cli login` in a plain shell keeps its session in the default folder, so
  each window Claude opens for Geoff sets the variable to a fresh folder under `/dev/shm`, and Geoff's
  `pass-cli logout` is the window's last command.
- Whether a second `ghostty -e` hands its command to a Ghostty that is already running wasn't read. The
  `env` form names the three variables in the command itself, so it holds either way, and the window's first
  command prints the session folder's path for Geoff to read back.
- `ws-pass-key --status` "fetches nothing" by its own usage text, and `claude-pass --status` reads the keyring
  the same way, so neither shows that a pasted token signs in. A key fetch and one vault listing do.
  Both helpers then run before `setup` for the first time. They call `secret-tool`, `zenity` (for
  `--store`), `age`, `date`, `mktemp`, and `pass-cli`, read `XDG_RUNTIME_DIR`, and call neither `jq` nor
  `python3`, so key path step 6's formulas cover them. `--store` starts no Proton session of its own.
- On this laptop `~/.config/autostart` is a real folder that holds a link, `sportsyou.desktop`, into the
  repo's `applications` package, and the restore list holds `.config/autostart`. On a home with no such
  folder, stow links the folder whole, and a restore after that would write through the link into the repo.
  `setup_projects_repos` (`bluefin/bootstrap.sh:305`, on the step list at line 920) clones repos under
  `~/Projects`, where the restore lands. So the restore comes before `setup` on every branch.
- `mise` is a Homebrew formula (`bluefin/Brewfile:67`). `node = "lts"` sits in the stowed
  `~/.config/mise/config.toml`, which a bare home lacks, so the R2 branch names the tool:
  `mise exec node@lts --`. Nobody ran that on a home with no config.
- `bluefin/SECOND-WORKSTATION.md:376-378`: "A Claude session started without `--chrome` doesn't write it, and
  neither does `/chrome` inside a session that started before setup." `claude --help` lists `--chrome`, "Turn
  on Claude in Chrome". Line 489 of the same file: `claude --bg` refuses to launch in an untrusted folder, and
  the fix is to run `claude` once in each repo and accept the prompt. `.claude.json` is rebuilt (the table
  above), and a project's entry there is keyed by a path that changes on Dakota anyway.
- The laptop's `.ssh` is on the restore list, so a fresh Dakota holds no key that pavilion accepts.
  `SECOND-WORKSTATION.md:90-94` records the October handoff's temporary SSH opening: the sending laptop
  started `sshd`, pavilion pulled, and the laptop stopped `sshd`. Dakota's source tree (`gh api` listing of
  branch `testing`) holds one file with `ssh` in its path, an agent override for `gvfs`, so whether the image
  ships `sshd`, and with password sign-in on, wasn't read. Pavilion's one Samba share
  (`bluefin/etc/samba/smb.conf.pavilion`) is the music inbox, which `fresh-tracks` imports from when it
  changes, so it carries no archive.
- `flatpak list --app` on this laptop, 2026-12-15: of Hylki, Fastmail, Bazaar, and noson it shows
  `co.hyprlab.Hylki` (user) and `io.github.kolunmi.Bazaar` (system). `~/.var/app/com.fastmail.Fastmail` is a
  data folder with no app behind it, and neither `flatpaks.txt` nor `bootstrap.sh` names Fastmail's app. So
  three app sign-ins are left, and Fastmail's is settled: nothing installs the app.
- For each of the six linked folders of `~/.claude`, `readlink -f` of the link equals `readlink -f` of the
  repo's folder today. The Online Accounts count command in gate 4 prints `1` today.

Geoff, 2026-12-15, on where the app sign-ins go: "They should go into the second sitting, or ideally into
incrypted file that the installer could use. Or I could give it access to Proton Pass early on, and then it
would have everthing it needs." The session he talks to decided that neither alternative is built, for the
reasons in the spec's Calls table: those accounts sit in vault `Private`, which the `proton-pass` skill's
vault map gives to Geoff alone, and the encrypted file he describes is the old login keyring that record
0008 leaves behind. Geoff reversed that call the next day: see the section below.

### Geoff's ruling of 2026-12-16: Claude reads Proton Pass

Geoff, 2026-12-16, in order: "My plan is to give claude full access to Proton Pass for this. Let's set that up
now." "I'd like to have claude have full access, because I'd like to do some vault cleanup as well." "It should
keep them for good." This reverses the call above, so the three app sign-ins become Claude's.

Done that day outside the spec, by Geoff and the session he talks to:

- Geoff ran `pass-sitting`, and agent `thinkpad-claude` now holds editor on the four personal vaults as well
  as the five technical ones. The grant map and the `proton-pass` skill name the four. This file names
  `Private`, `Family`, and `Parents`, and leaves the couple's shared vault to them, since its title carries a
  first name. `Proton recovery` stays closed to every agent.
- Four edits sit uncommitted in this worktree and land with the spec: four rows in
  `secrets/proton-grants.tsv`, the Readers column and the sentence after the table in the `proton-pass` skill,
  and a comment each in `bin/.local/bin/check-drift` and `bin/.local/bin/claude-pass`.

Read on 2026-12-16 for the fold, on Classic:

- Names. `pass-access:36-37` labels its rows `$HOST-claude` and `$HOST-scripts`, whatever Proton calls the
  agents. Proton's name is the one `agent create` was given, and the grant map uses it. So the map says
  `thinkpad-claude` while `check-drift` looks up `thinkpad-x1-claude`.
- `check-drift` exits 1 with ten `x` lines: eight `grant extra` lines for `thinkpad-x1-claude` (the map's nine
  vaults less `Age key`, where the old agent still shows no share), one for `thinkpad-x1-scripts` on
  `Age key`, and one Brewfile line, "Formula mise needs to be installed or updated". Its five `!` lines are
  repo state.
- `check-drift:146` says "PASS_ACCESS and PASS_GRANTS point the leg at a stub and a test map", and line 148
  reads the map from `PASS_GRANTS` when it is set. Gate 3's `sed`, run on today's map and piped to the count
  of task 6's done item 5, prints `9 thinkpad-x1-claude editor` and `1 thinkpad-x1-scripts viewer`. The search
  for the old names prints `10`, and no row names `Proton recovery`.
- The keyring's two app entries were read with `busctl --user get-property` on each item's `Label` and
  `Attributes`, which return no secret. "The keyring" table above holds them, with the address and the
  account id replaced by placeholders. Gate 4's count command prints `1` for Hylki today. `secret-tool search`
  is used nowhere: it prints the secret.
- Online Accounts. `gdbus introspect` on `/org/gnome/OnlineAccounts/Manager` shows `IsSupportedProvider` and
  `AddAccount(in s provider, in s identity, in s presentation_identity, in a{sv} credentials, in a{ss}
  details, out o account_object_path)`. Nobody called `AddAccount`. The keyring entry alone makes no account:
  it is keyed to an account id that lives in `~/.config/goa-1.0/accounts.conf`, which the restore list drops.
  That file has one account and the keys `Provider`, `Identity`, `PresentationIdentity`, `Uri`, `CalDavUri`,
  `CardDavUri`, `AcceptSslErrors`, and three `Enabled` switches. Only the key names were read, and none is a
  secret's. The archive still carries the file, since the exclude list doesn't name it. The entry's secret
  wasn't read, so its format is unread.
- Hylki. The label has the shape the Rust `keyring` crate writes. Whether the secret is a password or a token
  is unread, so the builder takes the format from the app's source. Its `config` and `data` folders are on
  the restore list.
- sportsyou. `bin/.local/bin/sportsyou` starts its window with `--user-data-dir` set to
  `~/.local/share/sportsyou-chromium` and `--app=https://sportsyou.com/login/`, and with
  `--disable-extensions-except` naming its own extension when that is installed. The Claude extension lives in
  the `Default` profile, and only from key path step 15. So Claude in Chrome can't fill that window, and a
  sign-in made in a `Default` tab doesn't reach it. The unattended route is a browser driven on that profile
  folder. Nobody ran one.
- Not read: which vault holds each of the three credentials, and whether any sign-in asks for a second
  factor. No item was opened.

What the fold changed in the design: the rename of the map's rows moved from task `dakota-bootstrap` to task
`runbook-rewrite`, because the map uses Proton's names and the old agents live until key path step 15; gate 3
checks the new grants through `PASS_GRANTS`; task `move-runbook` picks each app's sign-in route; and the
recovery key's place in `Private` became question 3, because that vault was chosen when no agent read it.
