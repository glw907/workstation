# thinkpad-x1 moves to Bluefin Dakota, and Chrome becomes the test browser

Status: approved 2026-12-16 (Geoff: "Spec approved. Start the work.")

Evidence: `../research/2026-12-14-dakota-laptop.md`. Brief: `../plans/2026-12-14-dakota-laptop-spec-brief.md`.

Five tasks change the repo before the wipe. Google Chrome becomes the test browser, one script archives the
whole home and restores a named list, the bootstrap learns Dakota, the shared lists and paths are made true
for both images, and a move card and a session log are written. Geoff then backs up, test-boots the stick,
and installs. He installs Claude Code on the new system, and that session drives the rebuild: it gathers
Geoff's sign-ins into two sittings, runs the restore, setup, and three app sign-ins between them, and logs each
miss. A sixth task rewrites the runbooks from that log, for pavilion, which this move rehearses.

## Questions for Geoff

Geoff answered eight on 2026-12-15; the evidence file holds his words. On the Authenticator export's
password: "It can live in my head. It doesn't have to live there long." His approval on 2026-12-16 took the
two drafts below:

1. The first session's permission mode. It runs stock Claude Code, without the repo's rules until setup writes
   them. Drafted on `auto`. If a fresh sign-in doesn't offer it, he picks another and approves commands until
   sitting two.
2. This repo is public, and key path step 4 names the vault and the item title that hold the disk's recovery
   key. Drafted on keeping both: they are Geoff's words, and neither opens the vault.

## Intent

Geoff, 2026-12-14: "My goal is to have the install rebuild so the use experience is as close as possible,
without bringing over any cruft." Dakota "is where all the development effort for bluefin is currently
directed", and the laptop goes first because it "is less critical for me, since it's mostly a remote use
machine." On the browser: "we can move from Chromium to Chrome." On 2026-12-15 he added that Claude Code
should "drive the rebuild", that sign-ins should be "out of the way cleanly and quickly", and that the result
"should feel like the same workstation".

The goals are a laptop on Dakota that passes gates 1 to 5, and a runbook for pavilion written from a real run.
Out: moving pavilion, its gaming image, its Samba label and firewall zone, removing Classic-only pieces,
renaming the Chromium helpers, and any change to Zen. The work has failed if a credential or a file Geoff uses
exists only on the wiped disk, or if pavilion's daily sync or its drift check breaks.

## Approaches considered

The plainest is a hand install with the scripts written afterward, which makes pavilion the first machine to
run the scripted path. The pavilion brief's gated pilot rehearses a kernel argument this laptop doesn't need.
Geoff chose the middle: script, install, then correct. For the browser, layered Chromium can't exist on Dakota,
and Chromium in a distrobox broke in five places on 2026-11-20. Restoring the whole home carries the cruft.

## When it goes wrong

Each step and gate names its failure branch in its table's last column. Before the wipe, a failure leaves the
laptop on Classic. After it, the last resort is a Classic reinstall and the same restore, in gate 3's row.

| Limit | Value |
| --- | --- |
| Disk | The archive is 16.1 GB before compression, in at most 65 chunks of 250 MB, and the laptop has 58 GB free. `verify` reads pavilion's `df` first, and `copy` the drive's. Geoff deletes the R2 copy, the drive's, and both hosts' chunks 30 days after gate 5 |
| Spend | Six build sessions and eleven reviewer reads, none on Fable. No measured share per task exists; the week stood at 22 percent for all models and 5 for Fable |
| Geoff's time on Dakota | Two sittings. What falls outside them: the installer and first boot, which come before Claude Code exists; the restart, which opens sitting two; gate 5's update; and the deletes 30 days on |

| Failure | What then |
| --- | --- |
| The session dies, or setup's new settings stop it mid-run | Geoff runs `cd ~ && claude --resume dakota-move`, with `--chrome` after the restart. `bluefin/dakota-move-log.md` holds each finished step, and the session reads it first. The restore and setup are both safe to run again |
| A step raises a prompt during the unattended run | The session logs it, goes on with the steps that don't depend on it, and brings it to sitting two |
| The Proton code is lost after the wipe, because pavilion or its Authenticator fails | The export imports into Authenticator on any machine, with its password, which Geoff keeps in his head for the move. Pavilion's `~/Documents` holds it, and so do both archive copies, which the paper age key opens by hand with `age -d`, without Proton. Past that only Proton's own account recovery is left, so the install waits for gate 2's Authenticator row |
| The drive doesn't mount on Dakota, or a chunk on it fails its hash | A drive that fails key path step 7's check, with Geoff there: `restore --from` the copy pavilion kept after `verify`, its chunks and the encrypted manifest, pushed inside sitting one. Pavilion pushes it, because the laptop's SSH key is inside the archive and it can't sign in to pavilion. The laptop session runs `sudo -A systemctl start sshd` and reads out the laptop's address; Geoff, in a terminal on pavilion, runs `rsync -a ~/home-archive/ glw907@ADDRESS:home-archive/` and types his laptop password; the laptop session then stops `sshd`. The October handoff opened SSH the same way in the other direction (`SECOND-WORKSTATION.md`). Whether Dakota ships `sshd` with password sign-in on wasn't read; if it doesn't, or when a chunk fails its hash during the unattended restore, plain `restore` reads R2, the one source that needs nobody |

## Mechanisms

| Mechanism | Label | Rests on |
| --- | --- | --- |
| Chrome unpacked from Google's RPM into `/opt/google/chrome` | Assembled | `update-widevine` already downloads that RPM and unpacks it with `rpm2cpio \| cpio`; the 2026-11-20 check found all 32 libraries in Dakota's image |
| Chrome's policies in `/etc/opt/chrome/policies/managed/` | Documented | chromium.org, "Linux Quick Start": "Google Chrome looks for policies installed in /etc/opt/chrome/policies" |
| `dev-browser`, one script every caller runs | Invented | Probe: `/usr/bin/chromium-browser` is itself a Bash script, so Playwright already starts through a wrapper |
| A room's probe list filled with whichever browser binary exists | Assembled | `cleanroom`'s `fill_probe_list` already swaps placeholders such as `@NAME@`. A room can't run `dev-browser`: its sandbox denies reads of the real home, and its `PATH` is Homebrew, `/usr/bin`, and `/bin` |
| A weekly user timer that does nothing where `/opt/google` is missing | Assembled | `workstation-sync` enables every timer in `upkeep` on each host; systemd's `ConditionPathExists=` |
| Whole-home archive: `tar`, `zstd`, `age -r`, 250 MB chunks, R2 | Assembled | The October handoff in `SECOND-WORKSTATION.md` |
| A second copy of the encrypted archive on Geoff's external drive, read with `--from` | Assembled | The same chunks R2 holds. Dakota's kernel config builds `EXFAT`, `VFAT`, `BTRFS`, `XFS`, and `NTFS3` (`files/linux/fdsdk-config.sh`, branch `testing`), and Classic loads the same modules, so exFAT or FAT32 mounts on both with no added package. A 250 MB chunk is far under FAT32's 4 GB file limit |
| Authenticator's entries move by its encrypted Aegis backup | Read from source | At tag 4.6.2, the installed version, `src/backup/aegis.rs` sets `ENCRYPTABLE` true for backup and for restore, and `src/models/keyring.rs` stores each token as a keyring item. The app's keyring file opens with a key the host keyring holds, and that keyring isn't restored, so the app's files alone can't come back. Nobody has run the import |
| Ghostty is Dakota's terminal, reached through `xdg-terminal-exec` | Read from source | Dakota's `files/dconf/06-dakota-keybindings` says Ptyxis "is not installed in dakota", and its patch `0002-ghostty-dual-theme` says "Dakota uses Ghostty as its primary terminal emulator" |
| A per-image GNOME settings file, read after the shared one | Assembled | `custom.conf.pavilion`, which `check-drift` already picks by host |
| `setup` installs the GDM drop on Dakota | Read from source | `check-drift:381` pairs it and prints an `x` line when it is absent. `setup_etc_drops` installs only the policies and one udev rule, and pavilion's drop went in by hand |
| New Proton agents named `thinkpad-x1-scripts` and `thinkpad-x1-claude` | Assembled | `SECOND-WORKSTATION.md` Part 1 step 4, which pavilion ran. A Proton agent's name is whatever `agent create` was given, and the grant map uses that name. `pass-access` labels its rows `<host>-claude` and `<host>-scripts` whatever Proton calls the agents, and `check-drift:159` looks up those two. The old agents were made as `thinkpad-claude` and `thinkpad-scripts`, so the check prints nine `x grant extra` lines here today and exits 1. The new ones take the host's names, so all three agree once task 6 moves the map's rows |
| Claude signs three apps in from Proton Pass, with nobody at the keyboard | Assembled | `claude-pass` already reads an item for a session. The evidence file holds the two keyring entries' attributes and Online Accounts' `AddAccount` method. Nobody has run a route, and each secret's format is unread |
| A setup that goes on past a failed step | Read from source | `phase_setup` runs every step, names the failed ones, and exits 1 |
| Claude Code from Homebrew's cask on a bare Dakota | Read from source | Dakota ships Homebrew as `/usr/share/homebrew.tar.zst`, which `brew-setup.service` unpacks, with `/etc/profile.d/brew.sh` setting the path (`elements/bluefin/brew.bst`, `ublue-os/brew`). `bluefin/Brewfile:73` is the cask, and `setup_verify_claude_code` warns against the native installer |
| `setup` calls `sudo -A` when the askpass helper works | Assembled | `claude-askpass` prints the cache that `claude-sudo-setup` fills from a `zenity` dialog, and `bootstrap.sh:343` already calls `sudo -A`. Dakota's `sudo` is sudo-rs, pinned at v0.2.16, and its changelog adds `-A` with `SUDO_ASKPASS` in 0.2.11 |
| One named session, resumed once | Documented | `claude --help`: `-n, --name <name>`, and `-r, --resume [value]`, "Resume a conversation by session ID or name" |
| Links named `-home-glw907-*` that point at the restored `-var-home-glw907-*` project folders | Invented | Dakota's home is `/home/glw907` (`files/bindmounts/home.mount`, `migrate-var-home-passwd.bst`, PR 1117), and Claude Code names a project's folder after its path. Syncthing's `claude-memory` folder keeps the old names, which pavilion reads. Its ignore file ends in `*`, which already skips a top-level link, and `workstation-syncthing` rewrites the file if it holds anything else |
| Six apps that are stock on Classic are listed by name | Read from source | `projectbluefin/common`'s `system-flatpaks.Brewfile` holds 31 apps, the set its `preinstall.d` installs, and Dakota's `common.bst` copies it to the path `check-drift` already reads. Classic's copy on this laptop holds the six and common's doesn't |
| A Brewfile line that applies on one image | Assembled | Lines 38 and 41 already end in a Ruby `if`, and `check-drift`'s leaves leg reads only a line's name |
| Dakota is the image with `bootc` and no `rpm-ostree` | Assembled | The pavilion brief's verified fact; gate 1's probe records `os-release` for the rewrite |
| Secure Boot key by MokManager, password `dakota` | Read from source | `daemon.py`, `dakota-secure-boot` |

## Assumptions

Least proven: Chrome unpacked from the RPM runs on Dakota with its sandbox. Nobody has run it there, and the
classifier refused the container test. Gate 4 is its first proof, since Geoff's test profile "can easily be
re-created with Chrome", and gate 4's last column holds the fallback.

| Assumption | Settled by |
| --- | --- |
| The stick boots with Secure Boot on, through MokManager | Gate 1 |
| Dakota has a Secret Service keyring that unlocks at login | Gate 1's probe shows only that the bus name exists, since the live session's keyring isn't the installed system's. Sitting one's two stores are its first use, and gate 3a settles the unlock after a restart |
| The image has `zenity` and `secret-tool`. Unread: Dakota's source maps zenity to an element outside the image's own stacks | Gate 1's probe records both. Key path step 6 installs a missing one from Homebrew, and the Brewfile's two conditional lines keep `check-drift` quiet about it |
| `/opt` and `/etc/opt` take writes | Gate 1's probe reads the mounts in the live session; `chrome-setup.sh` at key path step 13 is the first real write |
| The home is `/home/glw907`. Read from Dakota's source, not seen on the stick, which is older than the branch read | Key path step 6's first check. If it prints `/var/home/glw907`, the project folders already match, setup makes no link, and the log says so |
| The stock session keeps running while the restore brings back `~/.claude/projects` and setup stows `~/.claude` and writes `~/.claude/settings.json` under it. Nobody has run it. No transcript collides: the session writes to a real folder, `-home-glw907`, Classic's is `-var-home-glw907`, and transcripts are named by UUID | Key path steps 12 and 13. A miss: the resume row in "When it goes wrong" |
| Claude Code reads history and writes memory through a linked project folder. Nobody has run it | Gate 4's first and Syncthing rows |
| `sudo -A` works on the stick's sudo-rs. The pin is read from branch `testing` | Key path step 7's `sudo -A true`. A miss: Geoff runs the restore and `bootstrap.sh setup` in his own terminal at steps 12 and 13, where plain `sudo` asks him |
| `distrobox` builds `term-headless` with nobody at the keyboard | Key path step 13. A miss is logged and stops nothing |
| `pass-cli agent list` names every agent. The vendor's page gives the command and doesn't say what else it prints | Key path step 8, where Geoff reads the list himself |
| Pavilion has Authenticator, which `bluefin/flatpaks.txt` lists, and version 4.6.2 restores its own encrypted backup. The first is unread and the second is read from source, not run | Move step 1, on pavilion, with the laptop untouched. A miss there: `flatpak install flathub com.belmoussaoui.Authenticator`, or Geoff adds each entry on pavilion by hand |
| The installed Dakota mounts the drive. The kernel config is from `testing`, and the stick holds `stable-20261210` | Gate 1, in the live session. A miss makes R2 the restore's source |
| Ghostty opens at 110 by 24, keeps a tab's title, and opens a new window for `xdg-terminal-exec` while one runs. Ghostty's own docs say its GTK window size is inexact, and its shell integration can set titles | Gate 4's terminal row, which judges the config's values and logs the rest |
| `systemd-remount-fs.service` doesn't fail on Dakota, so Classic's mask of it stays behind | Gate 3 logs `systemctl --failed` |
| `sudo bootc status` prints the booted image's digest on Dakota. On Classic the command needs root, and nobody ran it there for this spec | Gate 3, which logs it |
| A room's sandbox runs Chrome from `/opt` | Unproven until a room runs on Dakota; a miss goes in the log |
| No R2 lock stops the delete after 30 days | Unread; the delete is Geoff's step |
| `ghostty -e env ... bash` opens a window whose shell holds the three variables, whether or not a Ghostty is already running. Nobody has run it on Dakota | Key path step 8's first command, whose printed path Geoff reads out. A miss: he types the card's three `export` lines |
| `mise exec node@lts --` fetches Node on a bare Dakota with no config file. Not run | Only key path step 12's R2 branch needs it. A miss: `brew install node`, then plain `restore` |
| The three credentials sit in vaults Claude's agent reads, and none asks for a second factor. Unread: no item was opened for this spec | Key path step 13. A miss: sitting two |
| Online Accounts takes a WebDAV account from `AddAccount` on its manager object. The method is there on Classic today; nobody has called it, and the credential's format is unread | Key path step 13 and gate 4's count. A miss: sitting two |
| Hylki takes a keyring entry that `secret-tool store` writes under its four attributes, beside its restored settings. The value's format is unread | Key path step 13 and gate 4's count. A miss: sitting two |
| A browser Claude drives can sign in on the `sportsyou` window's profile folder. Not run | Key path step 13. A miss: Geoff types it at sitting two, with Claude holding the window open |

## Files and searches

`grep -rli chromium` finds 66 files: 21 change, 8 are live and stay, and the rest are records. Two scripts in
other repos name the Chromium binary by path and are repointed after the move. `git grep -l /var/home/glw907`
finds 448 files, 25 of them outside `docs/`, eval results, and fixtures: 8 change the path. The evidence
file holds each disposition, the classification of every home entry, and proposed records 0005 to 0008.

## Start conditions

Work from `origin/main`. One session is live, the interactive one in `~/.dotfiles` that dispatched this spec.
Tasks 1 to 5 build on either host. Two denial classes apply to task builders: none runs the downloaded Chrome
binary or reads Zen's profile storage.

Two rules hold in every task. A Dakota-only change checks the OS, by `has_rpm_ostree` or `/etc/os-release`,
never the host name, and move step 4 proves pavilion's `check-drift` clean. And `chrome-setup.sh`,
`home-archive.sh`, and `bootstrap.sh` each call `sudo -A` when `SUDO_ASKPASS` is set and `sudo -A true`
succeeds, and plain `sudo` otherwise.

## The key's path

| Step | Where | Who | Action | If it fails |
| --- | --- | --- | --- | --- |
| 1 | pavilion, before the wipe | Claude, then Geoff | Claude runs `shred -u /dev/shm/.age-key-$(id -u)`, so the key cache is empty, then `home-archive.sh verify --host thinkpad-x1`, which must fetch the key through Proton to decrypt. `ws-pass-key --status` prints `path=proton`. Geoff then types the paper copy into a file under `/dev/shm`, runs `age-keygen -y` on it, sees it print `AGE_PUBKEY`'s value, and runs `shred -u` on the file | Stop. The key isn't proven off the laptop |
| 2 | pavilion | Geoff | Proton's second factor is a code in Authenticator, which pavilion holds since move step 1. In a private browser window on pavilion he signs in to Proton with his password and the code pavilion's Authenticator shows, then signs out. He unlocks Proton Pass there | Stop before the wipe. Pavilion's code isn't proven against Proton |
| 3 | installer | Geoff | Picks "With a passphrase" under "Unlock at Startup" | None |
| 4 | installer's final page | Geoff | Types the recovery key into a new Proton Pass item on pavilion, in vault `Proton recovery`, titled `thinkpad-x1 disk recovery key`, and reads it back against the screen before leaving the page. No agent opens that vault. The QR code is no use without a phone | After leaving the page the key is gone: enroll a new one with `systemd-cryptenroll --recovery-key` |
| 5 | first boot | Geoff | Signs in with his password, joins Wi-Fi, waits for the update `dakota-nvidia-switch.timer` starts, and restarts. In Ghostty: `brew install --cask claude-code@latest`, then `cd ~ && claude --name dakota-move --permission-mode auto`. He logs in and pastes the start prompt, copied from `bluefin/DAKOTA-MOVE.md` on the repo's GitHub page | With no Wi-Fi, the prompt is read from the copy on `PROBE` or the drive. Start `uupd.service` by hand. `brew` not found: wait for `brew-setup.service` and open a new window. The cask fails: stop and fix Homebrew, which setup needs too. Never the native installer, which `setup` warns against |
| 6 | Claude session, in `~` | Claude | Checks that `echo $HOME` prints `/home/glw907`. `git clone https://github.com/glw907/workstation.git ~/.dotfiles`; `brew install stow gh proton-pass-cli age` and `brew pin proton-pass-cli`, as the Brewfile's comment asks, plus `zenity`, `libsecret`, or `zstd` where `command -v zenity`, `secret-tool`, or `zstd` finds nothing; `mkdir -p ~/.local/bin ~/.local/share`; `stow -d ~/.dotfiles -t ~ bin`. It starts the log. Its shell predates `~/.local/bin` and the stowed `.bashrc`, so from here each command puts `$HOME/.local/bin` first on `PATH` and sets `SUDO_ASKPASS=$HOME/.local/bin/claude-askpass`. Each window it opens for Geoff is opened as `ghostty -e env PATH="$HOME/.local/bin:$PATH" SUDO_ASKPASS="$HOME/.local/bin/claude-askpass" PROTON_PASS_SESSION_DIR="$D" bash`, with `D` a folder it has just made by `mktemp -d -p /dev/shm`, so the window leans on nothing a running Ghostty passes on | Each is retried alone. Nothing here takes a secret |
| 7 | sitting one | Geoff, at Claude's word | Claude lists the sitting's items, steps 7 to 11, then walks them in order and confirms each with a check that reads no secret. Geoff plugs in the drive, and Claude checks that it mounts and that the archive's folder lists the chunks and the encrypted manifest. Claude runs `claude-sudo-setup`, whose dialog takes his sudo password, and checks it with `sudo -A true` | A wrong password: the dialog again. A `sudo` without `-A`: the assumption row's branch. A drive that doesn't mount or list: pavilion pushes its kept copy before the sitting ends, by the last row of "When it goes wrong" |
| 8 | sitting one, in a Ghostty window Claude opens and never reads | Geoff | The window holds a plain shell, opened as step 6 says, and Claude shows each command for him to paste; Claude runs no `pass-cli` command itself. First `echo "$PROTON_PASS_SESSION_DIR"`, and he reads out the `/dev/shm` path it prints: his Proton session lives in that folder and never in the default one, as `ws-pass-key` keeps its own. Claude never lists or reads that folder. Then `pass-cli login`, with his password and the Proton code from Authenticator on pavilion. Then `pass-cli agent list`, which he reads himself: it gives the real names of the laptop's old agents, and he tells Claude those names for the log. Its output goes to no file | An empty path: he types the card's three `export` lines, then goes on. A login that fails: stop. The laptop holds no credential, pavilion still works, and the age key's paper copy is the last resort |
| 9 | same window | Geoff | If the list has no `thinkpad-x1-scripts`: `pass-cli agent create thinkpad-x1-scripts --expiration 3m --vault "Age key"`, then `ws-pass-key --store`, pasting the token into its dialog. If it has one, the grant map is its record: `pass-cli agent delete thinkpad-x1-scripts` first, then the same two commands. No agent is renewed in place. Claude checks that `ws-pass-key --status`, which reads only the keyring, prints `path=proton host=thinkpad-x1`. That shows a token is stored; step 11's last check proves it | The token shows once. If it is lost, delete the agent and create it again |
| 10 | same window | Geoff | The same branch for `thinkpad-x1-claude`: `pass-cli agent create thinkpad-x1-claude --expiration 3m`, the name exact, since `pass-access` and `check-drift` build it from the host; `pass-cli agent access grant thinkpad-x1-claude --vault-name V --role editor` once for each of the nine vaults the grant map lists for `thinkpad-claude`: the five technical ones (`Infrastructure`, `Projects`, `ASC`, `Test accounts`, `Age key`) and the four personal ones Geoff opened on 2026-12-16. Claude prints the nine commands from the map, each vault name quoted, for him to paste, and logs only their count. `Proton recovery` gets no grant. Then `secret-tool store --label "Proton Pass claude agent" service proton-pass-agent-claude host thinkpad-x1`. He tells Claude the expiry date for the log. Claude checks that `claude-pass --status` prints `path=proton` | As step 9. Gate 3's `check-drift` names any vault granted wrong or missed, and a step 13 sign-in whose vault lacks its grant waits for sitting two |
| 11 | same window | Geoff | The recovery key's test: `sudo cryptsetup open --test-passphrase DEVICE && touch /dev/shm/luks-ok`, with `DEVICE` the one `lsblk -o PATH,FSTYPE` marks `crypto_LUKS`, which Claude reads out. He types the key from pavilion's Proton Pass, or copies it from this window's `pass-cli` session. Then `gh auth login --hostname github.com --git-protocol https --web --scopes workflow`, typing its one-time code at `github.com/login/device` on pavilion, where he is signed in. Then, in a terminal on pavilion, the card's `find` counts for gate 4, which he reads out: for `~/Documents`, and for the `memory` files under `~/.claude/projects`, the total and the files newer than the archive's date. Claude checks that `/dev/shm/luks-ok` exists and that `gh auth status` passes. Then it proves both tokens while Geoff's session can still mend them, since the keyring checks of steps 9 and 10 pass on a mis-pasted token: `ws-pass-key` fills the key cache, and `age-keygen -y` on the cached key prints `AGE_PUBKEY`'s value; then `claude-pass item list --vault-name Infrastructure >/dev/null` exits 0, its titles discarded. Last, Geoff types `pass-cli logout` and closes the window, and Claude removes the session folder, so no full-account session is left through the unattended steps | Each is retried alone. A recovery key that fails: step 4's branch. A token that fails: its agent is deleted and made again by step 9 or 10, before the logout. Throttled: step 12's branch |
| 12 | unattended | Claude | `bluefin/home-archive.sh restore --from DIR`, where `DIR` is the archive's folder on the drive; when the drive failed step 7's check, `DIR` is the copy pavilion pushed in sitting one; plain `restore` reading R2 is the last resort, and the only other source open with nobody there. Either way the key comes from Proton through `ws-pass-key` and lands in `/dev/shm`, where step 11 already put it, `age-keygen -y` must equal `AGE_PUBKEY`, `scripts/secrets/sync.sh --local` fills `~/.local/secrets`, then the list is extracted. It exits 1 if a listed path didn't come back. Of `.config/gh` the list takes only `config.yml`, so step 11's sign-in stands | Throttled: wait 25 minutes, then space calls 150 seconds. A mismatch shreds the cached key and extracts nothing. A chunk that fails its hash: R2, the one source that needs nobody. It needs `npx`, which a bare Dakota lacks: `brew install mise`, then `mise exec node@lts -- bluefin/home-archive.sh restore`, then step 13 unchanged. The restore comes before setup on every branch: a setup run first would fold `~/.config/autostart` into a link that the restore then writes through into the repo, and would clone repos under `~/Projects` that the restore then lands on |
| 13 | unattended | Claude | First the counts: it logs the laptop's two `find` counts beside pavilion's. Syncthing may start when each lies between pavilion's total less its newer files and pavilion's total; otherwise the one setup run carries `BOOTSTRAP_HOLD_SYNCTHING=1`, and the question goes to sitting two. It moves aside any real folder named `agents`, `docs`, `output-styles`, `rules`, `skills`, or `tooling` in `~/.claude`, which a first launch can create and stow links whole. Then `~/.dotfiles/bluefin/bootstrap.sh setup`, once: it calls `sudo -A`, makes the project links, builds `term-headless`, and starts Syncthing last. Then the three app sign-ins, which are Claude's since Geoff's ruling of 2026-12-16: the Online Accounts entry for contacts and calendars, first, because Hylki reads its address books; Hylki's mail account; and sportsyou. For each, Claude reads the credential with `claude-pass` into a pipe or a file under `/dev/shm` that it removes after use, never onto the screen, into an argument, or into the log. It signs in by a keyring entry through `secret-tool store` on standard input with the attributes the evidence file's keyring table records, or by the app's own flow, such as Online Accounts' `AddAccount` call, or, for sportsyou, by a browser it drives on the profile folder the `sportsyou` window uses. Claude in Chrome can't fill that window, which loads no extension but its own. Which route each app takes is the builder's call: task 5 writes it in the card, and the evidence file says what is unread. Every Proton sign-in of this step, the three reads and the gate checks alike, runs 150 seconds after the last, the throttle's spacing. The log holds each route and result, with no item title and no username. A sign-in that needs Geoff's hands waits for sitting two: a second factor, a route that fails, or a command the permission check refuses. Then every check of gates 3, 3a, and 4 that needs nobody, with `mise exec --` before a command that needs Node, which its shell's `PATH` lacks until the restart. It writes each result to the log and asks Geoff to restart | Setup names each failed step; the session fixes it and runs setup again. A sign-in that fails is tried once, logged, and left for step 15, since a repeat can lock the account |
| 14 | sitting two, after the restart | Geoff | Types the login keyring's password when asked. In Ghostty: `cd ~ && claude --resume dakota-move --chrome`. A session started without `--chrome` doesn't write Chrome's native-host file (`SECOND-WORKSTATION.md`), and gate 4's claude-in-chrome check would fail. Claude lists the sitting's items and runs `claude-sudo-setup` again, since the restart emptied its cache | No session by that name: `claude --continue --chrome` in `~`. The log carries the state either way |
| 15 | sitting two | Geoff, with Claude checking each | Restores the export into Authenticator and compares every code with pavilion's. Opens Zen, whose restored profile carries the Proton Pass extension, and unlocks it. Adds the Claude extension to Chrome's fresh `Default` profile and signs in. Then any of step 13's three app sign-ins the log shows unfinished, Online Accounts before Hylki: Claude has the app's sign-in screen open and fills what it can as in step 13, and Geoff supplies what needs his hands, a second factor for example, or fills the whole form from Proton Pass. Accepts the trust prompt once in `~/.dotfiles` and in each repo under `~/Projects`, which Claude lists: the rebuilt `.claude.json` asks again, and `claude --bg` refuses an untrusted folder. Looks over the terminal. Has a pavilion session confirm gate 4's memory check. Decides a held Syncthing start; Claude then runs `setup` without the hold. In a window Claude opens as at step 6, with a new session folder, after a fresh `pass-cli login`, deletes the laptop's old agents, types `pass-cli logout`, and Claude removes the folder. The grant map's rows move to the new names after that, in task 6. Deletes the export from `~/Documents` | He signs in to the extension again. Every other item has its gate row's branch |

## Gates

| Gate | Passes when | If it fails |
| --- | --- | --- |
| 1 Test boot | The laptop entry boots the live session with Secure Boot on; MokManager may ask to enroll the key from the `DAKOTA` volume | Not a failure: turn Secure Boot off, install, run `ujust enroll-secure-boot-key`, turn it on |
| 1 | The touchpad and Wi-Fi work. The reports of `probe.sh` and `probe-laptop.sh` show a Secret Service bus name, `/opt` and `/etc/opt` mounted `rw`, and no `rpm-ostree`; a report that exists but lacks one of the three fails the gate. The live session's keyring isn't the installed system's, so the keyring's own check waits for gate 3a | Stop. The laptop stays on Classic |
| 1 | Geoff plugs the drive in, Files opens it, and the probe report holds its filesystem and a listing of the archive's folder | Not a stop. Pavilion's kept copy, pushed at key path step 7, or R2 becomes the restore's source, and the log says so |
| 2 Backup | On pavilion, with the key cache emptied first (key path step 1), `home-archive.sh verify --host thinkpad-x1` exits 0: chunk hashes match, the archive decrypts, the listing equals the manifest. With `main` applied there and the eight dropped formulas uninstalled (move step 4), pavilion's `check-drift` prints no `x` line | Stop before the wipe |
| 2 | On the laptop, `home-archive.sh verify --from DIR` exits 0 against the drive's copy, by the same three checks. It downloads nothing and writes nothing under `$HOME`, so the laptop stays frozen | Run `copy` again. A drive that still fails is left out, and the copy pavilion verified carries the move: pushed from pavilion at key path step 7, or read from R2 |
| 2 | On the laptop, `home-archive.sh check-list` exits 0: every restore-list entry is in the manifest, and for each one the listing's entry count equals the `find` count `create` took of the live path. The work check then finds nothing unplaced. `check-drift --work-only` shows no line for `~/.dotfiles`. In `~/.dotfiles` and every repo under `~/Projects`, `git stash list`, `git branch -vv`, `git worktree list`, and `git status --short` in each worktree, all run with `GIT_OPTIONAL_LOCKS=0` so they write nothing, show no stash, local-only branch, unpushed commit, or uncommitted file that isn't under a restored path or dropped by Geoff by name | Stop |
| 2 | Authenticator on pavilion lists as many entries as the laptop's. For every entry, the Proton account's first, Geoff reads the code on both screens inside one 30-second step, and the two match. Key path step 2 then passes. The Classic ISO on pavilion matches its checksum | Stop. The laptop holds the only copy of a second factor |
| 3 Install and restore | `mokutil --sb-state` reads enabled, and the disk opened with the passphrase. `/dev/shm/luks-ok` exists, which Geoff's own command at key path step 11 writes only when the recovery key opens the disk. Claude never reads that item or that window. The session logs the image digest `sudo bootc status` prints, and `systemctl --failed` | Log and fix. Unfixable: reinstall from the Classic ISO that pavilion checksummed at gate 2, by the quick card. `home-archive.sh restore` runs the same there, because the archive holds the whole home and the script uses no Dakota-only tool |
| 3 | `restore` exits 0, so every restore-list path came back, and every path it printed is on the list. `bootstrap.sh setup`, which the session runs after the restore, exits 0 and its printed checklist passes. Each of `agents`, `docs`, `output-styles`, `rules`, `skills`, and `tooling` in `~/.claude` is a link into the repo: `readlink -f ~/.claude/NAME` equals `readlink -f ~/.dotfiles/claude/.claude/NAME` for all six. On Dakota that checklist carries the lines task 3 gives it, and the `rpm-ostree status`, `docker`, and `restorecon` lines don't apply. `check-drift` prints no `x` line, its grant lines included, and no `!` line outside repo state. Until task 6 renames the grant map's rows, at gate 5 too, the session runs it as `PASS_GRANTS="$T" check-drift`, where `T` is a temporary copy written by `sed -e 's/^thinkpad-claude\t/thinkpad-x1-claude\t/' -e 's/^thinkpad-scripts\t/thinkpad-x1-scripts\t/' ~/.dotfiles/secrets/proton-grants.tsv`, so step 10's nine grants are checked against the old agent's nine rows | The same |
| 3a Security | `age-keygen -y` on the cached key prints `AGE_PUBKEY`'s value; `ws-pass-key --status` printing `path=proton` only points at that check. `scripts/secrets/sync.sh --verify` exits 0. `claude-pass item list --vault-name Infrastructure >/dev/null` exits 0; the titles it prints are discarded, since the log lands in a public repo | The restore stops at that line, and the laptop isn't used for credentials |
| 3a | The keyring works as it does today. After a restart GDM logs `glw907` in with no prompt, as the `/etc/gdm/custom.conf` that `setup` installed says. The login keyring then asks for its password once, Geoff types it, and it stays open for the session. That restart opens sitting two. After key path step 14's dialog, `sudo -k`, then `sudo -A true` works; `ssh` reaches each household server; `gh auth status` passes | The same |
| 3a | Geoff restores the export into Authenticator on the laptop, and every entry's code matches pavilion's | Make a new export on pavilion and restore that. Pavilion's entries stand either way |
| 3a | Proton Pass fills a login in Zen; `chrome://policy` lists the four policy files' keys, with the password manager off. Then Geoff, in key path step 15's window after a fresh `pass-cli login`, runs `pass-cli agent delete` on each old laptop agent the log names (the grant map calls them `thinkpad-scripts` and `thinkpad-claude`), and a second `pass-cli agent list` shows `thinkpad-x1-scripts` and `thinkpad-x1-claude` as the laptop's only agents. He ends with `pass-cli logout`. The map keeps the old names until then, since it uses Proton's names, and task 6 moves its rows | The same |
| 4 Experience | Zen with its profile and theme; kitty; GNOME settings and dock; `workstation-sync --status` ok. Claude Code with its history: a session started in `~/.dotfiles` lists that project's earlier sessions under `/resume`, through the link `-home-glw907--dotfiles`. `kitty-headless-shot -c 'echo hi' shot:test` writes its PNG from the new box. No notice from `uupd` or Bazaar has appeared since first boot; one that has is turned off by its own setting and logged | Log and fix. Links that Claude Code won't follow: pause the laptop's `claude-memory` folder, log it, and task 6 decides; pavilion's copy stands |
| 4 | The terminal, against today's Ptyxis dump in the evidence file. `xdg-terminal-exec --print-id` prints `com.mitchellh.ghostty.desktop`. `ghostty +show-config` holds `window-width = 110`, `window-height = 24`, `font-size = 11`, and the two-theme line, and `tput cols` and `tput lines` in a new window are logged beside them. `diff` of `/etc/skel/.config/ghostty/config.ghostty` and the stowed file, comments aside, shows only the five lines task 3 names. Geoff sees today's colours in light and dark, a coloured prompt, a tab that keeps the title `TAB_TITLE` gave it, the dock's first entry and Ctrl+Alt+T opening Ghostty, and Super+Shift+P opening `phone-check --pause` in a new window. The session logs what `claude-as chain --tab`, `claude-kill`, and the 18 GB tab cap do without Ptyxis | Log and fix. None of it stops the move |
| 4 | Syncthing. Before setup's last step starts it, the session logs `find` counts of `~/Documents` and of the `memory` files under `~/.claude/projects` beside pavilion's, which Geoff read out at key path step 11, and lets setup start it only by key path step 13's rule. Exactly one Syncthing runs, Homebrew's: `brew services list` shows it started, and for Dakota's own unit `systemctl --user is-enabled syncthing.service` prints `disabled` and `systemctl --user is-active syncthing.service` prints `inactive`, since its shell extension can start it without enabling it. Pavilion then shows the laptop under its old device ID, with no new device to accept. After the first scan neither host holds a `.sync-conflict` file, and pavilion's counts are no lower. A memory file that a laptop session writes in `~/.dotfiles` reaches pavilion under `-var-home-glw907--dotfiles/memory`, and pavilion's `~/.claude/projects` holds no entry named `-home-glw907*`, the stock session's own `-home-glw907` folder included | Stop Syncthing on the laptop and log it. Pavilion's copy stands |
| 4 | The three app sign-ins of key path steps 13 and 15. Two tests read no secret, and the session runs them after step 13. `gdbus call --session --dest org.gnome.OnlineAccounts --object-path /org/gnome/OnlineAccounts --method org.freedesktop.DBus.ObjectManager.GetManagedObjects \| grep -c account_` prints `1`, as it does on Classic today; the reply names the account and goes no further than `grep`. And `for i in $(busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/aliases/default org.freedesktop.Secret.Collection Items \| tr ' ' '\n' \| tr -d '"' \| grep ^/); do busctl --user get-property org.freedesktop.secrets "$i" org.freedesktop.Secret.Item Attributes; done \| grep -c co.hyprlab.Hylki` prints `1`, as today: it reads attributes only, where `secret-tool search` would print the secret. Neither shows that the server took the sign-in, and sportsyou has no such test. So at sitting two Geoff looks: GNOME Contacts lists the server's address book, Hylki shows mail that arrived after the archive's date, and the sportsyou window shows the feed. He says yes or no to each, and the log holds that word alone | Log and fix. None of it stops the move |
| 4 | Chrome, after Geoff adds the Claude extension to its fresh `Default` profile and signs in, with the session starting Chrome on his go-ahead (he runs any start the classifier refuses). `dev-browser --version` prints `Google Chrome`, which covers the PNG `chromium-shot` writes. claude-in-chrome reads a tab and the Playwright MCP opens a page, and in each `navigator.userAgentData.brands` holds a brand besides `Chromium` and the placeholder; Chromium holds only those two, and the plain user agent can't tell the browsers apart. One site repo's gate and cairn-cms's fast lane pass | Log and fix. If Chrome itself fails, Playwright's own browser covers the MCP and screenshots, claude-in-chrome waits, and Geoff decides whether that blocks |
| 5 After an update | After the next ordinary update and restart, `sudo bootc status` prints a different image digest from the one logged at gate 3. The same digest means no update ran, and the gate waits. Gate 3's second row, less the restore, and gate 3a's checks pass again | Roll back with `bootc rollback`, log it |

## The move, in order

| Step | Who | What |
| --- | --- | --- |
| 1 | Geoff, on both hosts | In Authenticator on the laptop, opens Backup & Restore in the main menu, types a password in the Aegis row's "Key / Passphrase" field under Backup, and saves the file in `~/Documents`, which Syncthing carries to pavilion. An empty field still writes a file, locked with an empty password, so the field must be filled. In Authenticator on pavilion, he restores from that file with the same password. Then gate 2's Authenticator row and key path step 2. The laptop's Authenticator stays as it is until the wipe |
| 2 | Claude, then Geoff | Runs gate 2's work check; Geoff has each finding pushed or dropped by name. Two folders stay off the restore list: `household-it`'s second checkout, whose branch is gone from `origin`, once its one changed file is placed, and `puppy`, once its `notes.md` is moved to `~/Documents` |
| 3 | Geoff, in his terminal | Closes Zen, stops Syncthing, and ends every Claude session on the laptop, then `bluefin/home-archive.sh create`, then `upload`. He plugs in the drive and runs `copy DIR`, with `DIR` a folder on it. The drive needs 17 GB free and a filesystem both systems mount: exFAT or FAT32 by choice, and nothing here formats it. From `create` on the laptop is frozen. Zen and Syncthing stay stopped, and nothing changes but the probe reports on `PROBE` and the checking session's own files under `~/.claude`, which go with the disk. Any other change means a second `create`, and then `upload`, `copy`, and gate 2 again |
| 4 | A Claude session Geoff starts on pavilion, once `workstation-sync` has applied `main` | Key path step 1, which runs `home-archive.sh verify --host thinkpad-x1`; downloads the Classic ISO and checks it. Runs `brew uninstall socat ttyd chafa pandoc git-filter-repo gofumpt hugo bats-core`, then `check-drift`, which must print no `x` line. An app its Flatpak leg names as missing is installed first, since pavilion's list of the six is unread |
| 5 | Claude on the laptop | The rest of gate 2, and `probe-laptop.sh` to `PROBE`. It also copies `bluefin/DAKOTA-MOVE.md` from the merged `main` to `PROBE` and to the drive's folder, so key path step 5's prompt can be read with no network (Geoff, 2026-12-16). The stick's plain `Bluefin Live` entry, copied from `PROBE/dakota-live.conf.orig`, is already its default (2026-12-14) |
| 6 | Geoff | Gate 1, with the drive at hand, then the install: host `thinkpad-x1`, user `glw907`, passphrase unlock, Secure Boot key on. Key path steps 3 to 5 |
| 7 | Claude on Dakota, with Geoff at the two sittings | Key path steps 6 to 15: the preparation; sitting one; the restore, gate 4's count comparison, setup, and the three app sign-ins, with nobody asked; the restart; sitting two. It logs the old agents' names and the expiry date as Geoff gives them, finishes gates 3, 3a, and 4, and writes every step and every miss to `bluefin/dakota-move-log.md` in `~/.dotfiles` |
| 8 | Claude | After gate 5, repoints `print.sh` and `webmail-check.py` in their repos, and task 6 starts |
| 9 | Geoff | Thirty days after gate 5, deletes the R2 prefix, the drive's folder, and `~/home-archive` on both hosts. Pavilion keeps Chromium until its own move |

A fix the repo needs during step 7 lands by "Direct changes" when it qualifies; otherwise it joins task 6.

## Tasks

Stops: `chrome-switch`, Geoff's merge, which `dakota-bootstrap` waits on; `home-archive`, which
`dakota-bootstrap` waits on; `dakota-bootstrap`, which `dakota-idiom` and `move-runbook` wait on; those two,
which the move waits on; `runbook-rewrite`, which nothing waits on. The work closes no backlog milestone. It
runs ahead of `claude-config-alignment` by Geoff's request, and approving the spec approves that order. It
folds #20 and #70 and closes #109 at gate 4. Tasks 1 and 2 each add a leg to `scripts/check.sh`, so the second
to merge takes `main` first.

### Task 1: Chrome behind one script

Name: chrome-switch
Tier: ask
Files: `bin/.local/bin/dev-browser`, `bin/.local/bin/chrome-update`, `bin/.local/bin/chromium-launch`, `bin/.local/bin/chromium-shot`, `bin/.local/bin/cleanroom`, `bin/.local/share/cleanroom/**`, `bluefin/chrome-setup.sh`, `upkeep/.config/systemd/user/chrome-update.*`, `upkeep/.config/systemd/user/widevine-update.service`, `applications/.local/share/applications/*.desktop`, `claude/.claude/tooling/mcp-servers.json`, `claude/.claude/CLAUDE.md`, `claude/.claude/docs/bluefin-admin/browsers.md`, `tests/dev-browser.test.sh`, `tests/test_cleanroom*.py`, `scripts/check.sh`, `docs/decisions/**`
Parent: none

1. Write records 0005 to 0008 to `docs/decisions/` as `Accepted`, from the evidence file.
2. Add `dev-browser`: it execs `${DEV_BROWSER_CHROME:-/opt/google/chrome/chrome}` when that is executable, else
   `${DEV_BROWSER_CHROMIUM:-/usr/bin/chromium-browser}`, passing its arguments through.
3. `chromium-launch` and `chromium-shot` call `dev-browser` and keep their names.
4. Add `chrome-update`, on `update-widevine`'s pattern. `CHROME_DIR` defaults to `/opt/google/chrome`, and
   `CHROME_ETAG_CACHE` names the ETag file. It exits 0 and writes nothing when that folder's parent is missing
   or not writable, or when the binary exists and the RPM's ETag equals the cached one. Otherwise it unpacks
   `./opt/google/chrome` beside the target, swaps the folders only after the unpack succeeds, and saves the
   ETag only after the swap. It uses `rpm2cpio` and `cpio` where present, else `bsdtar`.
5. Add `chrome-update.service` and a weekly `chrome-update.timer`, the service with
   `ConditionPathExists=/opt/google`. Give `widevine-update.service`
   `ConditionPathExists=/usr/bin/chromium-browser`.
6. Add `bluefin/chrome-setup.sh`, which runs the commands done item 5 lists, in that order. `--dry-run` prints
   them and runs none.
7. Point Playwright's `--executable-path` at `/home/glw907/.local/bin/dev-browser`. A room can't reach that
   script, so `cleanroom` fills `@BROWSER@` in the probe list with Chrome's binary where it is executable, else
   Chromium's, and the room's settings allow both.
8. Add `google-chrome.desktop` with `TryExec=/opt/google/chrome/chrome` and
   `Exec=/home/glw907/.local/bin/chromium-launch %U`. Give `chromium-browser.desktop`
   `TryExec=/usr/bin/chromium-browser`.
9. Reword the browser line in `CLAUDE.md` and `browsers.md` to done item 6's sentence, and add the test to
   `scripts/check.sh`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/dev-browser.test.sh` | `No such file or directory` | `dev-browser: OK`. Cases use stub binaries: Chrome's stub runs when executable, Chromium's when not, arguments arrive unchanged; `chromium-shot` and `chromium-launch` reach the stub; `chrome-update` with a missing parent exits 0 and creates nothing; with a fake `curl` that returns the cached ETag it downloads nothing when the binary exists and downloads when it doesn't; a failed unpack leaves the old folder and the old ETag in place; `chrome-setup.sh` on a stub `sudo` calls it with `-A` when `SUDO_ASKPASS` names a helper that works, and without when the variable is unset or `sudo -A true` fails |
| 2 | `grep -c chromium-browser bin/.local/bin/chromium-launch bin/.local/bin/chromium-shot`, then `grep -c -F 'Bash(/opt/google/chrome/chrome *)' bin/.local/share/cleanroom/settings.json`, then `grep -c '@BROWSER@' bin/.local/share/cleanroom/probe-commands.md` | `3`, `3`, then `0`, then `0` | `0`, `0`, then `1`, then `1`. The settings keep their two Chromium lines, and no room file names `dev-browser`. The gate's pytest leg gains a case: the filled probe list names `/opt/google/chrome/chrome` when a stub there is executable, and `/usr/bin/chromium-browser` when not |
| 3 | `grep -A1 executable-path claude/.claude/tooling/mcp-servers.json` | `"/usr/bin/chromium-browser"` | `"/home/glw907/.local/bin/dev-browser"` |
| 4 | `d=$(mktemp -d); mkdir "$d/google"; CHROME_DIR=$d/google/chrome CHROME_ETAG_CACHE=$d/etag bin/.local/bin/chrome-update; test -x "$d/google/chrome/chrome"; echo $?` | `No such file or directory`, then `1` | `0`. `$d/etag` holds the ETag, the real cache file is untouched, and a second run downloads nothing. The builder doesn't run the binary |
| 5 | `SUDO_ASKPASS= bluefin/chrome-setup.sh --dry-run` | `No such file or directory` | Prints, in order: `sudo install -d -o "$USER" /opt/google`; `sudo install -d /etc/opt/chrome/policies/managed`; one `sudo install` line into that folder for each of the four policy files; `chrome-update`; `systemctl --user enable --now chrome-update.timer`. `/opt/google` is still absent |
| 6 | ``grep -c -F 'Chrome where `/opt/google/chrome` exists, Chromium elsewhere' claude/.claude/CLAUDE.md claude/.claude/docs/bluefin-admin/browsers.md`` | `0`, `0` | `1`, `1`. The sentence reads "the test and development browser is the one `dev-browser` runs: Chrome where `/opt/google/chrome` exists, Chromium elsewhere", with the searched words on one line, and goes on: "Claude Code drives its `Default` profile, never Geoff's, and never a Flatpak build." |
| 7 | `grep -x -c 'ConditionPathExists=/opt/google' upkeep/.config/systemd/user/chrome-update.service`, then `grep -x -c 'ConditionPathExists=/usr/bin/chromium-browser' upkeep/.config/systemd/user/widevine-update.service` | `No such file or directory`, then `0` | `1`, then `1` |
| 8 | `grep -c -x Accepted docs/decisions/000[5-8]-*.md` | `No such file or directory` | `1` for each of four files, the line under `## Status` |
| 9 | `bash scripts/check.sh --plan \| grep -x dev-browser`, then `bash scripts/gate.sh` | nothing and exit 1, then `gate exit: 0` | `dev-browser`, then `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 75 (median 21, p90 105 since 2026-10-15; nine changes and two
tests). Time clause: 150. Model: Opus at medium, since the task writes an unattended job that replaces a browser.
No outside input.

### Task 2: the archive and its restore

Name: home-archive
Tier: ask
Files: `bluefin/home-archive.sh`, `bluefin/home-archive-exclude.txt`, `bluefin/home-restore-list.txt`, `bluefin/bootstrap.sh`, `bluefin/README.md`, `tests/home-archive.test.sh`, `tests/fixtures/home-archive/**`, `scripts/check.sh`
Parent: none

1. Copy the two lists from the evidence file's fenced blocks, which state their own syntax.
2. Write `home-archive.sh` with the six verbs of this table.

| Verb | Does |
| --- | --- |
| `create` | Refuses to run while Zen, Syncthing, or a Claude session is running, and fails when `tar` reports a file changed under it. Tars `$HOME`, with paths relative to it and minus the excludes, through `zstd` and `age -r "$AGE_PUBKEY"` into chunks of `CHUNK_SIZE` (default 250 MB) under `ARCHIVE_DIR` (default `~/home-archive`, which the exclude list names), so the laptop needs no private key. A second tar, through `sudo`, takes `/etc/NetworkManager/system-connections` and the host's `/etc` drops, and is encrypted the same way: it holds Wi-Fi passwords. The manifest holds both listings, each plain tar's SHA-256, each chunk's, and a `find` count of each restore-list path under the same excludes. It is uploaded encrypted, and a plain copy stays in `ARCHIVE_DIR`, never uploaded |
| `upload` | Puts the chunks in R2 bucket `workstation-backup` under `<host>/<date>/`, the host from `hostname -s`, so pavilion's move runs the same script with the roles swapped, by `npx -y wrangler r2 object put --remote`. It then writes the date to `<host>/latest` |
| `copy DIR` | Checks DIR's free space against the chunks, copies them and the encrypted manifest, never the plain one, and checks each copy's hash |
| `verify` | Reads `df` and stops under twice the archive's size, downloads, checks chunk hashes, fetches the key as `restore` does, decrypts to `tar -t` without extracting, and compares the listing with the manifest. It keeps the chunks and the encrypted manifest in `ARCHIVE_DIR`, which is all `restore --from` reads. `verify` and `restore` read the prefix of `--host H`, by default `hostname -s`, at the date that host's `latest` object names, so pavilion checks the laptop's archive with `--host thinkpad-x1`. With `--from DIR`, `verify` and `restore` read DIR in R2's place, with no download and no `df` rule, and `verify` writes nothing under `$HOME` |
| `check-list` | Reads the plain manifest and exits 1, naming each restore-list entry that is missing or whose listing count differs from its `find` count |
| `restore` | Takes over `bootstrap.sh`'s key fetch and its `AGE_PUBKEY` check, runs `scripts/secrets/sync.sh --local`, downloads, extracts only the restore list with modes and owners kept, prints each path, and exits 1 naming any listed path it didn't bring back. It restores the saved networks through `sudo`, runs `restorecon` where it exists, and runs `git worktree prune` in each restored repo. With `--from` it needs only `tar`, `zstd`, `age`, and the stowed `bin` package, since it runs before `setup`; from R2 it also needs `npx` |

3. Delete `bootstrap.sh`'s `restore` phase, its case arm, and the checklist's mention, and point `README.md` at
   `home-archive.sh restore` (#20).
4. Add the test to `scripts/check.sh`, claiming `bluefin/home-archive*`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/home-archive.test.sh` | `No such file or directory` | `home-archive: OK`, against a fixture home, a throwaway age key, and a fake `npx`. A round trip restores exactly the listed paths, byte for byte, and a 0600 file under `.gnupg` and one under `.config/age` keep their mode and owner; `restore` exits 1 and names a listed path the archive lacks; an excluded path is absent from the manifest; `check-list` exits 1 on an unlisted entry and on a `find` count that differs; `create` refuses while a stub Zen, Syncthing, or Claude process runs, and fails when a stub `tar` reports a changed file; a changed chunk fails `verify`; with `CHUNK_SIZE` set low so each archive makes at least two chunks, the first chunk of each archive and the uploaded manifest start with `age-encryption.org/v1`, no file `upload` sends holds the marker string the fixture plants in the home and in the root-owned tar, and a wrong key decrypts nothing and extracts nothing; a `!` line's paths don't return, one that ends in `-*` included; `upload` puts the date in `<host>/latest`, which the fake `npx` records; `verify --host other` reads the other host's prefix at the date its `latest` object names, and afterwards `ARCHIVE_DIR` holds the chunks and the encrypted manifest, on which `restore --from` passes; `create` puts the fixture's saved network file in the second tar, and `restore` hands it to the stub `sudo` for `/etc/NetworkManager/system-connections`; the stub `sudo` is called with `-A` when `SUDO_ASKPASS` names a helper that works, and without otherwise. `copy` to a fixture folder leaves exactly the files `upload` sends, byte for byte, so no plain manifest and no marker string; it exits 1 when a stub `df` shows too little room and when a copied chunk's hash differs. With a fake `npx` that fails when called, `verify --from` and `restore --from` on that folder pass and restore the same paths; a changed chunk in the folder fails both; and `verify --from` leaves the fixture home's `find` listing unchanged |
| 2 | `grep -c -e 'restore_' -e 'phase_restore' -e '^ *restore)' -e 'bootstrap\.sh restore' bluefin/bootstrap.sh` | `37` | `0`: the phase, its case arm, the header comment, and `print_checklist`'s mention are gone |
| 3 | ``grep -c -e 'bootstrap\.sh restore' -e '`restore`' bluefin/README.md`` | `5` | `0` |
| 4 | `CHECK_CHANGED_FILES=bluefin/home-archive.sh bash scripts/check.sh --changed --plan \| grep -x home-archive` | nothing, exit 1 | `home-archive` |
| 5 | ``diff bluefin/home-restore-list.txt <(awk '/^`bluefin\/home-restore-list.txt`:/{f=1;next} f&&/^```text/{p=1;next} p&&/^```/{exit} p' docs/research/2026-12-14-dakota-laptop.md)``, and the same with `home-archive-exclude.txt` in both places | `No such file or directory` | prints nothing for both |
| 6 | `bash scripts/gate.sh` | `gate exit: 0` | the same |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for the key handling. Minutes:
90 (the same history; one script, six verbs). Time clause: 180. Model: Opus at medium, a data path. No outside
input.

### Task 3: the bootstrap and the drift check on Dakota

Name: dakota-bootstrap
Tier: ask
Files: `bluefin/bootstrap.sh`, `bin/.local/bin/check-drift`, `scripts/check.sh`, `tests/bootstrap-dakota.test.sh`, `tests/check-drift-*.test.sh`, `bluefin/gnome-settings-dakota.txt`, `bluefin/stow-packages.txt`, `ghostty/**`, `bash/.bashrc`
Parent: home-archive

It starts once `chrome-switch` has merged too.

1. Add `has_rpm_ostree`: false when `BOOTSTRAP_NO_RPM_OSTREE=1` or `rpm-ostree` is off `PATH`.
2. Without it, `devmode` and `layer` print that the image doesn't need them and exit 0.
3. Without it, `setup` skips `require_dx_image`, `setup_dx_group`, and the Chromium policy drop, runs
   `bluefin/chrome-setup.sh`, and has `setup_projects_repos` print a note and return 0 when `gh auth status`
   fails. `setup --steps` prints the step names and runs none.
4. The checklist's browser lines name the browser `dev-browser` runs. Without `rpm-ostree`, its Image block
   reads `bootc status` and has no `docker` line. Its SELinux block prints only where `restorecon` exists, and
   names `$HOME`.
5. `check-drift` prints `skipped: no rpm-ostree` for the layered leg when the command is absent, and pairs the
   policy files with `/etc/opt/chrome/policies/managed/` where `/opt/google/chrome` exists, else with Chromium's.
6. Fix the nested quotes at `check-drift:196`, point the text at `bluefin-admin/secrets.md`, and drop the SC2140
   exclusion in `scripts/check.sh` (#70).
7. Without it, `setup` installs the GDM drop `check-drift` pairs for the host to `/etc/gdm/custom.conf`, and
   `check-drift` pairs the `systemd-remount-fs.service` mask only where `rpm-ostree` exists.
8. Add `bluefin/gnome-settings-dakota.txt` with the two lines done item 6 names. Without `rpm-ostree`,
   `setup_gnome_settings` and `check-drift` read it after the shared file, and its line replaces the shared
   line for the same key.
9. Add a `ghostty` stow package, listed in `bluefin/stow-packages.txt`: `config.ghostty` from the evidence
   file's block, and two theme files holding today's palette.
10. Add `xterm-ghostty` to the colour-prompt `case` in `bash/.bashrc`, and correct the comment above
    `cd -P .`: on Dakota `/home` is a bind mount, so the command changes nothing there.
11. Every `sudo` in `bootstrap.sh` goes through one function that follows the start conditions' rule.
12. Add the test to `scripts/check.sh`, claiming `bluefin/bootstrap.sh`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/bootstrap-dakota.test.sh` | `No such file or directory` | `bootstrap-dakota: OK`. With `BOOTSTRAP_NO_RPM_OSTREE=1`, `devmode` and `layer` exit 0 and call no command (a stub `sudo` records none); `setup --steps` lists `chrome-setup` and neither `setup_dx_group` nor `require_dx_image`; a `setup` run on stubs writes nothing under `/etc/chromium`; `setup_projects_repos` returns 0 with a note when a stub `gh auth status` fails; the checklist holds `bootc status` and neither `rpm-ostree status` nor `docker --version`, and holds `restorecon` only when a stub of it is on `PATH`. The stub `sudo` gets `-A` on every call when `SUDO_ASKPASS` names a helper and `sudo -A true` succeeds, and on none when the variable is unset or that probe fails. With `BOOTSTRAP_NO_RPM_OSTREE=1`, the stub `sudo` also records an `install` of `bluefin/etc/gdm/custom.conf` to `/etc/gdm/custom.conf`, and of `custom.conf.pavilion` when a stub `hostname` prints `pavilion`; and a stub `gsettings` is given the Dakota file's two lines and never the shared file's lines for those two keys. Without `BOOTSTRAP_NO_RPM_OSTREE` the step list equals today's order, the checklist is today's, the stub `sudo` records no GDM install, and the stub `gsettings` is given exactly the shared file's lines |
| 2 | `bash tests/check-drift-pins.test.sh`, and the same for `initiatives` and `proton` | each exits 0 | each exits 0, with two new cases in `pins`: a `PATH` without `rpm-ostree` prints `skipped: no rpm-ostree`; and the policy leg reads `/etc/opt/chrome/policies/managed/` when a stub Chrome folder exists and Chromium's folder when none does. Two more, there or in a new `check-drift-dakota` file: without `rpm-ostree` the GNOME leg compares the two keys with the Dakota file's values and the `/etc` leg prints no `systemd-remount-fs` line; with it both legs read as today |
| 3 | `grep -c SC2140 scripts/check.sh` | `2` | `0` |
| 4 | `check-drift \| grep -A1 'Layered RPMs'` on a Classic host | `+ exact match` | the same line: Classic is unchanged |
| 5 | `grep -c 'xterm-ghostty' bash/.bashrc` | `0` | `1`, in the `case` that sets `color_prompt`. Ghostty's `TERM` is `xterm-ghostty`, which today's pattern misses, so the prompt would lose its colour |
| 6 | `grep -c -e "'com.mitchellh.ghostty.desktop'" -e 'xdg-terminal-exec bash -lc "phone-check --pause"' bluefin/gnome-settings-dakota.txt`, then `git diff --stat origin/main -- bluefin/gnome-settings.txt` | `No such file or directory`, then nothing | `2`, then nothing. The file holds the shared `favorite-apps` line with Ghostty's id in Ptyxis's place, and keybinding 7's `command` line with that command. The shared file is untouched, so pavilion keeps Ptyxis |
| 7 | `grep -c -x -e 'window-width = 110' -e 'window-height = 24' -e 'font-size = 11' -e 'notify-on-command-finish = never' -e 'theme = light:catppuccin-dynamic-light,dark:catppuccin-dynamic-dark' ghostty/.config/ghostty/config.ghostty`, then `grep -x ghostty bluefin/stow-packages.txt` | `No such file or directory`, then nothing and exit 1 | `5`, then `ghostty`. Every other line is Bluefin's default, as the evidence file's block gives it |
| 8 | `for t in light dark; do grep -o '#[0-9A-Fa-f]\{6\}' ghostty/.config/ghostty/themes/catppuccin-dynamic-$t \| tr a-f A-F \| paste -sd' '; done` | `No such file or directory`, twice | Two lines, each `background`, `foreground`, `cursor-color`, then `palette` 0 to 15. Light: `#EFF1F5 #4C4F69 #4C4F69 #5C5F77 #D20F39 #40A02B #DF8E1D #1E66F5 #EA76CB #179299 #ACB0BE #6C6F85 #D20F39 #40A02B #DF8E1D #1E66F5 #EA76CB #179299 #BCC0CC`. Dark: `#1E1E2E #CDD6F4 #CDD6F4 #45475A #F38BA8 #A6E3A1 #F9E2AF #89B4FA #F5C2E7 #94E2D5 #BAC2DE #585B70 #F38BA8 #A6E3A1 #F9E2AF #89B4FA #F5C2E7 #94E2D5 #A6ADC8` |
| 9 | `grep -c '/var/home/glw907' bluefin/bootstrap.sh`, then `grep -c 'bind mount' bash/.bashrc` | `2`, then `0` | `0`, then `1`. Task 2 removes line 855 with the restore phase, and this task line 527 |
| 10 | `bash scripts/check.sh --plan \| grep -x bootstrap-dakota`, then `bash scripts/gate.sh` | nothing and exit 1, then `gate exit: 0` | `bootstrap-dakota`, then `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer`, since `check-drift` is a
secrets path. Minutes: 85. Time clause: 170. Model: Opus at medium. No outside input.

### Task 4: the home path, the package lists, and the session's setup steps

Name: dakota-idiom
Tier: ask
Files: `claude/.claude/settings.json`, `bin/.local/share/cleanroom/settings.json`, `tests/test_cleanroom*.py`, `kitty/.config/kitty/kitty.conf`, `applications/**/*.desktop`, `bluefin/Brewfile`, `bluefin/flatpaks.txt`, `bluefin/distrobox.txt`, `bluefin/bootstrap.sh`, `bin/.local/bin/kitty-headless-shot`, `tests/dakota-idiom.test.sh`, `tests/bootstrap-dakota.test.sh`, `scripts/check.sh`
Parent: dakota-bootstrap

| Change | What it does |
| --- | --- |
| 1 Permission rules | In `claude/.claude/settings.json`, each of the three allow rules that name `/var/home/glw907` gains a twin line with `/home/glw907`, and each of the three classifier lines names both spellings. Twins, since a Classic session still spells the path `/var/home` |
| 2 The room | In `bin/.local/share/cleanroom/settings.json`, the three lines with one spelling each gain the `/home/glw907` twin: the state folder's `Read` deny rule, its `denyRead` line, and the mise path under `allowRead`. The mise path is the one that matters: the home is denied whole in both spellings, so without the twin a room on Dakota can't read node |
| 3 Launchers and tab title | The four desktop files under `applications/` name `/home/glw907`, which Classic opens too through its `/home` link, and `kitty.conf`'s tab title turns `/var/home/` into `/home/` and then `/home/glw907` into `~`, so the file names one spelling and shortens both |
| 4 Brewfile | Drop `socat`, `ttyd`, `chafa`, `pandoc`, `git-filter-repo`, `gofumpt`, `hugo`, and `bats-core`. Add `brew "zenity" unless File.executable?("/usr/bin/zenity")` and `brew "libsecret" unless File.executable?("/usr/bin/secret-tool")`, the form lines 38 and 41 use, so neither host's drift check sees a new leaf |
| 5 Flatpaks | Add the six IDs done item 5 names to `bluefin/flatpaks.txt`, and reword its header: an app that only one image ships is listed |
| 6 Project links | A `setup` step, `setup_claude_project_links`, on the step list only without `rpm-ostree`, and placed before `setup_syncthing`. For each entry of `~/.claude/projects` named `-var-home-$USER` or `-var-home-$USER-*` it makes a link beside it, named without the leading `-var`, pointing at the entry. It leaves an existing entry of that name alone and prints it. It makes none when `$HOME` starts with `/var/home` |
| 7 The capture box | `kitty-headless-shot setup` creates the box from `registry.fedoraproject.org/fedora-toolbox:45`, and `bluefin/distrobox.txt` says so. Each capture reads `SUPPORT_END` from the box's `/etc/os-release` and prints one warning to standard error when that date has passed. A `setup` step, `setup_term_headless`, listed as row 6's is, runs `kitty-headless-shot setup` when `distrobox list` has no `term-headless` |
| 8 Syncthing's hold | With `BOOTSTRAP_HOLD_SYNCTHING=1`, `setup_syncthing` prints a note and returns 0 |
| 9 The test | `tests/dakota-idiom.test.sh`, with a leg in `scripts/check.sh` that claims `bluefin/bootstrap.sh`, `bluefin/Brewfile`, `bluefin/flatpaks.txt`, and `bin/.local/bin/kitty-headless-shot` |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/dakota-idiom.test.sh` | `No such file or directory` | `dakota-idiom: OK`, on a fixture home and stubs. The link step makes `-home-u-a` pointing at `-var-home-u-a`, leaves a real `-home-u` in place and prints its name, changes nothing on a second run, and makes nothing when the fixture `HOME` is under `/var/home`. With `BOOTSTRAP_NO_RPM_OSTREE=1`, `setup --steps` lists `setup_claude_project_links` and `setup_term_headless` ahead of `setup_syncthing`, and without it lists neither. `setup_term_headless` calls `kitty-headless-shot setup` when a stub `distrobox list` lacks the box and not when it has it. With `BOOTSTRAP_HOLD_SYNCTHING=1` a stub `brew` gets no `services start`. A capture on a stub `distrobox` whose box reports `SUPPORT_END=2020-01-01` prints one warning to standard error, and none for a date ahead or a missing line |
| 2 | `grep -c '[^r]/home/glw907' claude/.claude/settings.json`, then the same on `bin/.local/share/cleanroom/settings.json` | `0`, then `2` | `6`, then `5`. `grep -c '/var/home/glw907'` on each still prints `6` and `5`, and the gate's pytest leg asserts the three twins |
| 3 | `git grep -l '/var/home/glw907' -- applications kitty` | five files | nothing, exit 1 |
| 4 | `grep -c -e '^brew "socat"' -e '^brew "ttyd"' -e '^brew "chafa"' -e '^brew "pandoc"' -e '^brew "git-filter-repo"' -e '^brew "gofumpt"' -e '^brew "hugo"' -e '^brew "bats-core"' bluefin/Brewfile`, then `grep -c -e '^brew "zenity" unless File.executable' -e '^brew "libsecret" unless File.executable' bluefin/Brewfile` | `8`, then `0` | `0`, then `2` |
| 5 | `grep -c -x -e com.github.tchx84.Flatseal -e io.github.flattool.Warehouse -e io.gitlab.adhami3310.Impression -e it.mijorus.smile -e org.gnome.SimpleScan -e page.tesk.Refine bluefin/flatpaks.txt` | `0` | `6` |
| 6 | `grep -c 'fedora-toolbox:45' bluefin/distrobox.txt bin/.local/bin/kitty-headless-shot`, then `grep -c SUPPORT_END bin/.local/bin/kitty-headless-shot` | `0` and `0`, then `0` | `1` and `1`, then at least `1` |
| 7 | `bash scripts/check.sh --plan \| grep -x dakota-idiom`, then `CHECK_CHANGED_FILES=bluefin/bootstrap.sh bash scripts/check.sh --changed --plan \| grep -x dakota-idiom`, then `bash scripts/gate.sh` | nothing and exit 1, twice, then `gate exit: 0` | `dakota-idiom`, twice, then `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for the permission rules and
the room's lines. Minutes: 75. Time clause: 150. Model: Opus at medium. No outside input.

### Task 5: the move card, the log, and the laptop probe

Name: move-runbook
Tier: ask
Files: `bluefin/DAKOTA-MOVE.md`, `bluefin/dakota-move-log.md`, `bluefin/probe-laptop.sh`, `bluefin/README.md`
Parent: dakota-bootstrap

1. Write `DAKOTA-MOVE.md` from this spec's three tables (the key's path, the gates, the move), under the same
   three headings, with each command in full and a line saying whose step it is. A fourth heading,
   `## Start prompt`, holds the text Geoff pastes at key path step 5, as done item 4 gives it.
2. Write `dakota-move-log.md` with one empty table: step, what happened, miss, fix, runbook change.
3. Write `probe-laptop.sh`, whose every write goes to `REPORT_DIR`, a folder on `PROBE`. It records
   `command -v` for `zenity`, `secret-tool`, `rpm2cpio`, `cpio`, `bsdtar`, `git`, `jq`, `gh`, `ghostty`, and
   `rpm-ostree`; `/etc/os-release`; `sysctl user.max_user_namespaces`; `findmnt -T` for `/opt` and `/etc/opt`,
   and where they and `/home` resolve; the Secret Service's bus name; `mokutil --sb-state`; the Wi-Fi and
   touchpad devices; `xdg-terminal-exec --print-id`; `sudo --version`; `swapon --show`; `getenforce` and
   `aa-status --enabled` where each exists; a listing of `/usr/share/flatpak/preinstall.d`; and `findmnt -T`
   and a listing of `DRIVE_DIR`.
4. Link the card from `README.md`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `awk '/^## The key.s path/{f=1;next} /^## /{f=0} f&&/^. 1?[0-9] . /{n++} END{print n+0}' bluefin/DAKOTA-MOVE.md` | `No such file or directory` | `15`: the key's path, step for step, counted in that section only. The same command prints `15` on this spec. Step 13's row gives one route for each of the three app sign-ins, with its commands in full and its fallback to sitting two. A secret's format comes from the app's source, never from an old keyring entry, and the card names no person and no mail domain |
| 2 | `bash -n bluefin/probe-laptop.sh && shellcheck bluefin/probe-laptop.sh; echo $?` | `No such file or directory` | `0` |
| 3 | `grep -e sudo -e 'rm ' -e 'install ' -e 'tee ' -e 'mv ' -e 'mkdir ' -e 'chmod ' -e '>' bluefin/probe-laptop.sh \| grep -v -c -e REPORT_DIR -e /dev/null -e '>&2'` | `No such file or directory`, then `0` | `0`, with the file present: every line that writes names `REPORT_DIR`, and a message to standard error is the one exception |
| 4 | `grep -c -x '## Start prompt' bluefin/DAKOTA-MOVE.md`, then `for s in 'claude --resume dakota-move --chrome' SUDO_ASKPASS PROTON_PASS_SESSION_DIR github.com/glw907/workstation; do grep -c -F -e "$s" bluefin/DAKOTA-MOVE.md; done` | `No such file or directory`, five times | `1`, then four counts, each at least `1`. The prompt names the repo's URL, key path steps 6 to 15 by number, both sittings with every item of each, the rules that Claude runs no `pass-cli` command and reads no window it opens for Geoff and no session folder it makes for one, that a credential it reads through `claude-pass` goes to a pipe or a `/dev/shm` file it then removes and never to the screen, an argument, or the log, that a step which raises a prompt mid-run is logged and kept for sitting two, `SUDO_ASKPASS`, step 6's `ghostty -e env` line with a fresh session folder for each window, the two token checks and Geoff's `pass-cli logout` that end sitting one, the log, and the resume command |
| 5 | `bash scripts/gate.sh` | `gate exit: 0` | the same |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for the sign-in lines.
Minutes: 60. Time clause: 120. Model: Opus at medium. Ask by choice: Geoff follows this card with his
credentials. No outside input.

### Task 6: the runbooks, rewritten from the log

Name: runbook-rewrite
Tier: ask
Files: `bluefin/README.md`, `bluefin/SECOND-WORKSTATION.md`, `bluefin/DAKOTA-MOVE.md`, `bluefin/dakota-move-log.md`, `bluefin/*.txt`, `claude/.claude/CLAUDE.md`, `claude/.claude/docs/**`, `claude/.claude/skills/google-sheets/SKILL.md`, `secrets/proton-grants.tsv`, `docs/STATUS.md`, `BACKLOG.md`
Parent: move-runbook

It starts only after gate 5, on Dakota.

1. Commit the filled log.
2. Rewrite `DAKOTA-MOVE.md` and `README.md`'s quick card so each logged miss has its fix in the step where it
   happened. The card becomes the runbook pavilion's spec starts from, with roles swapped: the laptop
   verifies and keeps pavilion's archive, and pavilion restores from it (Geoff, 2026-12-15: "we can use the same
   process in reverse when I upgrade the pavillion").
3. Make the Machine Environment lines of `CLAUDE.md` and the docs the evidence file lists true for a Dakota
   laptop and a Classic desktop.
4. Bring `bluefin/flatpaks.txt` in line with what the log shows installed.
5. In `secrets/proton-grants.tsv`, rename the laptop's rows to `thinkpad-x1-claude` and `thinkpad-x1-scripts`,
   and set the Claude rows' expiry to the log's date from key path step 10.
6. Mark `etc-drift.md`'s zram and oomd-module steps as Classic's, and file the Android udev question in
   `BACKLOG.md`.
7. Close #109, and update `docs/STATUS.md`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -o '^. [1-9] ' bluefin/dakota-move-log.md \| sort -u \| wc -l` | `No such file or directory`, then `0` | `9`: at least one row for each of the move's nine steps, counted by distinct step number, so the header and the separator row don't count. The log's first column holds the move step alone, and a key path step's number goes in the row's text. Step 9 comes 30 days later, and its row says so |
| 2 | The reviewer reads each log row with a runbook change against `DAKOTA-MOVE.md` | not run | Each has its line |
| 3 | `check-drift` on thinkpad-x1 | On Classic, 2026-12-16: exit 1, nine `x grant extra` lines and one Brewfile line for a `mise` update | No `x` line, the Proton leg included, and no `!` line outside repo state |
| 4 | `grep -c -E 'thinkpad-x1[^.]*Dakota' claude/.claude/CLAUDE.md`, then `grep -c -E 'pavilion[^.]*Classic' claude/.claude/CLAUDE.md` | `0`, then `0` | `1`, then `1`: the Machine Environment line names each host's image |
| 5 | `awk -F'\t' '$1~/^thinkpad-x1-/{n[$1" "$3]++} END{for(k in n)print n[k],k}' secrets/proton-grants.tsv`, then `grep -c -e '^thinkpad-claude' -e '^thinkpad-scripts' secrets/proton-grants.tsv` | nothing, then `10` | `9 thinkpad-x1-claude editor` and `1 thinkpad-x1-scripts viewer`, in either order, then `0`. The nine are the five technical vaults and the four personal ones, and no row names `Proton recovery` |
| 6 | `bash scripts/gate.sh` | `gate exit: 0` | the same |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for the grants rows. Minutes:
75. Time clause: 150. Model: Opus at medium. Outside input: the filled log.

## Calls Claude made

| Call | Why |
| --- | --- |
| The helpers keep their names | A rename would leave dead links on pavilion; its spec renames them when Chromium leaves both hosts |
| `dev-browser` is apart from `chromium-launch` | Playwright never gains the NVIDIA flag |
| The download is trusted by TLS | `update-widevine` trusts it the same way today |
| A room gets the browser's own path, not `dev-browser` | Its sandbox can't read the real home, where the script lives |
| New agents carry the host's name, and an old agent is deleted, never renewed in place | The name ends the grant map's mismatch, and a delete leaves no token of unknown reach |
| The disk's recovery key sits in vault `Proton recovery` and is proven against the disk | No agent ever reads it |
| The paper copy is typed once on pavilion, into a file in memory | It is proven to match before the wipe, not after |
| Claude Code is installed first and drives the rebuild | Geoff, 2026-12-15: "My general goal would be to install claude code on the new machine and have it drive the rebuild." |
| Every sign-in of Geoff's sits in one of two sittings | Geoff, 2026-12-15: "My goal is also to get authentication for everthing out of the way cleanly and quickly so claude can handle the rest of the install with minimal input." Outside them fall only the installer, the restart, gate 5's update, and the deletes 30 days on |
| The laptop's move is pavilion's rehearsal, and a Dakota-only change is gated on the OS | Geoff, 2026-12-15: "My goal is to use this laptop to test the process, and then get the some done on pavillion, with the same 'idiomatic dakota' setup." |
| The Flatpak roster and the quiet desktop carry over, and an idiomatic change goes in only where daily use wouldn't notice it | Geoff, 2026-12-15: "I'll want the same roster of flatpack app, probably most of the brew installs, and the same quiet desktop." And: "When I'm done, it should feel like the same workstation, or at least something very close to it." |
| Eight formulas leave the Brewfile, and nothing is deleted from the laptop before the backup | Geoff, 2026-12-15: "We can remove unused or unnessary brew installs." Asked about these eight by name, he said "yes". The evidence file holds the search behind each |
| Sync stays on between the hosts until pavilion moves | Geoff, 2026-12-15: "They can stay in sync. I was mostly used worried about settings friction between the two different versions of bluefin." |
| Pavilion's drift check is proven at move step 4, not after each merge | Task 4's merge leaves the eight formulas installed there until that step's `brew uninstall` |
| `git`, `jq`, `rsync`, `syncthing`, and `tmux` stay in the Brewfile | Dakota ships them, and Classic doesn't ship them all; pavilion's spec drops them. Gate 4 proves one Syncthing runs |
| The session installs `stow`, `gh`, `proton-pass-cli`, and `age` by name before sitting one | Sitting one needs all four, and the full Brewfile waits for setup |
| The restore runs before setup, and setup runs once | Setup's last steps need the restored folders: the project links, and Syncthing's identity. Restored links into `~/.dotfiles` already point where `stow` would put them |
| Of `.config/gh`, only `config.yml` is restored | Sitting one makes a fresh sign-in, which `hosts.yml` records, and a restored copy would overwrite it. The token itself sits in the keyring |
| Setup still tolerates a missing `gh` login | It costs nothing, and pavilion's move may order things differently |
| One session, named `dakota-move`, resumed once after the restart | The restart is needed anyway for the keyring check, and setup's new settings load at that resume. The log carries state if the resume fails |
| Claude opens a plain shell for Geoff, not `ghostty -e pass-cli` | The window stays open for all of sitting one, and the stock session has no hook that keeps `pass-cli` from Claude, so the rule is in the prompt |
| The `gh` code is typed on pavilion | The laptop's browsers aren't set up until setup has run |
| Permission rules carry both spellings | A Classic session spells the home `/var/home/glw907`, and the rules match text |
| Pavilion's three units, its sudoers drop, and its Samba file keep `/var/home/glw907` | They are installed under `/etc` on pavilion alone, and a change would show as drift there until a `sudo` reinstall. Pavilion's spec changes them |
| The project links come from a setup step, and no line joins the ignore file | Setup is safe to run again, and the file's `*` already skips a top-level link. A project first opened on pavilion after the move gets its link at the next `setup`; task 6 records that for pavilion's spec |
| No code skips the zram drop or the oomd module on Dakota | Neither `bootstrap.sh` nor `check-drift` installs or checks either; they are hand steps in `etc-drift.md`, which task 6 marks as Classic's |
| `check-drift`'s Flatpak leg is unchanged | Dakota carries the same stock-list file, from `projectbluefin/common` |
| Six tasks, not five | Task 3 already holds twelve changes at 85 minutes, and a task past 90 is split |
| #70's fix is task 3's change 6, not a task of its own before it | The house rule asks for a task that changes no behavior first. The exclusion covers one quoting finding on one line, so the fix restructures nothing, and a seventh task would be a one-line pull request |
| #165 stays open | Task 6's `claude/.claude/docs/**` matches its On touch path, `secrets.md`. The item changes how every command reads the secrets file, which is no part of a move |
| Syncthing's start rests on four counts Geoff reads out at sitting one | Nobody is there to judge a gap at step 13, so the rule is one the session can apply alone, and anything outside it waits for sitting two |
| `upload` writes a `latest` object | The repo's scripts fetch an R2 object by name and list nothing, and pavilion must find the laptop's dated folder |
| Pavilion's `term-headless` box isn't rebuilt here | The new warning says when its Fedora is past support |
| The Android udev drop is installed as today | Geoff's list files it as a backlog question, not a change |
| `household-it`'s second checkout and `puppy` leave the restore | The first is a stale worktree whose branch is gone from `origin`; the second holds one notes file, moved to `~/Documents` |
| From `create` on, the laptop is frozen, with Zen and Syncthing stopped until the wipe, and `create` refuses any Claude session, not only a second one | The archive is then the laptop's last state. The step 5 session's own files under `~/.claude` are the one exception, since that session must run after `create` |
| Pavilion's file counts must be no lower after the first scan, not unchanged | Pavilion's own sessions add files while the laptop is down |
| One `age` stream is cut into chunks, so only each archive's first chunk carries the header | The October handoff did the same, and the test also searches every uploaded file for a planted marker |
| Authenticator is checked by live codes on both hosts, not names, and pavilion's Proton code by a real sign-in | A matching name can hold a different secret |
| The export is saved under `~/Documents` until gate 3a's Authenticator row passes, then Geoff deletes it there and Syncthing removes pavilion's copy | That folder syncs to pavilion and is on the restore list. Its password lives only in Geoff's head, so the file has no use once both Authenticators hold every entry |
| The export goes to pavilion by import, not by typing each secret in again | One file moves every entry, and gate 2 still compares every code |
| Today's palette is carried as two theme files, not Ghostty's stock Catppuccin | The stock Latte and Mocha differ from today's in four colours, the bright set, and the cursor |
| The font is carried by size only | Ghostty's built-in font is JetBrains Mono, today's system monospace, and its default size is 12 where today's is 11 |
| Ghostty's finished-command notice is off | Bluefin's default turns it on, and the calm-desktop rule turns a new app's interruptions off at install |
| Dakota's two settings sit in their own file, and the shared lines don't change | Pavilion, on Classic, keeps Ptyxis |
| The terminal's settings are in task 3 | No task owned `gnome-settings.txt`, and task 3 already changes both of its readers, `setup_gnome_settings` and `check-drift` |
| `claude-as chain --tab`, `claude-kill`'s tab rule, and the 18 GB tab cap aren't ported to Ghostty here | All three key on Ptyxis and none stops the move; gate 4 logs what each does, and task 6 or pavilion's spec fixes them from that |
| Classic's `systemd-remount-fs` mask stays on Classic | It answers a boot failure of that image; gate 3 shows whether Dakota has it |
| The drive holds what R2 holds and isn't formatted here | Only encrypted files leave the laptop, and the drive is Geoff's |
| Chrome is proven by its brand list and `--version` | The plain user agent reads the same in Chromium |
| `~/.claude` returns as history, memory, and local settings | The sign-in and plugins are made fresh |
| Geoff runs the backup | It needs `sudo` and reads Zen's profile |
| No `chrome-devtools` check at gate 4 | The manifest holds no such server, so the gate checks Playwright and claude-in-chrome |
| Gate 5 is the next ordinary update, shown by a new image digest | The image switch at first boot comes before gate 3 |
| Claude's agents hold nine vaults, and Claude makes the three app sign-ins | Geoff's ruling of 2026-12-16, which reverses the earlier call that left them to sitting two: "My plan is to give claude full access to Proton Pass for this. Let's set that up now." "I'd like to have claude have full access, because I'd like to do some vault cleanup as well." "It should keep them for good." `Proton recovery` stays closed to every agent |
| Fastmail's app is left out | Settled: `flatpak list --app` shows it isn't installed on the laptop, only its old data folder is left, and nothing installs it |
| Four edits made outside the tasks land with this spec | The session Geoff talks to made them on 2026-12-16, when he opened the four personal vaults to `thinkpad-claude`: four rows in `secrets/proton-grants.tsv`, the Readers column and the sentence after the table in the `proton-pass` skill, and a comment each in `bin/.local/bin/check-drift` and `bin/.local/bin/claude-pass`. No task undoes them: task 3 changes `check-drift`'s code, and task 6 renames the map's rows |
| The grant map's rows are renamed in task 6, after the old agents are deleted, and no longer in task 3 | The map uses Proton's names, and the old agents live until key path step 15. Gate 3 still checks the nine new grants, against a renamed temporary copy through `PASS_GRANTS`, which `check-drift` already reads for its tests |
| Task 5's builder picks each app's sign-in route, and the task gains a security reviewer, 15 minutes, and Opus | A command that carries a credential is written and reviewed before the wipe, not improvised by an unattended session. The move session falls back to sitting two on any miss |
| sportsyou gets a driven browser on its own profile folder, not Claude in Chrome | The `sportsyou` script starts its window with `--user-data-dir` and `--disable-extensions-except`, so the Claude extension in `Default` never loads there, and it isn't in Chrome at all until key path step 15 |
| The disk's recovery key goes in `Proton recovery` | Geoff, 2026-12-16, asked whether it should go there, where no agent reads, or stay in `Private`, which Claude's agents now open: "yes" |
| Each sitting's Proton session lives in its own folder under `/dev/shm` and ends with Geoff's logout | `ws-pass-key` does the same for its own sign-in. A full-account session in the default folder would outlast the sitting, through steps Claude runs alone |
| Sitting one ends by fetching the key and listing one vault | The keyring checks pass on a mis-pasted token, which would first fail at the unattended restore |
| Pavilion's kept copy reaches the laptop by a push over SSH, not by its Samba share | The laptop holds no SSH key until the restore. Pavilion's one share is the music inbox, and `fresh-tracks` imports what lands there |
| The R2 branch gets Node from `mise exec node@lts`, not from a first setup run | The restore then comes before setup on every branch, and step 13 runs once, unchanged |
