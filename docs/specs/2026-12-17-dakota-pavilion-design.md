# pavilion moves to Bluefin Dakota by a move kit, and the music stack goes

Status: approved 2026-12-18 (Geoff: "approved", taking both questions as drafted)

Evidence: `../research/2026-12-17-dakota-pavilion.md`. Brief: `../plans/2026-12-17-dakota-pavilion-spec-brief.md`.

Nine tasks move pavilion, the HP desktop, from Bluefin Classic to Dakota, in three chain starts. The first
lands now: a script that writes the HP boot arguments into a boot entry, and the checks for a test boot from
the installer stick. Almost everything else waits on that boot's result, which this spec carries as pending,
because Geoff asked for the write-up before the boot ran. A move kit then builds what the wipe needs: a pruning
survey, a verified archive, renewed Proton agent tokens, and a passphrase-locked bundle on the stick. After the
install, one command opens the bundle and starts Claude Code, which drives the rebuild over Remote Control. The
music stack leaves the workstation, and the last task removes what only Classic used.

## Questions for Geoff

Two, each drafted on a default, so approval takes them as written.

1. Disk unlock. You chose TPM before its caveat was corrected. With Secure Boot off, Dakota's installer binds
   the TPM slot to no PCR, so the disk unlocks for anything that boots on this board. TPM then protects a disk
   taken out of the machine, and nothing more. Turning Secure Boot on later lets Dakota's own unit bind PCR 7.
   Drafted on TPM with Secure Boot off, as record 0011 says.
2. The recovery key. Drafted: at first boot a script enrolls a new key and writes it to the `Infrastructure`
   vault, which Claude's agent can read, gate 3 tests it as read back from there, and the installer's own key
   slot is then removed. The laptop's key sits in a vault no agent opens. Keeping pavilion's there costs two
   more owner steps: typing the installer's key from its last page into Proton Pass on the laptop, and testing
   it on pavilion.

## Intent

Geoff, 2026-12-17: "My goal is to learn from the thinkpad migration to make the experience much smoother." And:
"The goal is minimal work on the part of the user, with claude code driving the pavilion setup after it's been
wiped." His standing asks are a move that is "minimally disruptive, and won't leave behind a bunch of cruft",
that "all the work done to make bluefin work on this HP hardware is preserved", and a "good gaming experience".
The evidence file holds the rest of his words and his nine decisions.

The goal is pavilion on Dakota's gaming image, passing gates 1 to 7, with Geoff doing the 20 numbered owner
steps and nothing more. Out: a BIOS flash, a derived image, Secure Boot, new monitoring, renaming the
`chromium-*` helpers, the music bucket and its tokens (dubplate's), and any change to dubplate. The work has
failed, even if pavilion runs, when Geoff does more than the counted steps, when pavilion crashes at boot after
an update, when music, Samba, or another dropped piece comes back, or when a secret is left on the stick or in
the repo.

## Approaches considered

1. Patch the laptop's card with the roles swapped. It is the plainest, and Geoff passed it over: "far too
   many steps".
2. A move kit: one script on the old system builds everything the wipe needs, and one command on the new
   system starts the rebuild. Picked, by Geoff's decision 3.
3. A derived image with the HP arguments in a `kargs.d` drop-in. The arguments would be permanent, at the price
   of an image pipeline for one machine, which the design-scale rule excludes.

Four records are proposed in the evidence file, and task 1 writes them.

| Record | Decision |
| --- | --- |
| 0009 | A move's credentials ride the installer stick in one passphrase-locked bundle: a dated exception to the rule that no secret sits outside the stores. It supersedes five passages of records 0007 and 0008, which the evidence file lists |
| 0010 | Pavilion's boot arguments come from a script in the repo, never from an image |
| 0011 | Pavilion's disk unlocks by TPM, with Secure Boot off, and the record says what that leaves unprotected |
| 0012 | Music leaves the workstation when dubplate goes live |

## When it goes wrong

| Limit | Value |
| --- | --- |
| Owner steps | 20, numbered below. Outside the count: approving a pull request, the yes to each of the three chain starts, and the disk passphrase the laptop takes at every boot, so the two tests ride restarts Geoff makes anyway. Two branches add counted steps: a token the kit can't capture adds one paste into a dialog, and question 2's other answer adds two |
| Spend | Nine build sessions and about sixteen reviewer reads, none needing Fable. No measured share per task exists; the week stood at 70 percent for all models and 32 for Fable on 2026-12-17, and resets 2026-12-18 |
| The risk with no fallback | Pavilion's firmware may not load Dakota's 163-character boot path. bootc #2585 reports that hang on an HP G10, and nobody has tried pavilion's board. Gate 1 tests it before anything is erased. If it fails, pavilion stays on Classic, starts B and C don't open, and the question left for Geoff is a board from another maker: the fault sits in HP's ACPI tables, so such a board wouldn't carry it. A BIOS flash is no part of this plan: nothing says a newer BIOS fixes the fault, and a flash can't be undone |
| The restart story | Unrehearsed. If the rehearsal fails, no fallback is designed: start B doesn't open, and the fix is a change to this spec |
| Secrets outside the stores | The bundle and one password file, from the sitting to gate 7 |
| Classic pavilion's drift | From `pavilion-etc`'s merge to the wipe, its `check-drift` shows three units and the sudoers file as changed in the repo. Nothing installs them on Classic. From gate 2 its music pieces have no source in the repo, and nothing needs them by then. From the sitting its keyring holds the renewed tokens, so its agents keep working |

| Failure | What happens |
| --- | --- |
| A boot entry lacks the argument string, after an update, a switch, or a rollback | The string is one constant, so that entry lacks the panic pair too. About 7 such boots in 10 stall, and a stalled boot doesn't restart: Geoff power-cycles and picks the older entry at the boot menu, an `X` row. The session runs `hp-fix.sh staged` before every restart it makes, so the case shouldn't arise. If `T-marker` reads `fail`, task 6's unit covers the restarts nobody planned |
| An oops with the string present | `oops=panic panic=10` restarts pavilion after 10 seconds, on the same entry. A loop means the fix failed on that kernel: Geoff picks the rollback entry, an `X` row. At the test boot a loop leaves no `summary.txt`, so gate 1 fails |
| Geoff restarts before `hp-fix: safe to restart` prints | The internal ESP may still default to the copied live entry. He boots the stick and runs step 9 again with `--now`: an `X` row |
| The stick's installer lacks the finish marker | `installed` times out and names `installed --now`, which Geoff runs at the installer's last page: an `X` row |
| TPM unlock fails at first boot | The disk holds nothing yet. Install again |
| `disk-key.sh enroll` fails | Geoff runs `sudo systemd-cryptenroll --unlock-tpm2-device=auto --recovery-key DEVICE` in his own terminal and saves the key in Proton Pass: an `X` row. The installer's slot stays until a key is proven. If the TPM can't unlock the volume for that either, the disk holds nothing yet: install again, and keep the installer's key that time |
| Crash lines on the gaming kernel, or a boot that fell back | `bootc rollback`, `hp-fix.sh staged`, restart. `G5` reads `fail` and the move goes on: pavilion stays on `dakota-nvidia`, and Steam stays a Flatpak |
| The session dies | The autostart entry brings it back at the next login. Otherwise Geoff starts Claude in `~/.dotfiles` and says "continue the move"; `~/move/steps.md` holds each finished step |
| The stick is lost between the sitting and the install | It holds a passphrase-locked file. A new stick takes `hp-fix.sh stick` and the test boot again, then `move-kit.sh sitting --again`, which renews both tokens, so the lost bundle's are dead. The repeated owner steps are `X` rows |
| The install is called off after the sitting | Nothing is lost: `sitting` stored the renewed tokens in Classic pavilion's keyring. A later move runs `move-kit.sh sitting --again` |
| The archive fails `verify` | No marker is written, so `sitting` refuses before it renews a token or writes a bundle, and nothing is erased. `move-kit.sh archive` runs again, which voids any older marker |
| `pass-cli` on pavilion lacks `agent renew`, or a token can't be captured | Without `renew`, `sitting` stops before the bundle and deletes nothing; the laptop's way (delete, create, grant) is taken only on Geoff's word. With an uncaptured token, `sitting` renews with `--output human` and Geoff pastes it into a dialog: one counted step |
| Setup would rebuild the music pieces | Gate 2 passes only once `origin/main` holds `music-retire`'s merge, and `start.sh` clones `main` after that. The restore list holds no `.dotfiles` line, so the restore leaves that clone alone, and gate 6 reads that no music unit exists |
| No update is staged at gate 7 | The restart and the SSH check still run, `G7` stays empty, and start C waits. The laptop's session runs the SSH check again after pavilion's next update restart |

## Mechanisms

| Mechanism | Label | Rests on |
| --- | --- | --- |
| The argument string appended to a boot entry's `options` line on the ESP | Read from source | bootc 1.17.6 builds a staged entry's options from the booted entry's line on disk (`write_type1_entries`), and Dakota #2150 says an edited entry "persists across `bootc upgrade`". Dakota #1310, still open, says no such path is safe. Unproven here until `T-marker` |
| A staged entry sits in `loader/entries.staged/` until `bootc-finalize-staged.service` swaps the folders at shutdown | Read from source | bootc 1.17.6, `boot.rs` and `finalize.rs`. `staged` edits both folders |
| `bootc loader-entries set-options-for-source` | Documented | Its `--help` in bootc 1.17.6. bootc #2161 says composefs support is open, so `hp-fix.sh` tries it and falls back to the edit |
| The installed entry inherits the live boot's arguments, and the new ESP is a copy of the stick's | Read from source | Dakota's installer on the `testing` branch. The stick's build may differ, so `installed` verifies, fixes, and removes the copied live entry |
| `installed` waits for the installer's `/etc/dakota-live-cleanup-pending` | Read from source | The same file. `--now` is the fallback |
| Both blacklist forms, with `oops=panic panic=10` | Assembled | Classic's fix in `SECOND-WORKSTATION.md`: one form covers a driver built as a module, the other a driver built in. The kernel's parameter doc gives the panic pair. `panic_on_oops` is a sysctl, whose `sysctl.` command-line form is set only just before init, after the point where pavilion crashes |
| The ESP found by its GPT type, mounted privately | Assembled | `lsblk -o PARTTYPE`. `bootctl -p` finds no ESP on Dakota, and `bootctl set-default` writes firmware variables. Proven only under `sudo` |
| A second, HP entry on the stick, made the default in the stick's own `loader.conf` | Assembled | The 2026-12-14 stick had one; `old/dakota-live.conf.orig` shows the entry's form |
| `age --passphrase` bundle | Documented | `age --help` |
| The password file, an autostart entry, and `oo7-daemon --login` | Assembled | `oo7-daemon --help`: "Read a password from stdin, and use it to unlock the login keyring." Unrehearsed under auto-login |
| Keyring readiness read from the default collection's `Locked` property | Assembled | The `busctl` call prints `b false` on the laptop |
| `sudo` through `/dev/shm/claude-sudo-$UID` | Read from source | `claude-askpass` prints that file |
| `claude --remote-control`, `--resume`, `--disallowedTools` | Documented | `claude --help` |
| Pavilion's steps file, read by the laptop's session over SSH | Assembled | Dakota's image has `sshd`, off until `start.sh` enables it. Unproven until the first read, and no gate waits on it |
| `bootc switch` to `ghcr.io/projectbluefin/dakota-nvidia-gaming:<stream>`, and `bootc rollback` | Read from source | Dakota's `system.just` builds that reference and runs `sudo bootc switch` |
| `pass-cli agent renew` keeps an agent's grants and prints the new token as JSON | Documented | pass-cli's docs page. A hook denies Claude `pass-cli`, so its `--help` is unread |
| With Secure Boot off the TPM slot binds no PCR, and a unit binds PCR 7 once Secure Boot is on | Read from source | Dakota's installer |
| Recovery key by `systemd-cryptenroll --unlock-tpm2-device=auto --recovery-key`, piped to `claude-pass` | Assembled | Both flags are in `--help`. Unproven |
| The installer's key slot removed by `--wipe-slot=password` | Assembled | `--help`, and the installer's source, which puts its key in a password slot. Unproven |
| A memory cap on Ghostty's tab scopes by a prefix drop-in | Assembled | The Ptyxis drop-in works this way. Unproven for Ghostty's scope name |
| `ghostty +new-tab` from a command line | Assembled | Each call in a live run opened a surface. Its arguments are unread, and task 3's builder reads them in Ghostty's docs |
| R2 lifecycle rule on a prefix | Documented | `wrangler r2 bucket lifecycle add --help`: `[name] [prefix]`, `--expire-days` |
| The stick wiped by `blkdiscard`, then zeros, read back with `cmp` | Assembled | `blkdiscard --help` |
| Archive, verify, and restore | Read from source | `bluefin/home-archive.sh`; the laptop's move ran all three |

## Assumptions

Least proven first. Each row is a pending fact, and its last column names what waits.

| Assumption | Settled by | Waits on it |
| --- | --- | --- |
| Pavilion's firmware loads the 163-character boot path | Gate 1: the live session starts | Starts B and C |
| The argument string stops the crash on Dakota's kernel | Gate 1: the probe's verdict | Starts B and C |
| The installer sees the SSD as a plain disk | Gate 1: the probe's disk lines | Starts B and C |
| The stick's installer writes the finish marker and the reseal unit the `testing` source shows | Gate 1's probe, which greps the live installer for both | `installed`'s wait; `--now` otherwise |
| The ISO file the stick was written from is still on the laptop | Move step 2. If it is gone, the session downloads the ISO and writes the stick again before `stick` | Gate 1 |
| The NVIDIA driver loads | Gate 1 records it; the live session may run a basic driver, so gate 3 decides | Gate 5 |
| A restart needs nobody: the keyring opens, `sudo` works, the session returns | The rehearsal's `T-restart` row, on the laptop, which already logs in automatically once its disk has Geoff's passphrase. Gate 4 is the first run with a TPM unlock | Start B |
| A session started with `--remote-control` is listed with no further step | The same row | Owner step 14, which falls away if so |
| An edited entry's arguments carry to the staged entry, and `staged` finds that entry by its digest | `T-marker`, from the laptop's next update, or from gate 7's own `staged` line if pavilion's comes first | Task 6's unit, built only on `fail` |
| `pass-cli` on pavilion has `agent renew`, with a `token` field in its JSON | The sitting's first call | The bundle |
| A TPM unlock leaves no "falling back" line in the journal | Gate 3 | Nothing; reaching the login screen is the proof |
| Dakota ships Avahi, and what its firewall zone is | Gate 1's probe | Task 6 |
| `ghostty +new-tab` takes a folder and a command, and the drop-in reaches its scopes | Task 3's builder, from Ghostty's docs, the cap check, and start C | Start C's tab |
| The gaming kernel boots clean, and where native Steam keeps its library | Gate 5, and `libraryfolders.vdf` | `solasta-mods.sh place` |
| The recovery-key script works | Gate 3 | The installer slot's removal |
| The R2 bucket carries no lock rule that blocks expiry | Task 7's builder reads the bucket's rules | Gate 7's lifecycle line |
| dubplate is live on orpheus, and its launch spec names how the library got there | Geoff's start, at owner step 3, and gate 2's checks | Gate 2 |

Dakota's facts are read again on move day: the issue states in the evidence file, and whether the stick's ISO
is still the one gate 1 tested.

## Files and searches

`git grep -il`, 2026-12-17. The evidence file lists every live hit with its task or the reason it stays.

| Pattern | Files | Live |
| --- | --- | --- |
| `fresh-tracks` | 14 | 8 |
| `samba\|smb.conf\|smbd` | 11 | 6 |
| `beets` | 23 | 16 |
| `navidrome` | 17 | 13 |
| `music-backup` | 8 | 6 |
| `Music` | 41 | 29 |
| Task 8's search, done item 5 | not counted | 34 |
| `chromium` | 79 | 48 |
| `ptyxis` | 51 | 29 |
| `has_rpm_ostree`, lines | 19 | 19 |

## Start conditions

Work from `origin/main`. Two sessions were live in this checkout on 2026-12-17, one of them named "Home
directory cleanup", and pull request 342 changes how a chain merges; a builder runs `claude-worktree-busy`
first. Every task touches `bluefin/**` or another Ask-only path, so every task is Ask. Tasks build on either
host and run no `sudo`, and a done item is one the builder can run before the merge. Every check that needs a
merge, a host, or `sudo` sits in the gates and the move's steps: the session Geoff is talking to runs those,
writes the log's rows, and lands them by "Direct changes". On thinkpad-x1 the gate exits 1 today, on the
`claude-refs` leg alone, and task 1 mends it. A fix the repo needs mid-move lands as a direct change when it
qualifies, and otherwise joins task 9. In this file's tables, `\|` inside a command is a plain `|`.

Three denial classes apply to builders: running a probe script from a scratch folder, editing the live
`~/.claude/settings.json`, and committing `CLAUDE.md` on `main`. No builder runs `ghostty +new-tab --help` or
`ghostty +new-window --help`: each opens a surface.

The laptop spec's task 6 hasn't run, and it shares `claude/.claude/docs/**`, `CLAUDE.md`,
`secrets/proton-grants.tsv`, and `BACKLOG.md` with tasks here. `hp-fix` merges first: it changes two of that
task's lines, so that task leaves the card alone, and it mends the gate, which that task's last done item reads
as `gate exit: 0`. That task should merge before the wipe, because its fourth done item wants a line that calls
pavilion Classic. After the wipe that item is void, and `classic-retire` covers the same docs.

## The owner's steps

| # | When | What Geoff does |
| --- | --- | --- |
| 1 | Test boot | Carries the stick to pavilion and boots from it |
| 2 | Test boot | In the live session, runs `sudo bash /run/media/*/PROBE/probe-pavilion.sh`, restarts into Classic, and leaves the stick in |
| 3 | Opening sitting, once dubplate is live | Starts Claude Code with `--remote-control` on both hosts |
| 4 | Opening sitting | Answers the pruning list in one message. The archive then runs with nobody needed |
| 5 | Opening sitting, his own terminal | Runs `bash ~/.dotfiles/bluefin/move-kit.sh sitting` and signs in to Proton, which renews the two agents' tokens |
| 6 | Same command | Types his account password into the dialog |
| 7 | Same command | Chooses the bundle's passphrase and types it twice at `age`'s prompt |
| 8 | Install day | Boots pavilion from the stick |
| 9 | Live session | Runs `sudo bash /run/media/*/PROBE/hp-fix.sh installed` and leaves the terminal open |
| 10 | Live session | Runs the installer: the SSD only, TPM unlock, the same user name and password. Under question 2's default he keeps no copy of the key its last page shows. Restarts when the terminal prints `hp-fix: safe to restart` |
| 11 | First boot | Logs in |
| 12 | First boot | Joins Wi-Fi |
| 13 | First boot | Runs `bash /run/media/*/PROBE/start.sh`, types the passphrase, and signs Claude in |
| 14 | First boot | Connects the new session over Remote Control |
| 15 | Closing sitting | Signs in to Firefox Sync |
| 16 | Closing sitting | Adds the Claude extension to Chrome |
| 17 | Closing sitting | Gives Steam its Steam Guard code and starts Solasta's download |
| 18 | Closing sitting | Imports Authenticator's backup from the laptop |
| 19 | Closing sitting | Types a GitHub device code, pavilion's first GitHub sign-in |
| 20 | Closing sitting | Takes a final look, Solasta included |

## Where each secret lives

| Secret | Made | Rides | Lands | Ends |
| --- | --- | --- | --- | --- |
| Two Proton agent tokens, `pavilion-claude` and `pavilion-scripts` | Step 5, by the kit: `pass-cli agent renew` for each name, which keeps the grants `secrets/proton-grants.tsv` lists. No agent is deleted | The bundle | Classic pavilion's keyring at the sitting, then the new system's, each by `secret-tool store` on stdin with the expiry entry, under the services `ws-pass-key` and `claude-pass` read | They stay as pavilion's agents. The bundle's copy goes with the stick |
| Account password | Step 6, checked with `sudo -S -k true` | The bundle | `~/.local/state/dakota-move/account`, mode 0600, and the `sudo` cache at each login | `move-resume.sh end` at gate 7. btrfs can't promise the blocks are gone; they stay inside LUKS |
| The passphrase | Step 7 | Geoff's head | Typed at step 13 | Never written |
| Disk recovery key | Gate 3, by `disk-key.sh enroll` | A pipe | The `Infrastructure` vault, by `claude-pass` on stdin | Kept. The installer's own key is stored nowhere, and its slot goes after gate 4 |

No GitHub credential rides the bundle: pavilion clones the public repo over HTTPS and pushes nothing until
step 19. Only scripts open the bundle and read the password file. The session's launch denies Claude ten reads,
which the evidence file lists as exact strings: the eight the laptop's launch denied, and `Read` and `Grep` of
`~/.local/state/dakota-move/**`.

## Gates

The log's rows begin `| KEY | VERDICT |`, and a verdict is exactly `pass` or `fail`. A row check is
`grep -c -F '| G1 | pass |' bluefin/dakota-pavilion-log.md` printing `1`, with the key swapped. A gate's row
reads `pass` only when every check below holds. Pavilion's session runs gates 3 to 6 and gate 7's local lines;
the session Geoff is talking to runs the rest. `DEVICE` in gates 3 and 4 is the line
`sudo blkid -t TYPE=crypto_LUKS -o device` prints.

| Gate | Check | Passes when |
| --- | --- | --- |
| 1 Test boot, after owner step 2 | `tail -1 PROBE/probe-out/pavilion-*/summary.txt` | `gate 1: pass`. The file exists only if the firmware loaded the boot path, and `probe-pavilion.sh verdict` wrote the line |
| 1 | `cat PROBE/stick-facts.tsv` | The `G1` row's value takes its `iso_sha256` and `serial`. Its notes take the probe's NVIDIA, Avahi, firewall, and installer lines |
| 2 Ready to wipe, after owner step 7 | `git ls-tree --name-only origin/main` on `bluefin/hp-fix.sh`, `bluefin/move-resume.sh`, the Ghostty drop-in, `bluefin/home-survey.sh`, `bluefin/move-kit.sh`, `bluefin/disk-key.sh`, and `bluefin/move-instructions.md` | Seven paths: tasks 1 to 7 are merged |
| 2 | `systemctl --user show music-backup.service -p ExecMainStatus -p ExecMainExitTimestamp`, beside `find ~/Music -type f -printf '%T+\n' \| sort \| tail -1` | Status `0`, and a run that ended after the newest file changed |
| 2 | `rclone check "$HOME/Music" r2:music-library/library --one-way --exclude '.artist-images/.*.part'`, with `music-backup`'s credentials | exit 0: R2 holds every file |
| 2 | On the ssh target dubplate's `scripts/deploy.sh` defaults to: `find /srv/music/library -type f \| head -1`. On pavilion: `grep -c -F -e '- [ ] **#207**' ~/Projects/dubplate/BACKLOG.md`, and `claude-worktree-busy ~/Projects/dubplate` | A path, then `0`, then no session: the library is on orpheus and nothing in flight reads pavilion's `~/Music`. If dubplate's launch spec names its own check, the session runs that too |
| 2 | `bash bluefin/home-archive.sh check-list` | exit 0 |
| 2 | `bash bluefin/move-kit.sh check` | exit 0, with an `ok` line for each: the R2 object `pavilion/<date>/verified-by-thinkpad-x1`, read by key, holds the local manifest's sha256; each renewed token made one read; `PROBE` holds `bundle.age`, `start.sh`, `hp-fix.sh`, `move-resume.sh`, and the desktop file; the device's serial and size and `stick-facts.tsv`'s `iso_sha256` equal the `G1` row's value |
| 2 | Last, with every line above holding, `music-retire` merges on Geoff's approval. Then `git fetch origin` and `git ls-tree -r --name-only origin/main \| grep -c -E PATHS`, with task 8's `PATHS` | `0` |
| 3 First boot, after owner step 14 | `sudo -A bash bluefin/hp-fix.sh check` | exit 0 |
| 3 | `sudo -A systemd-cryptenroll DEVICE`, then `journalctl -b -u 'systemd-cryptsetup@*' \| grep -c -i 'falling back'` | A `tpm2` slot, then `0`. Nobody holds a key to type, so reaching the login screen was the TPM's work |
| 3 | `nvidia-smi --query-gpu=name --format=csv,noheader \| grep -c -i '1660 super'` | `1` |
| 3 | `bash bluefin/disk-key.sh enroll`, then `bash bluefin/disk-key.sh test` | exit 0 each. `test` reads the key back from the vault and gives it to `cryptsetup` on stdin |
| 4 Restart, after gate 3 | `sudo -A bash bluefin/hp-fix.sh staged`, then a restart | exit 0, and the session returns with nobody typing |
| 4 | `sudo -A true`, `ws-pass-key --status`, `sudo -A bash bluefin/hp-fix.sh check` | exit 0, a line holding `path=proton`, exit 0 |
| 4 | `bash bluefin/disk-key.sh drop-installer`, then `sudo -A systemd-cryptenroll DEVICE` | exit 0, then exactly one `recovery` slot and one `tpm2` slot. Skipped under question 2's other answer |
| 5 Gaming image, after gate 4 | `sudo -A bootc switch ghcr.io/projectbluefin/dakota-nvidia-gaming:STREAM`, `sudo -A bash bluefin/hp-fix.sh staged`, a restart | `staged` exits 0 and prints the staged digest |
| 5 | `sudo -A bash bluefin/hp-fix.sh check --digest DIGEST`, the booted image in `sudo -A bootc status --format json`, and gate 3's `nvidia-smi` line | exit 0, the gaming reference, and `1`: the switch took, and the boot didn't fall back |
| 5 | Otherwise `sudo -A bootc rollback`, `staged`, a restart, and `check` at exit 0 | `G5` reads `fail` with the value `rolled back`, and the move goes on. A rollback is never a pass |
| 6 Restore and setup, after gate 5 | `bash bluefin/home-archive.sh restore --host pavilion`, then `BOOTSTRAP_HOLD_GDM=1 bash bluefin/bootstrap.sh setup` | exit 0 each |
| 6 | `find ~/Music -type f \| wc -l`, `systemctl --user list-unit-files \| grep -c -E 'fresh-tracks\|music-backup\|navidrome\|artist-photos'`, `ls /etc/sysusers.d/music-share.conf` | `0`, `0`, and `No such file or directory`. The empty folder may stay |
| After owner step 17 | `bash bluefin/solasta-mods.sh place --wait`, then `bash bluefin/solasta-mods.sh check` | exit 0 each, written as `T-solasta`. `--wait` holds until Steam's manifest for app 1096530 reads `StateFlags` `4` |
| 7 End, after owner step 20 | `gh auth status` | exit 0: step 19's sign-in |
| 7 | `npx wrangler r2 bucket lifecycle add workstation-backup pavilion-move-DATE pavilion/DATE/ --expire-days 30`, then `lifecycle list` | The rule, on the move's dated prefix. No rule names `pavilion/` or `pavilion/latest`, so record 0007's standing copy and the pointer stay |
| 7 | `check-drift` | No `x` line |
| 7 | `bash bluefin/move-kit.sh wipe DEVICE`, then `wipe DEVICE --go` | The first prints the stick's model, serial, and size, and changes nothing. The second refuses unless serial and size equal the facts file's, and ends with `cmp -n SIZE DEVICE /dev/zero` at exit 0 |
| 7 | `sudo -A bootc upgrade`, then `sudo -A bash bluefin/hp-fix.sh staged` | exit 0, and a staged digest or `staged: none` |
| 7 | `bash bluefin/bootstrap.sh setup` with no hold, `grep -c -i '^AutomaticLoginEnable *= *true' /etc/gdm/custom.conf`, `bash bluefin/move-resume.sh end` | exit 0, `0`, exit 0 |
| 7 | A restart. From the laptop: `ssh pavilion.local 'who; bash ~/.dotfiles/bluefin/hp-fix.sh check --digest DIGEST'` | No `who` line and exit 0: the new deployment booted clean with nobody logged in. After `staged: none` the row waits for pavilion's next update restart, and passes when `check` exits 0 on a digest that differs from the one booted today |
| 7 | The `T-marker` row | Filled: `pass`, or `fail` with task 6's unit installed |

## The move, in order

| Step | Who | What |
| --- | --- | --- |
| 1 | Chain start A | `hp-fix`, then `move-resume` and `ghostty-chain-tab` |
| 2 | The laptop's session, after `hp-fix` merges | `sudo -A bash bluefin/hp-fix.sh stick DEVICE ISO`, with the stick in the laptop. Then the marker test begins, once `sudo -A bootc status` shows nothing staged: `sudo -A env HP_FIX_ARGS=dakota.marker=1 bash bluefin/hp-fix.sh staged` writes the marker into the booted entry |
| 3 | Geoff, then pavilion's Classic session | Owner steps 1 and 2, then gate 1 |
| 4 | The laptop's session, after `move-resume` merges | The rehearsal: `bash bluefin/move-resume.sh arm NAME DIR --from-sudo-cache`, then the laptop's next restart, which takes Geoff's disk passphrase as every laptop boot does. `T-restart` reads `pass` when the session came back under its name, `sudo -A true` exits 0, the `busctl` line of task 2 prints `b false`, and Remote Control lists the session |
| 5 | The laptop's session, after `ghostty-chain-tab` merges | `stow -R systemd`, then in a Ghostty tab opened since: `systemctl --user show "$(basename "$(cut -d: -f3 /proc/self/cgroup)")" -p MemoryMax -p MemorySwapMax` prints `MemoryMax=19327352832` and `MemorySwapMax=4294967296`, where it prints `infinity` twice today |
| 6 | The laptop's session, at its next update | Before the restart, the marker `staged` command again: it prints `kept` or `added` for the staged entry, and the staged digest. After the restart, `env HP_FIX_ARGS=dakota.marker=1 bash bluefin/hp-fix.sh check --digest DIGEST`. `T-marker` reads `pass` with the value `kept` when the line said `kept` and `check` exits 0; otherwise `fail` with `lost`. Then `move-resume.sh end` and the marker's `hp-fix.sh remove` |
| 7 | Chain start B, once `G1` and `T-restart` read `pass` | Tasks 4 to 8 build. `music-retire`'s pull request waits for gate 2 |
| 8 | Geoff and both sessions | The opening sitting: owner steps 3 to 7, the kit's stages, and gate 2, which ends with `music-retire`'s merge |
| 9 | Geoff | Owner steps 8 to 14 |
| 10 | Pavilion's session | Gates 3 to 6, from `~/move/instructions.md`. It writes each finished step to `~/move/steps.md` and pushes nothing. The laptop's session reads that file over SSH once pavilion answers, at gate 7 at the latest, writes the log's rows, and lands them. No gate waits on that read |
| 11 | Geoff and pavilion's session | The closing sitting: owner steps 15 to 20. After step 17 the session waits for the download and places Solasta's pieces |
| 12 | Pavilion's session, then the laptop's | Gate 7 |
| 13 | Chain start C, once `G7` reads `pass` | `classic-retire` |

## Tasks

Stops: start A opens on approval: `hp-fix`, Geoff's merge, which `move-resume` and `ghostty-chain-tab` wait on; `move-resume`, which nothing waits on; `ghostty-chain-tab`, which nothing waits on, and start A ends. Start B opens once the log's `G1` and `T-restart` rows read `pass`: `home-survey`, which `move-bundle` waits on; `move-bundle`, which `pavilion-etc` waits on; `pavilion-etc`, which `move-card` waits on; `move-card`, which `music-retire` waits on; `music-retire`, merged last at gate 2, before the wipe, which nothing waits on, and start B ends. Start C opens once `G7` reads `pass`: `classic-retire`, which nothing waits on.

| Start | Opens when | May launch | Opened with |
| --- | --- | --- | --- |
| A | Geoff approves this spec | `hp-fix`, `move-resume`, `ghostty-chain-tab` | `claude-as chain --name dakota-pavilion-a PROMPT` |
| B | `G1` and `T-restart` read `pass` | `home-survey`, `move-bundle`, `pavilion-etc`, `move-card`, `music-retire` | `claude-as chain --name dakota-pavilion-b PROMPT` |
| C | `G7` reads `pass` | `classic-retire` | `claude-as chain --tab` with this spec's path. This is the tab tool's live check on Ghostty: a tab opens in the main checkout |

A tick launches a task as soon as its parent merges and reads no log row, so an event wait can't be a `Parent:`
line. Each start is its own chain. The session Geoff is talking to checks the rows, asks him, and opens the
start in a new terminal, or prints the command where it can't. `PROMPT` is the "Chains" start prompt for this
spec with one sentence added, `Launch only these tasks: <names>.`, and the same sentence in the `/loop` line it
arms and in every restart of that start. Without it a tick would launch all three tasks that have no parent.
`--tab` builds its own prompt, so only start C, with one task left, can use it.

The work closes no backlog milestone. It folds #180, #176's first half, and #174's first half. Task 8 builds
with tasks 4 to 7 and merges last at gate 2, because Classic pavilion needs the music pieces until dubplate is
live and R2 holds the library.

### Task 1: the HP fix, the test boot's checks, and the records

Name: hp-fix
Tier: ask
Files: `docs/decisions/00*.md`, `bluefin/hp-fix.sh`, `bluefin/probe-pavilion.sh`, `bluefin/dakota-pavilion-log.md`, `tests/hp-fix.test.sh`, `scripts/check.sh`, `docs/specs/2026-12-14-dakota-laptop-design.md`, `claude/.claude/docs/**`, `claude/.claude/skills/writing-voice/evals/tellgrader/MEASURES.md`
Parent: none

It goes first because it carries the least-proven assumption, the one with no fallback, and because no later
task can pass the gate on a Dakota host until change 9 lands.

| Change | What it does |
| --- | --- |
| 1 Records | Writes proposed records 0009 to 0012 from the evidence file to `docs/decisions/`, each with the status `Accepted`. In records 0007 and 0008, each of the five passages the evidence file lists gains `(Superseded by 0009 for pavilion's move.)` |
| 2 `hp-fix.sh` | Bash. The arguments are one constant, `module_blacklist=intel_lpss_pci,hp_wmi,hp_bioscfg initcall_blacklist=intel_lpss_pci_driver_init oops=panic panic=10`, which `HP_FIX_ARGS` replaces for the marker test. An entry holds the arguments when every word of the constant is on its `options` line, and such an entry is left alone. A verb finds the ESP by its GPT type on the disk under the root, mounts it privately, and unmounts it after; none or two is an error, and `HP_FIX_ESP` names a mounted one for the tests. No verb calls `bootctl`. The script adds no NVIDIA argument: Dakota's image carries its own |
| 3 `stick DEVICE ISO` | Finds the ESP on `DEVICE` by GPT type and `PROBE` by its label. Copies the live entry to `loader/entries/dakota-live-hp.conf`, titled `Dakota live (HP fix)`, with the arguments appended, and leaves the plain entry as it was. Makes the new entry the default by a `default` line in the stick's own `loader/loader.conf`, so the laptop's firmware variables aren't touched. Writes `PROBE/stick-facts.tsv`: `serial`, `size` in bytes, `iso_sha256` taken from `ISO`, `iso_name`, and `entry`. Copies itself and `probe-pavilion.sh` to `PROBE` |
| 4 `installed` | For the live session. Runs `check`, then polls for the installer's finish marker, `/etc/dakota-live-cleanup-pending`, every `HP_FIX_POLL` seconds (5) for up to `HP_FIX_TIMEOUT` (3600); `HP_FIX_MARKER` names the file for the tests. It then takes the ESP on the disk whose serial isn't the one in `stick-facts.tsv`, skips an entry file older than its own start, adds the arguments where the entry lacks them, removes the copied `dakota-live-hp.conf` and the `default` line, reads the files back, and prints `hp-fix: safe to restart`. On a timeout it exits 1 and names `installed --now`, which skips the wait |
| 5 `staged` and `remove` | `staged` tries `bootc loader-entries set-options-for-source --source hp-fix`. Where that refuses, it adds the arguments to each entry in `loader/entries/` that lacks them. When `bootc status` shows a staged deployment, it finds that deployment's entry in `loader/entries.staged/` by the digest in its `composefs.digest=` argument, and exits 1 if no entry matches. It prints `kept` or `added` for each entry, then the staged digest, or `staged: none`, and exits 1 if any entry still lacks the arguments. `remove` strips the arguments from every entry, for the marker test's cleanup |
| 6 `check` | Prints whether each argument is in `/proc/cmdline`, that line's `composefs.digest=` value, the counts of `SOD3`, `ACPI Error`, and `kernel BUG` lines in `journalctl -k -b`, and whether `/sys/bus/pci/drivers/intel-lpss` exists, which covers the driver as a module or built in. It exits 2 when the kernel log holds no `Linux version` line, since it can't read the log; and 1 on a missing argument, a `SOD3` line, a `kernel BUG` line, or the driver. `--digest VALUE` adds an exit 1 when the booted digest differs |
| 7 `probe-pavilion.sh` | Written from the evidence file's list of what the stick's `probe.sh` records. It adds `check`'s lines, `lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL`, and the lines `avahi:`, `firewall zone:`, `nvidia:`, and `installer marker:`, the last from a grep of the live installer. It writes `PROBE/probe-out/pavilion-<time>/`. `verdict DIR` reads that folder and ends `summary.txt` with `gate 1: pass` or `gate 1: fail` and the reasons. A pass needs `check` at exit 0 and the SSD listed as a `disk` with no RAID or Optane volume over it |
| 8 The log | `bluefin/dakota-pavilion-log.md`: one table with the header `\| Key \| Verdict \| Value \| Notes \|`. Keys are `G1` to `G7`, `O1` to `O20`, `T-marker`, `T-restart`, `T-solasta`, and `X` for an owner action outside the count. A verdict is `pass` or `fail`; an `X` row reads `fail` |
| 9 The gate on Dakota | The `claude-refs` leg prints 13 dead references on Dakota, as the laptop's log row 13 records. Twelve cite a path only Classic has, on ten lines, and each line takes the check's `host-ok` marker: `browsers.md` 21 and 59; `etc-drift.md` 8, 31, and 47; `oom-defense.md` 91, 106, 118, 144, and 164. The thirteenth is `MEASURES.md`'s absolute home path, which becomes the `~/Projects/` form the check skips. Task 9 removes the lines whose subject retires |
| 10 The laptop spec | Its task 6, step 2 (lines 412 to 415), becomes: "Leave `DAKOTA-MOVE.md` and `README.md`'s quick card as the laptop's record. Pavilion's spec, `2026-12-17-dakota-pavilion-design.md`, rewrites both in its task `move-card`." Its done item 2 (line 428) reads the log's rows against that spec's evidence file |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `for f in docs/decisions/00{09,10,11,12}-*.md; do grep -A2 -x '## Status' "$f" \| tail -1; done`, then `grep -c -F 'Superseded by 0009' docs/decisions/0007-*.md docs/decisions/0008-*.md` | an error, then `0` and `0` | `Accepted` four times, then `2` and `3` |
| 2 | `bash tests/hp-fix.test.sh` | `No such file or directory` | `hp-fix: OK`, on fixture ESPs, a stub `bootc`, and a stub `bootctl` that fails the test if called. `stick` leaves the plain entry byte for byte, writes `dakota-live-hp.conf` with every word of the constant, sets `default` in the fixture `loader.conf`, and writes the five facts. `installed`, on a fixture with two ESPs, a stale entry, and a marker that appears after two polls, edits only the ESP whose disk isn't the stick's, leaves the stale entry alone, removes the copied live entry, and prints the safe line only after the read-back; with no marker it exits 1 at the timeout. `staged` changes an entry that lacks the arguments, changes nothing on a second run, prints `kept` for a staged entry that holds them and `added` for one that doesn't, and exits 1 when no staged entry matches the stub's digest or an entry can't be written. `check` exits 0 on a clean fixture; 1 with an argument gone, one `SOD3` line, one `kernel BUG` line, the driver's folder, or a wrong `--digest`; and 2 on an empty log. `probe-pavilion.sh verdict` on a fixture folder with one `SOD3` line ends `gate 1: fail`, and on a clean one `gate 1: pass`. With `HP_FIX_ARGS=dakota.marker=1`, `staged` writes that argument and no other, and `remove` then leaves the entry byte for byte as it began |
| 3 | `bash -n bluefin/probe-pavilion.sh`, then `grep -c -F '\| Key \| Verdict \| Value \| Notes \|' bluefin/dakota-pavilion-log.md` | `No such file or directory`, twice | exit 0, then `1` |
| 4 | `grep -c 'with roles swapped' docs/specs/2026-12-14-dakota-laptop-design.md`, then `grep -c 'rewrites both in its task' ` on the same file | `1`, then `0` | `0`, then `1` |
| 5 | On thinkpad-x1: `python3 scripts/check-claude-refs.py check --root . 2>&1 \| grep -c dead-reference`, then `git diff origin/main...HEAD -- claude/.claude/docs \| grep -c '^+.*host-ok'` | `13`, then `0` | `0`, then `10` |
| 6 | `bash scripts/check.sh --plan \| grep -x hp-fix`, then `bash scripts/gate.sh` | nothing and exit 1, then `gate exit: 1` on thinkpad-x1, where only the `claude-refs` leg fails | `hp-fix`, then `gate exit: 0` on either host |

Reviewer: `standards:diff-reviewer`. Minutes: 90. Time clause: 180. Model: Opus at medium. No outside input.

### Task 2: the restart with nobody there

Name: move-resume
Tier: ask
Files: `bluefin/move-resume.sh`, `bluefin/move-resume.desktop`, `tests/move-resume.test.sh`, `scripts/check.sh`
Parent: hp-fix

The brief asked for a rehearsal before this spec named commands. The writing session couldn't change system
state, so the commands below are a design, and the rehearsal in move step 4 settles them.

| Change | What it does |
| --- | --- |
| 1 `arm NAME DIR` | Takes the session's name and folder. Reads the password on stdin, or copies it from the `sudo` cache with `--from-sudo-cache`. Writes `~/.local/state/dakota-move/account` at mode 0600 in a 0700 folder, records `NAME` and `DIR` beside it, copies itself to `~/.local/state/dakota-move/move-resume.sh`, and installs the autostart entry, whose `Exec` runs that copy, so it outlives the stick |
| 2 `login` | What the autostart entry runs. Copies the password to `/dev/shm/claude-sudo-$UID` at mode 0600 and pipes it to `/usr/libexec/oo7-daemon --login --replace`. Polls `busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/aliases/default org.freedesktop.Secret.Collection Locked` each second for `b false`, for up to `MOVE_RESUME_KEYRING_TIMEOUT` seconds (30), and exits 1 with a line in `login.log` if it never comes. Then, in `DIR`, opens `ghostty -e claude --resume NAME --remote-control NAME --permission-mode auto` with the ten deny rules and the prompt "continue the move" |
| 3 `end` | Deletes the file, its folder, and the autostart entry, prints each, and exits 1 if one remains |
| 4 Silence | The password moves by stdin and file redirects only. No verb prints it, puts it in an argument, or runs under `set -x` |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/move-resume.test.sh` | `No such file or directory` | `move-resume: OK`, on a fixture home and stubs that record their arguments. `arm NAME DIR` leaves a 0600 file in a 0700 folder, the copy, and an autostart entry whose `Exec` names the copy. `login` gives the stub `oo7-daemon` the password on stdin with `--login`, writes the cache at 0600, waits through two `b true` answers from the stub `busctl`, and starts the stub `ghostty` with `--resume NAME`, `--remote-control NAME`, and each of the ten rules as the exact string the evidence file lists. With a `busctl` that never prints `b false` and a timeout of 2, it exits 1 and starts no terminal. The fixture password is in no stub's recorded arguments, no output, the desktop file, or the name file. `end` leaves nothing, and exits 1 when a stub `rm` fails |
| 2 | `bash scripts/check.sh --plan \| grep -x move-resume`, then `bash scripts/gate.sh` | nothing and exit 1, then `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `move-resume`, then `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for the password's handling.
Minutes: 45. Time clause: 90. Model: Opus at medium. No outside input.

### Task 3: the chain tab tools on Ghostty

Name: ghostty-chain-tab
Tier: ask
Files: `bin/.local/bin/claude-as`, `bin/.local/bin/claude-kill`, `systemd/.config/systemd/user/app-ghostty-surface-transient-.scope.d/10-memory-cap.conf`, `tests/claude-as.test.sh`, `tests/test_claude_kill.py`, `claude/.claude/docs/oom-defense.md`
Parent: hp-fix

The laptop already lacks these, so the task waits only on `hp-fix`, which mends the gate and edits
`oom-defense.md` first. It builds beside `move-resume`. Both terminals work until task 9 retires Ptyxis. The
cap is checked on a live tab in move step 5, and the tab itself when start C opens.

| Change | What it does |
| --- | --- |
| 1 `claude-as chain --tab` | With `ptyxis` on `PATH`, today's call. Otherwise, with `ghostty`, a tab in the running Ghostty that starts in the main checkout and runs the same `bash -lic` command. The builder reads Ghostty's docs for `+new-tab`'s arguments and quotes the page in the pull request; if the action takes no command, the script opens a window with `ghostty -e` and its usage line says so. With neither terminal, or when the terminal's command fails, it prints the command to run and exits 1, which closes pull request 332's open finding |
| 2 `claude-kill` | `TAB_SCOPE` also matches `app-ghostty-surface-transient-*.scope`, and rule 5's text names both. Ghostty's main unit, `app-com.mitchellh.ghostty.service`, doesn't match |
| 3 The cap | The drop-in holds `[Scope]`, `MemoryMax=18G`, and `MemorySwapMax=4G`, as the Ptyxis file does |
| 4 The doc | `oom-defense.md` names both scopes |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/claude-as.test.sh` | exit 0 | exit 0, with three new cases. A `PATH` holding only a fake `ghostty` gets one call, and the fake fails unless its arguments are, word for word, the spelling the builder quoted from the docs, with the main checkout and the chain command in them. With both fakes, `ptyxis` is called. A fake terminal that exits 1 yields the printed command and exit 1 |
| 2 | `uv run --with pytest --no-project python -m pytest tests/test_claude_kill.py -q` | passes in the gate's `pytest` leg | passes, with two cases: rule 5 fires on `app-ghostty-surface-transient-123.scope` over 8 GiB, and doesn't on `app-com.mitchellh.ghostty.service` at the same size |
| 3 | `grep -v '^ *#' bin/.local/bin/claude-as \| grep -c ghostty`, then the same on `claude-kill` | `0`, then `0` | at least `1` each, in code |
| 4 | `grep -c -x -E 'Memory(Max=18G\|SwapMax=4G)'` on the new drop-in | `No such file or directory` | `2` |
| 5 | `bash scripts/gate.sh` | `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 45. Time clause: 90. Model: Opus at medium, since one fact is
unread. No outside input.

### Task 4: the pruning survey and Solasta's pieces

Name: home-survey
Tier: ask
Files: `bluefin/home-survey.sh`, `bluefin/solasta-mods.sh`, `bluefin/home-archive.sh`, `bluefin/home-archive-exclude.txt`, `bluefin/home-restore-list.txt`, `tests/home-survey.test.sh`, `tests/home-archive.test.sh`, `scripts/check.sh`
Parent: none

Start B's first task. Pruning leaves things out of the archive and deletes nothing: the installer erases the
disk, and a delete in a synced folder would reach the laptop.

| Change | What it does |
| --- | --- |
| 1 `home-survey.sh list` | Prints every top-level entry of `$HOME` with its size and newest change, sorted into `keep` (the restore list names it or a path under it), `drop` (the exclude list names it, or it is on the script's list of caches and folders setup rebuilds, which the evidence file spells out), and `decide` |
| 2 `home-survey.sh apply FILE` | `FILE` holds one line for each `decide` entry: the path, a tab, and `keep` or `drop`. `apply` writes `~/.local/state/home-archive/answers.tsv` in the same format, and refuses a file with an entry missing or a third word |
| 3 `home-archive.sh` | With an answers file, `create` leaves each `drop` entry out and adds a line for the file, with its hash, to the manifest. The file rides inside the home tar like any state file, and `upload` also puts it at `<host>/<date>/answers.tsv`. `restore` reads that R2 object, or the copy in a `--from` folder, checks it against the manifest's hash, and brings each `keep` entry back after the repo's list. `check-list` reads the local file and names a `keep` path the archive lacks. When the manifest names an answers file and the verb's copy is missing or differs, `restore` and `check-list` refuse. Without the file, each verb acts as today |
| 4 The lists | `.local/share/beets` leaves the restore list. `./Music` joins the exclude list. `.local/state/solasta-mods` joins the restore list |
| 5 `solasta-mods.sh` | `save` copies the mod pieces the evidence file names out of the Flatpak Steam game folder, which the archive leaves out, into `~/.local/state/solasta-mods/`. `place` reads the library that holds app 1096530 from `libraryfolders.vdf`, in the native Steam root where `/usr/bin/steam` exists and the Flatpak root otherwise, copies the pieces in, and on native Steam moves `compatdata/1096530`, `userdata`, and `compatibilitytools.d` over from the Flatpak layout. It exits 1 with a message when the game isn't installed; `--wait` first polls the app's manifest every `SOLASTA_POLL` seconds (30) for up to `SOLASTA_TIMEOUT` (7200). `check` exits 1 and names any piece that isn't at its path |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/home-survey.test.sh` | `No such file or directory` | `home-survey: OK`. On a fixture home, `list` prints each top-level entry once: `keep` for a restore-list entry, `drop` for `.cache` and `Music`, `decide` for an unknown folder. `apply` refuses an unanswered entry and a line whose second field is neither word. `solasta-mods.sh save` then `place` on fixture trees leaves each piece at the path the fixture `libraryfolders.vdf` names, for the native layout and for the Flatpak one, and `check` then exits 0. `check` exits 1 with a piece removed, `place` exits 1 on a tree without the game, and `place --wait` with a timeout of 1 exits 1 on a manifest that never reads `StateFlags` `4` |
| 2 | `bash tests/home-archive.test.sh` | exit 0 | exit 0, with new cases. With an answers file, `create` leaves a `drop` entry out and lists the file in the manifest, and `restore` brings a `keep` entry back. `restore` and `check-list` each exit 1 when the manifest names the file and it is missing, and `restore` when its hash differs. Without an answers file, each verb acts as today |
| 3 | `grep -c -x '.local/share/beets' bluefin/home-restore-list.txt`, then `grep -c -x '.local/state/solasta-mods' bluefin/home-restore-list.txt` | `1`, then `0` | `0`, then `1` |
| 4 | `bash scripts/check.sh --plan \| grep -x home-survey`, then `bash scripts/gate.sh` | nothing and exit 1, then `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `home-survey`, then `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer`, since the archive is the data
path. Minutes: 60. Time clause: 120. Model: Opus at medium. Outside input: the log's `G1` row, which the
builder reads as `pass` before it starts.

### Task 5: the kit and the first-boot command

Name: move-bundle
Tier: ask
Files: `bluefin/move-kit.sh`, `bluefin/move-start.sh`, `bluefin/home-archive.sh`, `tests/move-kit.test.sh`, `tests/home-archive.test.sh`, `scripts/check.sh`, `BACKLOG.md`, `BACKLOG-ARCHIVE.md`
Parent: home-survey

The builder reads pass-cli's docs page for `agent renew` and `agent list`; a hook denies Claude the command
itself. The evidence file holds what the page said on 2026-12-17, and both facts files' fields.

| Change | What it does |
| --- | --- |
| 1 `move-kit.sh` | Four stages, each skipped once done: `survey`, `archive`, `stick`, `sitting`. With no stage named it runs the next one and says who runs the one after. Its state and facts file sit in `~/.local/state/move-kit/`. `MOVE_VERIFIER` names the other host, `thinkpad-x1` by default |
| 2 `survey` | Runs `home-survey.sh list`, and refuses to go on without an answers file |
| 3 `archive` | Refuses while `claude-worktree-busy ~/Projects/dubplate` shows a session. Runs `solasta-mods.sh save`, then `home-archive.sh create` and `upload`, and records the archive's date and its manifest's sha256 |
| 4 The marker | `home-archive.sh verify`, on OK, writes `<host>/<date>/verified-by-<this host>` to R2: the manifest's sha256 on the first line and the verifying host's public SSH key on the second. `upload` deletes every `verified-by-*` under its date, so a second `archive` voids the marker |
| 5 `stick DEVICE` | Refuses unless the device's serial and size equal `PROBE/stick-facts.tsv`'s, and that file's `serial` and `iso_sha256` equal the log's `G1` row. Records all three in the facts file. Copies `move-start.sh` as `start.sh`, `hp-fix.sh`, `move-resume.sh`, and its desktop file to `PROBE` |
| 6 `sitting` | For Geoff's terminal. It refuses unless `stick` is done and the R2 object `pavilion/<date>/verified-by-$MOVE_VERIFIER`, read by that key, holds the local manifest's sha256. For `pavilion-scripts` and `pavilion-claude` it runs `pass-cli agent renew NAME --expiration 3m`, 150 seconds apart, takes the `token` field from the JSON without printing it, and stores it in this host's keyring with the expiry `pass-cli agent list` shows. It proves each token with one read, `ws-pass-key --shares` and `claude-pass vault list`, and stops if either fails. It creates, grants, and deletes nothing. It takes the account password in a `zenity` dialog, as `secret-receive` does, and checks it with `sudo -S -k true`. It pipes one `tar` stream, holding the two tokens, the password, `bluefin/move-instructions.md`, and the facts file, to `age --passphrase`, which writes `PROBE/bundle.age`, so nothing unencrypted touches a disk. It prints `agent expiry: DATE` for `pavilion-claude`, which the session writes as the `O5` row's value. `sitting --again` runs `stick` and `sitting` once more |
| 7 `check` and `wipe` | `check` prints gate 2's kit lines as `ok` or `x` and exits 1 on an `x`. `wipe DEVICE` prints the device's model, serial, and size; `wipe DEVICE --go` refuses unless serial and size equal the facts file's, runs `blkdiscard -f`, writes zeros over the whole device, and exits 0 only when `cmp -n SIZE DEVICE /dev/zero` does. It never stops at `wipefs` |
| 8 `move-start.sh` | Polls for an executable `/home/linuxbrew/.linuxbrew/bin/brew` every 10 seconds for up to 900, and exits 1 naming the wait. Installs `age`, `mise`, and the `claude-code@latest` cask, and opens the bundle into a 0700 folder in `/dev/shm`. With the password as its askpass it runs `hostnamectl hostname pavilion`, enables `sshd`, and adds the facts file's `verifier_pubkey` to `~/.ssh/authorized_keys`. It stores the two tokens and the expiry entry `ws-pass-key` reads, `proton-pass-agent-expiry`, with `secret-tool store` on stdin, and clones the public repo over HTTPS with no credential. It installs the repo's `bluefin/etc/gdm/custom.conf`, the laptop's auto-login file, as `/etc/gdm/custom.conf`, runs `move-resume.sh arm pavilion-move ~/move`, copies the instructions and the facts file to `~/move/`, removes the folder in `/dev/shm`, and starts `claude --name pavilion-move --remote-control pavilion-move --permission-mode auto` in `~/move` with the ten deny rules and the prompt "Read `~/move/instructions.md` and run the move from gate 3. Write each finished step to `~/move/steps.md`." |
| 9 Backlog | #180 moves to `BACKLOG-ARCHIVE.md` in that file's form: checked, dated, with a `Done:` line naming this pull request |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/move-kit.test.sh` | `No such file or directory` | `move-kit: OK`, on fixtures and stubs. `survey` refuses without answers. `archive` refuses while the stub reports a dubplate session. `stick` refuses on a wrong serial, a wrong size, or a checksum that differs from the fixture log's `G1` row. `sitting` refuses without `stick`, and while the R2 stub's object for `thinkpad-x1` is missing or holds another hash, and makes no `pass-cli` call when it refuses. Otherwise the stub `pass-cli` gets `agent renew` for both names and no `create`, `delete`, or `grant` call; a failed proof read stops it before the stub `age` runs; and the stub `age` gets `--passphrase`. A second run skips each finished stage, and `sitting --again` renews both again. No fixture secret appears in any output, any stub's arguments, or any file but the bundle. `check` exits 1 with any one of its facts broken. `wipe` without `--go` writes nothing, and `--go` on a fixture file with a wrong serial refuses. `start.sh` gives the stub `secret-tool` three `store` calls with the value on stdin, makes no `gh` call, gives the stub `git` an HTTPS clone, calls `hostnamectl hostname pavilion`, enables `sshd`, leaves the fixture key in `authorized_keys`, installs the GDM file, calls `move-resume.sh arm pavilion-move`, starts the stub `claude` with `--remote-control` and each of the ten rules, leaves nothing in the fixture `/dev/shm`, and exits 1 when the fixture `brew` never appears within a timeout of 1 |
| 2 | `bash tests/home-archive.test.sh` | exit 0 | exit 0, with new cases: `verify` on OK writes the marker with the manifest's hash and the public key, on a bad hash writes none, and `upload` removes an older marker |
| 3 | `grep -c -F '#180' BACKLOG.md`, then `grep -c -F -e '- [x] **#180**' BACKLOG-ARCHIVE.md` | `1`, then `0` | `0`, then `1` |
| 4 | `bash scripts/check.sh --plan \| grep -x move-kit`, then `bash scripts/gate.sh` | nothing and exit 1, then `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `move-kit`, then `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer`. Minutes: 90. Time clause: 180.
Model: Opus at medium. Outside input: the log's `T-restart` row, which start B waits on, and pass-cli's docs
page.

### Task 6: pavilion's system files on Dakota

Name: pavilion-etc
Tier: ask
Files: `bluefin/etc/systemd/system/**`, `bluefin/etc/avahi/**`, `bluefin/etc/sudoers.d/cleanroom`, `bluefin/disk-key.sh`, `bluefin/bootstrap.sh`, `bin/.local/bin/check-drift`, `tests/phonebook-units.test.sh`, `tests/bootstrap-dakota.test.sh`, `tests/check-drift-pins.test.sh`, `tests/disk-key.test.sh`, `tests/test_cleanroom.py`, `scripts/check.sh`, `claude/.claude/docs/bluefin-admin/etc-drift.md`, `BACKLOG.md`
Parent: move-bundle

If `T-marker` is still empty when this task builds, change 6 is left out, and the unit lands later as a small
task this spec gains by amendment, only on `fail`.

| Change | What it does |
| --- | --- |
| 1 The home path | The three pavilion units spell the home `/home/<user>`, as Dakota's passwd does, and `tests/phonebook-units.test.sh` asserts it. The sudoers file gets one rule for each spelling, `/home/<user>` and `/var/home/<user>`: both paths are real on Dakota, and `cleanroom` passes `realpath(__file__)` |
| 2 The host name | `bootstrap.sh`'s GDM drop and `check-drift`'s GDM pair read `hostnamectl --static`, which closes #176's first half; its `sudo` probe half stays in the backlog, reworded |
| 3 The GDM hold | With `BOOTSTRAP_HOLD_GDM=1`, `setup` skips the GDM drop and prints a note, so auto-login stays on through the move |
| 4 Steam | Where `/usr/bin/steam` exists, `setup`'s Flatpak step and `check-drift`'s Flatpak leg skip `com.valvesoftware.Steam` and `com.github.Matoking.protontricks` |
| 5 Avahi | If the `G1` row's notes read `avahi: absent`, the Avahi pair and its staged file go; otherwise nothing changes |
| 6 The unit, only if `T-marker` reads `fail` | `hp-fix-staged.service`, staged under `bluefin/etc/systemd/system/` and paired in `check-drift`: `ConditionHost=pavilion`, `After=bootc-finalize-staged.service`, and an `ExecStop=` that runs a root-owned copy of `hp-fix.sh staged`. Units stop in reverse order, so it edits `loader/entries.staged/` before bootc swaps the folders |
| 7 `check-drift` | `etc_pair` reads a root-only file through `sudo -n` where that works, which closes #174's first half. Until it does, the mode 0440 sudoers file reads as changed and gate 7's `check-drift` line can't pass |
| 8 `disk-key.sh` | Three verbs for pavilion's session, none of which prints a key. `enroll` runs `systemd-cryptenroll --unlock-tpm2-device=auto --recovery-key DEVICE` and pipes the key to `claude-pass` on stdin, into the `Infrastructure` vault. `test` reads the item back with `claude-pass` and pipes it to `cryptsetup open --test-passphrase DEVICE`. `drop-installer` runs `test` first, then `systemd-cryptenroll --unlock-tpm2-device=auto --wipe-slot=password DEVICE`, and exits 1 unless the listing then shows exactly one `recovery` and one `tpm2` slot |
| 9 The doc | `etc-drift.md` names the new paths |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -c '/var/home/'` on each of the three units, then `grep -c '_child' bluefin/etc/sudoers.d/cleanroom` | `2`, `2`, `2`, then `1` | `0` each, then `2` |
| 2 | `bash tests/phonebook-units.test.sh` | exit 0 | exit 0, asserting `/home/<user>` in each unit |
| 3 | `uv run --with pytest --no-project python -m pytest tests/test_cleanroom.py -q` | passes | passes, with a case that builds the argument list `cleanroom` passes to `sudo`, once for the tool under `/home/<user>` and once under `/var/home/<user>`, and matches each against the sudoers file's rules as `sudo` does; a path under neither matches none |
| 4 | `bash tests/bootstrap-dakota.test.sh` | exit 0 | exit 0, with new cases: with `BOOTSTRAP_HOLD_GDM=1` the stub `sudo` records no GDM install; a stub `hostnamectl` that prints `pavilion` only for the exact argument `--static` picks the `.pavilion` file while a stub `hostname` prints another name; with a stub `/usr/bin/steam` the Flatpak step skips the two IDs |
| 5 | `bash tests/check-drift-pins.test.sh` | exit 0 | exit 0, with two cases: the Flatpak leg skips the two IDs beside a stub `steam`, and `etc_pair` reads a 0440 fixture through the stub `sudo` and reports it equal |
| 6 | `bash tests/disk-key.test.sh` | `No such file or directory` | `disk-key: OK`, on stubs: `enroll` gives the stub `claude-pass` the key on stdin and prints none of it; `test` gives the stub `cryptsetup` the same key on stdin; `drop-installer` makes no wipe call when `test` fails, and exits 1 when the stub listing shows a `password` slot afterwards |
| 7 | `grep -c avahi bin/.local/bin/check-drift`, and the pull request quotes the `G1` row's Avahi line | `2` | `0` with `bluefin/etc/avahi` gone if the line reads `absent`; otherwise `2` |
| 8 | `grep -c -E '^(ConditionHost=pavilion\|After=bootc-finalize-staged.service\|ExecStop=.*hp-fix.* staged)$' bluefin/etc/systemd/system/hp-fix-staged.service` | `No such file or directory` | `3` if `T-marker` reads `fail`. The same error if it reads `pass` or is empty, and the pull request says which |
| 9 | `bash scripts/gate.sh` | `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer`, since `check-drift` is a
secrets path, the sudoers rule grants root, and `disk-key.sh` handles a key. Minutes: 75. Time clause: 150.
Model: Opus at medium. Outside input: the log's `G1` and `T-marker` rows.

### Task 7: the card, the helper's brief, and Claude's instructions

Name: move-card
Tier: ask
Files: `bluefin/DAKOTA-MOVE.md`, `bluefin/README.md`, `bluefin/move-helper-brief.md`, `bluefin/move-instructions.md`
Parent: pavilion-etc

This rewrite stands in for the laptop spec's task 6, step 2. The card follows
`~/.claude/docs/voice/written-for-people.md`, and the two briefs follow `agent-facing.md`.

| Change | What it does |
| --- | --- |
| 1 The card | `DAKOTA-MOVE.md` becomes pavilion's card: the owner's steps as a table whose first column reads `O1` to `O20`, the gates, the order, the chain starts, and the failure table, all as this spec has them. The laptop's card stays in the history |
| 2 The quick card | `README.md`'s quick card matches |
| 3 `move-helper-brief.md` | For the laptop's session, under the headings `## Second copy` (`verify --host pavilion`), `## Gate 2` (its checks, and `music-retire`'s merge on Geoff's approval), `## The log` (reading `~/move/steps.md` over SSH, writing and landing rows), and `## Gate 7` (the SSH check, and the wait after `staged: none`) |
| 4 `move-instructions.md` | For pavilion's session, under the headings `## Gate 3` to `## Gate 7`, `## Before every restart` (`hp-fix.sh staged`), `## After step 17`, and `## When it goes wrong`. Each gate section holds that gate's commands as this spec's table has them. It also says: a line for each finished step in `~/move/steps.md`; no push before step 19's sign-in; the laptop's key put back in `~/.ssh/authorized_keys` if the restore, which rewrites `.ssh`, dropped it; the four Flatpaks to remove; and the lifecycle rule on `pavilion/$DATE/`. It names vaults and never an item's title |
| 5 Lessons | Every row of the evidence file's lessons table that names the card or the instructions is folded in |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `for n in $(seq 1 20); do grep -q "^\| O$n \|" bluefin/DAKOTA-MOVE.md \|\| echo "missing O$n"; done` | 20 lines | nothing |
| 2 | `grep -c -x -E '## (Gate [3-7]\|Before every restart\|After step 17\|When it goes wrong)' bluefin/move-instructions.md`, then `grep -c -x -E '## (Second copy\|Gate 2\|The log\|Gate 7)' bluefin/move-helper-brief.md` | `No such file or directory`, twice | `8`, then `4`, and the reviewer reads that no section is empty |
| 3 | For each of these strings, `grep -q -F` on `bluefin/move-instructions.md`, printing the string on a miss: `hp-fix.sh check`, `hp-fix.sh staged`, `check --digest`, `bootc status`, `bootc switch`, `bootc rollback`, `bootc upgrade`, `disk-key.sh enroll`, `disk-key.sh test`, `disk-key.sh drop-installer`, `falling back`, `1660 super`, `restore --host pavilion`, `BOOTSTRAP_HOLD_GDM=1`, `solasta-mods.sh place --wait`, `solasta-mods.sh check`, `gh auth status`, `check-drift`, `move-kit.sh wipe`, `move-resume.sh end`, `pavilion/$DATE/ --expire-days 30` | every string | nothing |
| 4 | `grep -E 'lifecycle (add\|set)' bluefin/move-instructions.md \| grep -c -v -F 'pavilion/$DATE/'`, then `grep -c -F -e 'rclone check' -e 'move-kit.sh check' -e 'verify --host pavilion' bluefin/move-helper-brief.md` | `No such file or directory`, twice | `0`, then at least `3` |
| 5 | The reviewer reads each row of the evidence file's lessons table against the three files | not run | Each has its line, or the table's reason for leaving it out |
| 6 | `bash scripts/gate.sh` | `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for the sign-in lines.
Minutes: 75. Time clause: 150. Model: Opus at medium. No outside input.

### Task 8: the music stack leaves the repo

Name: music-retire
Tier: ask
Files: `bin/.local/bin/{fresh-tracks,artist-photos,music-backup,shanling-sync,check-drift}`, `beets/**`, `systemd/.config/systemd/user/**`, `bluefin/etc/samba/**`, `bluefin/etc/sysusers.d/music-share.conf`, `bluefin/Brewfile`, `bluefin/uv-tools.txt`, `bluefin/stow-packages.txt`, `bluefin/home-archive.sh`, `tests/**`, `scripts/check.sh`, `scripts/secrets/local-line.sh`, `secrets/registry.md`, `claude/.claude/docs/**`, `README.md`, `docs/STATUS.md`
Parent: move-card

It builds with tasks 4 to 7. Its pull request says in its first line that it merges last at gate 2 and no
sooner. Until gate 2's other lines hold, Classic pavilion runs these pieces. After that it needs none of them
for the hours before the wipe: a merge changes only the repo, and Classic doesn't run setup again. `start.sh`
clones `main` after the merge, so the new pavilion never builds them.

`PATHS`, used here and at gate 2, is
`'^bin/\.local/bin/(fresh-tracks|artist-photos|music-backup|shanling-sync)$|^beets/|^bluefin/etc/samba/|^bluefin/etc/sysusers\.d/music-share\.conf$|^systemd/\.config/systemd/user/(artist-photos|fresh-tracks|music-backup|navidrome)\.|^tests/(test_artist_photos|test_fresh_tracks|test_music_backup|test_shanling_sync)|^tests/fixtures/artist-photos/'`.

| Change | What it does |
| --- | --- |
| 1 The 30 files `PATHS` matches | Removed: the four scripts, the `beets` package, the Samba config and the share's sysusers file, seven unit files, five test files, and ten fixtures |
| 2 `check-drift` | Lines 334 to 349, the music share leg, go |
| 3 The manifests | `bluefin/Brewfile` lines 33 to 35, `bluefin/uv-tools.txt` lines 9 to 13, and `bluefin/stow-packages.txt` line 8 go. `Brewfile:78`, `libarchive`, stays, since `chrome-update` calls `bsdtar`, and its comment says so. `home-restore-list.txt:56` already left in task 4 |
| 4 The gate and the archive | `scripts/check.sh:149` loses the four script names and the two unit patterns. `home-archive.sh:65` loses the Samba line of its root-owned list, and `tests/home-archive.test.sh` follows |
| 5 The docs | `etc-drift.md` lines 49 to 71, the share's entry, go. `README.md:88` and `docs/STATUS.md:9` lose `beets`. `local-line.sh:12`'s comment names another reader |
| 6 The tokens | In `secrets/registry.md` and `claude/.claude/docs/cloudflare-estate/api-tokens.md`, the music bucket's tokens are marked as dubplate's to keep or revoke. `rufin-awake` and the MusicBrainz line in `bash/.bashrc` stay |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `git ls-files \| grep -c -E PATHS` | `30` | `0` |
| 2 | `find systemd/.config/systemd/user -type f \| grep -c -E 'fresh-tracks\|music-backup\|navidrome\|artist-photos'` | `7` | `0` |
| 3 | `grep -c -i -E 'music\|samba\|fresh tracks' bin/.local/bin/check-drift` | `10` | `0` |
| 4 | `grep -c -i -E 'navidrome\|beets' bluefin/Brewfile bluefin/uv-tools.txt bluefin/stow-packages.txt`, then `grep -c libarchive bluefin/Brewfile` | `2`, `2`, `1`, then `1` | `0` each, then `1` |
| 5 | `{ git grep -il -E 'fresh-tracks\|navidrome\|music-backup\|beets\|samba\|smb\.conf\|shanling-sync\|artist-photos' -- . EXCLUDES; git grep -lw Music -- . EXCLUDES; } \| sort -u`, where `EXCLUDES` is `':!docs/specs' ':!docs/plans' ':!docs/research' ':!docs/decisions' ':!docs/HISTORY.md' ':!BACKLOG-ARCHIVE.md' ':!claude/.claude/skills/*/evals' ':!docs/model-review'` | 34 files | No file outside this list: `secrets/registry.md` and `api-tokens.md` (the tokens' rows), `vps-conventions/SKILL.md` (the retired music box), and what tasks 4 to 7 added that names `~/Music` or `music-backup`: `bluefin/home-archive-exclude.txt`, `bluefin/home-survey.sh`, `tests/home-survey.test.sh`, `bluefin/move-kit.sh`, `tests/move-kit.test.sh`, `bluefin/DAKOTA-MOVE.md`, `bluefin/README.md`, `bluefin/move-helper-brief.md`, `bluefin/move-instructions.md`, `bluefin/dakota-pavilion-log.md` |
| 6 | `bash scripts/gate.sh` | `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer`, since `check-drift` and
`secrets/**` are secrets paths. Minutes: 60. Time clause: 120. Model: Opus at medium. No outside input.

### Task 9: what only Classic used

Name: classic-retire
Tier: ask
Files: `bluefin/**`, `bin/.local/bin/{check-drift,claude-as,claude-kill,update-widevine}`, `systemd/.config/systemd/user/ptyxis-spawn-.scope.d/**`, `upkeep/**`, `applications/**`, `kitty/**`, `ghostty/**`, `tests/**`, `scripts/check.sh`, `claude/.claude/CLAUDE.md`, `claude/.claude/docs/**`, `claude/.claude/skills/proton-pass/SKILL.md`, `secrets/proton-grants.tsv`, `docs/STATUS.md`, `BACKLOG.md`
Parent: none

Start C's only task. Task 3 added a second terminal, and this task retires the first.

| Change | What it does |
| --- | --- |
| 1 The log | Reads the filled log, and states its count of `X` rows in the pull request's `## Decisions`. A count above zero is the failure the intent names, reported as it is |
| 2 Layered Chromium | Removed: the `layered-packages.txt` line, `bootstrap.sh`'s `layer` path and Chromium policy drop, `update-widevine` and its two units, and the Chromium launcher. The four policy files stay, for Chrome |
| 3 Classic's branches | The Classic side of each `has_rpm_ostree` branch in `bootstrap.sh` and `check-drift` goes, with the zram drop-in, the SELinux module, and the remount mask |
| 4 Ptyxis | The Ptyxis call leaves `claude-as`, the Ptyxis pattern leaves `claude-kill`, and the Ptyxis drop-in and their test cases go |
| 5 The docs | Made true for two Dakota hosts: `claude/.claude/CLAUDE.md`'s Machine Environment lines, `bluefin/SECOND-WORKSTATION.md`, `bluefin/gnome-settings.txt`, and under `claude/.claude/docs/`: `terminal-capture.md`, `oom-defense.md`, `bluefin-admin/browsers.md`, and `bluefin-admin/etc-drift.md`. The Ptyxis comments in `kitty.conf`, the Ghostty config, `claude-block-pass`, `pass-sitting`, and `proton-pass/SKILL.md` are read, and each is fixed or left with a reason in the pull request. `SECOND-WORKSTATION.md` keeps the BIOS fault's account and points at `hp-fix.sh` |
| 6 The grants rows | `pavilion-claude`'s expiry in `secrets/proton-grants.tsv` becomes the `O5` row's value, and `docs/STATUS.md` is updated. The `pavilion-scripts` row reads `keyring`, as today |

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `for k in G1 G2 G3 G4 G6 G7 O5 T-restart T-marker T-solasta; do grep -c -F "\| $k \| pass \|" bluefin/dakota-pavilion-log.md; done`, then `grep -c -E '^. G5 . (pass\|fail) . '` on the same file, and `grep '^\|' bluefin/dakota-pavilion-log.md \| grep -c -v -E '^. ([A-Z0-9-]+ . (pass\|fail)\|Key . Verdict\|-+ . -+) . '` | `No such file or directory` | `1` ten times, or `T-marker` as `fail` with task 6's unit merged; then `1`; then `0`, so no row holds another verdict |
| 2 | `grep -v '^#' bluefin/layered-packages.txt \| grep -c .`, then `ls bin/.local/bin/update-widevine` | `1`, then the path | `0`, then `No such file or directory` |
| 3 | `grep -c has_rpm_ostree bluefin/bootstrap.sh bin/.local/bin/check-drift` | `19` in all | `0` each |
| 4 | `grep -c -i ptyxis bin/.local/bin/claude-as bin/.local/bin/claude-kill` | `2` each | `0` each |
| 5 | `ls bluefin/etc/systemd/zram-generator.conf.d bluefin/etc/selinux bluefin/etc/systemd/system/systemd-remount-fs.service 2>&1 \| grep -c 'No such'` | `0` | `3` |
| 6 | `grep -c 'Fedora 45' claude/.claude/CLAUDE.md`, then `grep -c Ptyxis claude/.claude/CLAUDE.md` | `1`, then `1` | `0`, then `0` |
| 7 | `check-drift` on each host, with the pull request quoting both outputs | Unread from the laptop for pavilion | No `x` line on either, the sudoers pair included, which #174's fix in task 6 makes readable |
| 8 | `D=$(grep -F '\| O5 \|' bluefin/dakota-pavilion-log.md \| cut -d'\|' -f4 \| tr -d ' '); [ -n "$D" ] && grep '^pavilion-claude' secrets/proton-grants.tsv \| grep -c -F "$D"` | exit 1 with nothing printed | `9`: every `pavilion-claude` row carries the logged date, which is the whole of the `O5` row's value |
| 9 | `bash scripts/gate.sh` | `gate exit: 1` on thinkpad-x1, until `hp-fix` merges | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`, then `standards:web-auth-security-reviewer` for `check-drift` and the
grants row. Minutes: 90. Time clause: 180. Model: Opus at medium. Outside input: the filled log, whose `G7`
row the builder reads as `pass` before it starts.

## Calls Claude made

| Call | Why |
| --- | --- |
| Three chain starts, A, B, and C, with `home-survey` and `classic-retire` at `Parent: none` | A tick launches a child when its parent merges and reads no log row, so the waits on gate 1, the rehearsal, and gate 7 can't be `Parent:` lines. Geoff is asked before each start |
| Each start's prompt names the tasks it may launch | "Chains" has no rule that limits a start to some tasks, and three tasks here have no parent. A sentence in the prompt is the smallest fix; a task list for `--tab` would be new tooling |
| Starts A and B open with `claude-as chain --name`, and start C with `--tab` | `--tab` builds its own prompt and can't carry the sentence. Start C needs none, and is the tab tool's live check |
| Every check that needs a merge, a host, or `sudo` sits in the gates and the move's steps | A builder can't run them, and the session Geoff talks to can |
| The log has a verdict column of `pass` or `fail`, checked as a fixed string between its pipes | A pattern such as `.*pass` matches "password" |
| `oops=panic panic=10` joins the argument string, so any later oops on pavilion restarts it too | The unattended restarts need a crash to restart and not stall. The ruling's `panic_on_oops=1` is a sysctl name. `oops=panic` is the early kernel parameter with the same effect |
| The panic pair rides the same constant as the fix | One string, one check. Its limit is in the failure table: an entry without the string has no panic pair either |
| `hp-fix.sh` finds an ESP by GPT type and never calls `bootctl` | `bootctl -p` finds no ESP on Dakota, and `set-default` would write the laptop's firmware variables |
| `installed` waits on the installer's finish marker, excludes the stick by its recorded serial, and removes the copied live entry | The installer moves the live root mid-install, so `findmnt` can't name the stick, and it copies the stick's ESP, HP entry and default included |
| `staged` edits `loader/entries.staged/` as well, found by digest | bootc swaps that folder in at shutdown, so an edit to `loader/entries/` alone is lost for the new deployment |
| A boot's digest is read from `/proc/cmdline` by `check --digest` | `bootc status` needs root, and gate 7's last check runs over SSH with nobody logged in |
| With no update staged, gate 7 waits for pavilion's next update restart | An update cycle needs a new deployment. Only start C waits on it |
| `T-marker` may be filled by gate 7's own `staged` line | It is the same code on the machine that matters, if pavilion's update comes before the laptop's |
| The fix script adds no NVIDIA argument | Dakota's NVIDIA image supplies its own NVIDIA and `simpledrm` arguments, as the stick's entry shows |
| `bootc`'s own command is tried first, though it likely refuses today | It becomes the supported route when bootc #2161 closes, and the script then needs no change |
| The first-boot command installs Claude Code | Decision 9 left the pick open. One command is one step fewer than a separate install |
| Secure Boot stays off and TPM stays | Question 1's default: Geoff chose TPM, and Secure Boot would add a key enrollment on firmware that is already the weak point |
| Gate 3 tests the recovery key as read back from the vault, and the installer's slot is removed after gate 4 | A key is proven only from where it is stored. The installer leaves a password slot beside the TPM one, holding a key nobody saved; it goes once TPM unlock and the new key are both proven. Under question 2's other answer it stays, and Geoff's two steps are counted |
| The key's verbs are one script, `disk-key.sh`, in `pavilion-etc` | A script keeps the key out of the session's view, and that task already has the security reviewer |
| The sitting renews each agent in place and deletes nothing | `renew` keeps the grants and the name, which the grant map and both scripts build from the host. The old token dies at the renewal, so the new one is stored on Classic pavilion too and proven by a read before the bundle is written. This replaces the laptop's delete-then-create |
| The kit's order is `survey`, `archive`, `stick`, `sitting`, and the bundle goes straight to the stick | The wipe needs the stick's serial and size in the facts file, and the facts file rides the bundle |
| The stick is wiped by a full overwrite, and only when its serial and size match the record | `wipefs` leaves the bundle's blocks, and a wrong device is the costly mistake |
| Only the move's dated prefix expires | Record 0007's standing copy and `pavilion/latest` stay |
| Records 0007 and 0008 are marked superseded in five passages | The external drive, where `verify` runs, when the agents change, and Authenticator's direction differ for this move |
| Gate 2 proves the music by `rclone check` and a run time, and dubplate by its library on orpheus | A unit's `Result` and a status file's wording prove nothing about the files |
| Solasta's pieces are placed after owner step 17 and the download | The game isn't there at gate 6, and Steam's sign-in is a closing step |
| Gate 6 reads "no files under `~/Music`" | The empty XDG folder may stay |
| `libarchive` stays in the Brewfile | `chrome-update` calls `bsdtar` |
| Task 8's allowed remaining files are listed in its done item | The builder doesn't choose them |
| #174's first half is folded into `pavilion-etc` | Without it gate 7's `check-drift` line can't pass on the sudoers file |
| The sudoers file gets a rule for each home spelling | Both paths are real on Dakota, and `sudo` matches the path as typed |
| Nine tasks, against the laptop's six | Three lands-now pieces carry the three least-proven assumptions, one removal merges at gate 2, the other follows the move, and no task passes 90 minutes |
| `music-retire` merges at gate 2, before the wipe, where the brief has it wait on the wipe | Once gate 2's other lines hold, Classic pavilion needs nothing from the music pieces, and a merge changes only the repo. Install day then needs no approval and no laptop at hand, and setup can't rebuild them |
| Merge approvals and chain-start answers are outside the owner-step count | They are the process every spec has, and the count is the move's own work |
| Ten owner steps after the install, where the brief said about seven | Its seven, the login and Wi-Fi it names beside them, and the GitHub device code |
| Pruning excludes and never deletes | The installer erases the disk, and a delete in a synced folder would reach the laptop |
| Geoff's `keep` and `drop` answers live in a host file that rides with the archive | A repo list would need a pull request in the middle of the sitting |
| The Wi-Fi password stays out of the bundle | Opening the bundle needs `age`, and installing `age` needs the network |
| No GitHub token rides the bundle, though the brief's decision 5 lists one | The token was Claude's default; Geoff's one choice in that list was the account password. The laptop's session writes and lands the log's rows, and pavilion clones the public repo over HTTPS, so pavilion needs no GitHub credential before step 19's device code. That is one owner step and one secret fewer |
| Pavilion's session records its steps in `~/move/steps.md`, which the laptop's session reads over SSH | Pavilion can't push before step 19, and a restarted session finds its place in that file |
| The password file is a plain 0600 file, with no TPM-bound credential | With auto-login on, whoever holds the running machine can decrypt either |
| No password change is asked for after the move | The file sat inside LUKS for the move's length. Geoff can change it anyway |
| `start.sh` enables `sshd` for the laptop's key, which reaches pavilion in the `verified-by` marker | Gate 7's last check has to run while nobody is logged in. The marker needs no new channel between the hosts |
| Auto-login goes on by installing the laptop's GDM file, and off when gate 7 runs setup's GDM drop without the hold | Both files are already in the repo |
| The ISO gate 1 tested is the ISO that installs | A newer ISO would be untested on this firmware. Updates follow the install |
| Pavilion lands on the stream the laptop runs on move day | Two hosts on one stream share one set of surprises |
| `shanling-sync` goes with the music pieces, and `rufin-awake` stays | The first mirrors `~/Music`, which no host will hold. The second reads nothing under it |
| The music bucket and its tokens are left to dubplate | The bucket is its library's offsite copy |
| `chromium-launch` and `chromium-shot` keep their names | Both already start whatever `dev-browser` picks |
| The Ghostty port waits only on `hp-fix`, beside `move-resume` | The laptop lacks the chain tab and the memory cap today, and the two tasks share no file |
| Task 1 mends the gate's `claude-refs` leg with the check's `host-ok` marker | The gate exits 1 on Dakota today, so no builder there could finish. The laptop's log row 13 left the fix open, and a host-aware check would be new machinery |
| Synced Claude memory folders keep their `-var-home-` names, and pavilion gets the laptop's local links | `setup_claude_project_links` already does this on Dakota |
| The four Flatpaks `docs/STATUS.md` lists are removed by the instructions | They are already out of the manifest |
