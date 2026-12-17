# The Dakota move

This card moves `thinkpad-x1` from Bluefin Classic to Dakota and carries its home across. It follows the spec
`docs/specs/2026-12-14-dakota-laptop-design.md`, which holds the reasons. The owner follows it with their own
credentials. A Claude session on the laptop follows it from the start prompt at the end of this card.

Each step names who does it. "The owner" is the person whose machine this is. "Claude" is the session the owner
starts at key path step 5. `AGE_PUBKEY` is the public key `scripts/secrets/` holds. `DIR` is the archive's folder
on the drive, and `DEVICE` is the disk `lsblk -o PATH,FSTYPE` marks `crypto_LUKS`. Every step and every miss goes
in the log, `bluefin/dakota-move-log.md`, with no item title, no username, and no secret. If the session dies before the
restart, the owner runs `cd ~ && claude --resume dakota-move --permission-mode auto --disallowedTools 'Bash(pass-cli *)' 'Bash(secret-tool lookup *)' 'Bash(secret-tool search *)' 'Bash(keyctl *)' 'Bash(wl-paste *)' 'Read(//dev/shm/**)' 'Grep(//dev/shm/**)' 'Read(~/.local/share/proton-pass-cli/**)'`, or the same with `--continue` in place of `--resume dakota-move` if that finds no session; after it, the same with `--chrome`. The session
reads the log first, and the restore and setup are both safe to run again.

## The key's path

| Step | Where | Who | Action | If it fails |
| --- | --- | --- | --- | --- |
| 1 | pavilion, before the wipe | Claude, then the owner | Claude runs `shred -u /dev/shm/.age-key-$(id -u)`, so the key cache is empty, then `~/.dotfiles/bluefin/home-archive.sh verify --host thinkpad-x1`, which must fetch the key through Proton to decrypt. `ws-pass-key --status` prints `path=proton`. The owner then, in a plain terminal on pavilion and never the Claude session, types the paper copy at `read -rs K`, runs `printf '%s\n' "$K" | age-keygen -y; unset K`, and sees it print `AGE_PUBKEY`'s value, so the key touches no file and no screen | Stop. The key isn't proven off the laptop |
| 2 | pavilion | The owner | Proton's second factor is a code in Authenticator, which pavilion holds since move step 1. In a private browser window on pavilion the owner signs in to Proton with the password and the code pavilion's Authenticator shows, then signs out, and unlocks Proton Pass there | Stop before the wipe. Pavilion's code isn't proven against Proton |
| 3 | installer | The owner | Picks "With a passphrase" under "Unlock at Startup" | None |
| 4 | installer's final page | The owner | Types the recovery key into a new Proton Pass item on pavilion, in vault `Proton recovery`, titled `thinkpad-x1 disk recovery key`, and reads it back against the screen before leaving the page. No agent opens that vault. The QR code is no use without a phone | After leaving the page the key is gone: the owner enrolls a new one with `sudo systemd-cryptenroll --wipe-slot=recovery --recovery-key DEVICE`, in a window Claude opens as at step 6, since it prints the key |
| 5 | first boot | The owner | Signs in, joins Wi-Fi, waits for the update `dakota-nvidia-switch.timer` starts, and restarts. In Ghostty: `brew install --cask claude-code@latest`, then `cd ~ && claude --name dakota-move --permission-mode auto --disallowedTools 'Bash(pass-cli *)' 'Bash(secret-tool lookup *)' 'Bash(secret-tool search *)' 'Bash(keyctl *)' 'Bash(wl-paste *)' 'Read(//dev/shm/**)' 'Grep(//dev/shm/**)' 'Read(~/.local/share/proton-pass-cli/**)'`. The repo's guard hooks arrive only with step 13's setup. Until the restart these deny rules and the start prompt's rules are the only guard, and they catch the plain forms only; a resume drops them unless it passes the same flags. Logs in to Claude and pastes the start prompt, copied from this card on the repo's GitHub page | `uupd` hasn't run: `sudo systemctl start uupd.service`. `brew` not found: wait for `brew-setup.service` and open a new window. The cask fails: stop and fix Homebrew, which setup needs too. Never the native installer, which `setup` warns against. A fresh sign-in that doesn't offer `auto`: the owner picks another mode and approves commands until sitting two |
| 6 | Claude session, in `~` | Claude | Checks that `echo $HOME` prints `/home/glw907`. Runs `git clone https://github.com/glw907/workstation.git ~/.dotfiles`; `brew install stow gh proton-pass-cli age`; `brew pin proton-pass-cli`, as the Brewfile's comment asks; `brew install zenity`, `brew install libsecret`, `brew install zstd`, or `brew install wl-clipboard` where `command -v zenity`, `command -v secret-tool`, `command -v zstd`, or `command -v wl-copy` finds nothing; `mkdir -p ~/.local/bin ~/.local/share`; `stow -d ~/.dotfiles -t ~ bin`. Starts the log. Its shell predates `~/.local/bin` and the stowed `.bashrc`, so every later command runs as `PATH="$HOME/.local/bin:$PATH" SUDO_ASKPASS="$HOME/.local/bin/claude-askpass" COMMAND`, or, in a call that chains commands, after `export` of both at its top. Each window it opens for the owner is opened by `D=$(mktemp -d -p /dev/shm) && echo "$D" && setsid -f ghostty -e env PATH="$HOME/.local/bin:$PATH" SUDO_ASKPASS="$HOME/.local/bin/claude-askpass" PROTON_PASS_SESSION_DIR="$D" HISTFILE=/dev/null bash`, with a fresh `D` for each window, so the window leans on nothing a running Ghostty passes on | Each is retried alone. Nothing here takes a secret. If `echo $HOME` prints `/var/home/glw907`, the project folders already match, setup makes no link, and the log says so |
| 7 | sitting one | The owner, at Claude's word | Claude lists the sitting's items, steps 7 to 11, then walks them in order and confirms each with a check that reads no secret. The owner plugs in the drive. Claude checks that it mounts (`findmnt -T DIR`) and that `ls DIR` lists the chunks and `manifest.txt.age`. Claude runs `claude-sudo-setup`, whose dialog takes the sudo password, and checks it with `sudo -A true` | A wrong password: the dialog again. A `sudo -A true` that fails: the owner runs `~/.dotfiles/bluefin/home-archive.sh restore --from DIR` at step 12 and `~/.dotfiles/bluefin/bootstrap.sh setup` at step 13 in a Ghostty window Claude opens as at step 6, where plain `sudo` asks the owner, and the log says so. A drive that doesn't mount or list: pavilion pushes its kept copy before the sitting ends, since the laptop's SSH key is inside the archive. The owner reads out pavilion's address from `hostname -I` on pavilion. Claude runs `sudo -A ssh-keygen -A` and `sudo -A /usr/sbin/sshd -o AllowUsers=glw907@PAVILION_IP -o PermitRootLogin=no -o PidFile=/run/sshd-move.pid`, so only pavilion may sign in, and reads out the laptop's address from `hostname -I` and its host key's fingerprint from `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`. The owner, in a terminal on pavilion, runs `ssh-keygen -R ADDRESS`, then `rsync -a -e 'ssh -o HostKeyAlgorithms=ssh-ed25519' ~/home-archive/ glw907@ADDRESS:home-archive/`, compares the fingerprint in its prompt with the one read out, and only then types the laptop password. Claude then runs `sudo -A kill "$(cat /run/sshd-move.pid)"`, logs that it stopped, and `DIR` becomes `~/home-archive`. If `sshd` won't start or refuses the password, step 12 reads R2. The log says which. A session resumed after this branch stops that `sshd` the same way if `/run/sshd-move.pid` exists |
| 8 | sitting one, in a Ghostty window Claude opens and never reads | The owner | The window holds a plain shell, opened as step 6 says. After each token or key the owner pastes or selects in it, through step 11, the owner runs `wl-copy --clear; wl-copy --primary --clear`. Claude shows each command for the owner to paste and runs no `pass-cli` command itself. First `echo "$PROTON_PASS_SESSION_DIR"`, and the owner reads out the `/dev/shm` path it prints: the Proton session lives in that folder and never in the default one. Claude never lists or reads that folder. Then `pass-cli login`, with the password and the Proton code from Authenticator on pavilion. Then `pass-cli agent list`, which the owner reads: it gives the real names of the laptop's old agents, and the owner tells Claude those names for the log. Its output goes to no file | An empty path: the owner types the three lines `export PATH="$HOME/.local/bin:$PATH"`, `export SUDO_ASKPASS="$HOME/.local/bin/claude-askpass"`, and `export PROTON_PASS_SESSION_DIR="$(mktemp -d -p /dev/shm)"`, then `echo "$PROTON_PASS_SESSION_DIR"` again, and goes on. Claude removes that folder at step 11 as well as its own. A login that fails: stop. The laptop holds no credential, pavilion still works, and the age key's paper copy is the last resort. A Proton code lost after the wipe, because pavilion or its Authenticator fails: the export imports into Authenticator on any machine, with its password, which the owner keeps in their head for the move. Pavilion's `~/Documents` holds it, and so do both archive copies, which the paper key opens by hand without Proton: the owner types the key into a file under `/dev/shm`, then runs `mkdir -p ~/rescue && cat DIR/home.tar.zst.age.* | age -d -i KEYFILE | zstd -d | tar -x -C ~/rescue` and `shred -u KEYFILE`. Past that only Proton's own account recovery is left, so the install waits for gate 2's Authenticator row |
| 9 | same window | The owner | If the list has no `thinkpad-x1-scripts`: `pass-cli agent create thinkpad-x1-scripts --expiration 3m --vault "Age key"`, then `ws-pass-key --store`, pasting the token into its dialog. If it has one, the grant map is its record: `pass-cli agent delete thinkpad-x1-scripts` first, then the same two commands. No agent is renewed in place. Claude checks that `ws-pass-key --status`, which reads only the keyring, prints `path=proton host=thinkpad-x1`. That shows a token is stored, and step 11's last check proves it | The token shows once. If it is lost, delete the agent and create it again |
| 10 | same window | The owner | The same branch for `thinkpad-x1-claude`: `pass-cli agent create thinkpad-x1-claude --expiration 3m`, the name exact, since `pass-access` and `check-drift` build it from the host. Then one `pass-cli agent access grant thinkpad-x1-claude --vault-name "V" --role editor` for each of the nine vaults the grant map lists for `thinkpad-claude`: the five technical ones (`Infrastructure`, `Projects`, `ASC`, `Test accounts`, `Age key`) and four personal ones. Claude prints the nine from the map with `awk -F'\t' '$1 == "thinkpad-claude" { printf "pass-cli agent access grant thinkpad-x1-claude --vault-name \"%s\" --role editor\n", $2 }' ~/.dotfiles/secrets/proton-grants.tsv` for the owner to paste, and logs only their count. `Proton recovery` gets no grant. Then `secret-tool store --label "Proton Pass claude agent" service proton-pass-agent-claude host thinkpad-x1`, pasting the token at its prompt. The owner tells Claude the expiry date for the log. Claude checks that `claude-pass --status` prints `path=proton` | As step 9. Gate 3's `check-drift` names any vault granted wrong or missed, and a step 13 sign-in whose vault lacks its grant waits for sitting two |
| 11 | same window, then pavilion | The owner | The recovery key's test: `sudo cryptsetup open --test-passphrase DEVICE && touch /dev/shm/luks-ok`, with `DEVICE` the path Claude reads out. The owner types the key from pavilion's Proton Pass, or copies it from this window's `pass-cli` session. Then `gh auth login --hostname github.com --git-protocol https --web --scopes workflow`, typing its one-time code at `github.com/login/device` on pavilion, where the owner is signed in. Then, in a terminal on pavilion, with `DATE` the archive's date that `upload` printed, the owner reads out four counts for gate 4: `find ~/Documents -type f \| wc -l`, `find ~/Documents -type f -newermt DATE \| wc -l`, `find ~/.claude/projects -path '*/memory/*' -type f \| wc -l`, and `find ~/.claude/projects -path '*/memory/*' -type f -newermt DATE \| wc -l`. Claude checks that `/dev/shm/luks-ok` exists and that `gh auth status` passes and names the keyring as the token's store, not a file. Then it proves both tokens while the owner's session can still mend them, since the keyring checks of steps 9 and 10 pass on a mis-pasted token: `ws-pass-key` fills the key cache, and `age-keygen -y /dev/shm/.age-key-$(id -u)` prints `AGE_PUBKEY`'s value; then `claude-pass item list --vault-name Infrastructure >/dev/null` exits 0, its titles discarded. Last, the owner types `pass-cli logout` and closes the window, and Claude runs `rm -rf` on the session folder, so no full-account session is left through the unattended steps | Each is retried alone; a `gh` sign-in that stored its token in a file runs `gh auth logout --hostname github.com` before the retry. A recovery key that fails: step 4's branch. A token that fails: its agent is deleted and made again by step 9 or 10, before the logout. A window closed before `pass-cli logout`: the owner ends that session from Proton's web session list on pavilion. Throttled: step 12's branch |
| 12 | unattended | Claude | `~/.dotfiles/bluefin/home-archive.sh restore --from DIR`. When the drive failed step 7's check, `DIR` is the copy pavilion pushed in sitting one. Plain `~/.dotfiles/bluefin/home-archive.sh restore`, reading R2, is the last resort, and the only other source open with nobody there. Either way the key comes from Proton through `ws-pass-key` and lands in `/dev/shm`, where step 11 already put it; `age-keygen -y` must equal `AGE_PUBKEY`; `scripts/secrets/sync.sh --local` fills `~/.local/secrets`; then the list is extracted. It exits 1 if a listed path didn't come back. Of `.config/gh` the list takes only `config.yml`, so step 11's sign-in stands | Throttled: wait 25 minutes, then space calls 150 seconds. A mismatch shreds the cached key and extracts nothing. A chunk that fails its hash: R2, the one source that needs nobody. R2 needs `npx`, which a bare Dakota lacks: `brew install mise`, then `mise exec node@lts -- ~/.dotfiles/bluefin/home-archive.sh restore`, then step 13 unchanged. If mise can't fetch Node: `brew install node`, then `~/.dotfiles/bluefin/home-archive.sh restore`. The restore comes before setup on every branch: a setup run first would fold `~/.config/autostart` into a link that the restore then writes through into the repo, and would clone repos under `~/Projects` that the restore then lands on |
| 13 | unattended | Claude | First the counts: it logs the laptop's four `find` counts of step 11 beside pavilion's. Syncthing may start when each laptop total lies between pavilion's total less its newer files and pavilion's total; otherwise the one setup run carries `BOOTSTRAP_HOLD_SYNCTHING=1`, and the question goes to sitting two. It moves aside any real folder named `agents`, `docs`, `output-styles`, `rules`, `skills`, or `tooling` in `~/.claude`, which a first launch can create and stow links whole: `for n in agents docs output-styles rules skills tooling; do p="$HOME/.claude/$n"; if [[ -d $p && ! -L $p ]]; then mv "$p" "$p.pre-move"; fi; done`. Then `~/.dotfiles/bluefin/bootstrap.sh setup`, once, with the hold in front when the counts call for it: it calls `sudo -A`, makes the project links, builds `term-headless`, and starts Syncthing last. Then the three app sign-ins, which are Claude's: Online Accounts for contacts and calendars first, because Hylki reads its address books; then Hylki's mail account; then sportsyou. "Step 13's sign-ins" below gives each route's commands in full. Each reads its credential with `claude-pass` into a `/dev/shm` folder it removes after use, never onto the screen, into an argument, or into the log. Online Accounts takes `AddAccount` and a keyring entry in the format its source writes; Hylki takes a keyring entry in the format its source writes; sportsyou takes a browser Claude drives on the `sportsyou` window's profile folder, since Claude in Chrome can't fill that window. Every Proton call of this step, the reads and the gate checks alike, runs 150 seconds after the last. The log holds each route and its result, with no item title and no username. A sign-in that needs the owner's hands waits for sitting two: a second factor, a route that fails, or a command the permission check refuses. Then every check of gates 3, 3a, and 4 that needs nobody, with `mise exec --` before a command that needs Node, which the shell's `PATH` lacks until the restart. It writes each result to the log and asks the owner to restart | Setup names each failed step; the session fixes it and runs setup again. A sign-in that fails is tried once, logged, and left for step 15, since a repeat can lock the account |
| 14 | sitting two, after the restart | The owner | Types the login keyring's password when asked. In Ghostty: `cd ~ && claude --resume dakota-move --chrome`. A session started without `--chrome` doesn't write Chrome's native-host file (`SECOND-WORKSTATION.md`), and gate 4's claude-in-chrome check would fail. Claude lists the sitting's items and runs `claude-sudo-setup` again, since the restart emptied its cache | No session by that name: `cd ~ && claude --continue --chrome`. The log carries the state either way |
| 15 | sitting two | The owner, with Claude checking each | Restores the export into Authenticator and compares every code with pavilion's. Opens Zen, whose restored profile carries the Proton Pass extension, and unlocks it. Adds the Claude extension to Chrome's fresh `Default` profile and signs in. Then any of step 13's three app sign-ins the log shows unfinished, Online Accounts before Hylki: Claude opens the app's sign-in screen (`gnome-control-center online-accounts`, Hylki, or `sportsyou`) and makes a fresh `S`, reads that app's item into it as step 13 does, 150 seconds after the last Proton call, and runs the app's block again, and the owner supplies what needs their hands, such as a second factor, or fills the whole form from Proton Pass. Nothing types a secret into a window. Accepts the trust prompt once in `~/.dotfiles` and in each repo under `~/Projects`, which Claude lists: the rebuilt `.claude.json` asks again, and `claude --bg` refuses an untrusted folder. Looks over the terminal. Has a pavilion session confirm gate 4's memory check. Decides a held Syncthing start; Claude then runs `~/.dotfiles/bluefin/bootstrap.sh setup` without the hold. In a window Claude opens as at step 6, with a new session folder, after a fresh `pass-cli login`, runs `pass-cli agent delete NAME` for each old agent the log names, then `pass-cli agent list`, then `pass-cli logout`, and Claude runs `rm -rf` on the folder. Deletes the Authenticator export from `~/Documents` | The owner signs in to the extension again. Every other item has its gate row's branch |

### Step 13's sign-ins

Claude runs each block below in one Bash call, since its shell keeps no variable from one call to the next. The
blocks share one folder, made once with `umask 077; mktemp -d -p /dev/shm`, whose path Claude puts in `S`. A secret
moves only through a pipe or a file in `S`. Claude prints no field of an item and passes no password or token as an argument (a username or address goes to `AddAccount` and `secret-tool` as an attribute, which those calls require), and
each block removes its item when it ends. When the three are done or left for sitting two, Claude runs
`rm -rf` on the folder by its path, since `S` doesn't outlive a call, and checks it is gone. Claude never reads
`err` or `goa-err`; it logs a block's exit status, and the folder's removal takes them. Each format below comes from the app's
source, read at the version named; none comes from an old keyring entry.

Claude first finds the three items. It lists the vaults the grant map gives `thinkpad-claude`, the four personal
ones first, one call each, 150 seconds apart, and stops once it has all three:

```bash
umask 077
CLAUDE_PASS_REASON="dakota-move step 13: find the app sign-ins" \
  claude-pass item list --vault-name "V" --output json \
  | jq -r '[(.items // .)[] | select((.state // "Active") == "Active")] | .[]
      | "\(.id // .item_id)\t\(.content.title // .title)"' 2>/dev/null
```

The titles show in the session and never reach the log. For each app's item, Claude reads it into `S` once,
150 seconds after the last call, as `goa.json`, `hylki.json`, or `sy.json`:

```bash
umask 077
CLAUDE_PASS_REASON="dakota-move step 13: sign in one app" \
  claude-pass item view --vault-name="V" --item-id="ID" --output json > "${S:?}/goa.json"
```

#### Online Accounts, by `AddAccount` and its keyring entry

GNOME Online Accounts 3.58 stores a WebDAV account's secret in the default collection under the schema
`org.gnome.OnlineAccounts`, with the attribute `goa-identity` set to `webdav:gen0:ID`, where `ID` is the account's
id. The secret is the printed GVariant `{'password': <'SECRET'>}` (`goa_utils_store_credentials_for_id_sync`).
`AddAccount` with no credentials writes the account and no keyring entry. The server's CalDAV and CardDAV
addresses come from its `.well-known` redirects (RFC 6764), so the card names no server:

```bash
set -o pipefail; [[ ${S:?} == /dev/shm/* && -d $S && ! -L $S ]] && cd "$S" || exit 1; umask 077
trap 'rm -f goa.json' EXIT
field() { jq -r "[.. | objects | $1 | strings | select(length > 0)][0] // empty" goa.json 2>>err; }
user=$(field '(.username?, .email?)'); url=$(field '.urls? | arrays | .[]')
host=${url#*://}; host=${host%%/*}
[[ -n $user && -n $host && -n $(field '.password?') ]] || { echo "item lacks a field: sitting two" >&2; exit 1; }
[[ $host =~ ^[A-Za-z0-9.-]+$ ]] || { echo "odd host: sitting two" >&2; exit 1; }
wk() { curl -q -s --proto =https --max-time 10 -o /dev/null -w '%{redirect_url}' "https://$host/.well-known/$1"; }
ok() {
  [[ $1 =~ ^https://([A-Za-z0-9.-]+)(:[0-9]+)?/[A-Za-z0-9._~/%-]*$ ]] || return 1
  [[ ${BASH_REMATCH[1]} == "$host" || ${BASH_REMATCH[1]} == *".$host" ]]
}
cal=$(wk caldav); card=$(wk carddav)
ok "$cal" && ok "$card" || { echo "no .well-known redirect on the item's domain over https: sitting two" >&2; exit 1; }
pres=$user; [[ $pres == *@* ]] || pres="$user@$host"
id=$(gdbus call --session --dest org.gnome.OnlineAccounts --object-path /org/gnome/OnlineAccounts/Manager \
  --method org.gnome.OnlineAccounts.Manager.AddAccount webdav "$user" "$pres" '@a{sv} {}' 2>>err \
  "{'Uri': 'https://$host', 'CalendarEnabled': 'true', 'CalDavUri': '$cal', 'ContactsEnabled': 'true', 'CardDavUri': '$card', 'FilesEnabled': 'false', 'AcceptSslErrors': 'false'}" \
  | sed -n "s|.*/org/gnome/OnlineAccounts/Accounts/\([^']*\)'.*|\1|p")
[[ -n $id ]] || { echo "AddAccount failed: sitting two" >&2; exit 1; }
jq -j '[.. | objects | .password? | strings | select(length > 0)][0]' goa.json 2>>err \
  | sed -e "s/[\\\\']/\\\\&/g" -e "1s/^/{'password': <'/" -e "\$s/\$/'>}/" \
  | secret-tool store --label "GOA webdav credentials for identity $id" \
      xdg:schema org.gnome.OnlineAccounts goa-identity "webdav:gen0:$id" \
  || { echo "store failed: sitting two" >&2; exit 1; }
acct=/org/gnome/OnlineAccounts/Accounts/$id
if gdbus call --session --dest org.gnome.OnlineAccounts --object-path "$acct" \
     --method org.gnome.OnlineAccounts.Account.EnsureCredentials >/dev/null 2>"$S/goa-err"; then
  echo "online accounts: signed in"
else
  gdbus call --session --dest org.gnome.OnlineAccounts --object-path "$acct" \
    --method org.gnome.OnlineAccounts.Account.Remove >/dev/null 2>&1
  secret-tool clear goa-identity "webdav:gen0:$id"
  echo "online accounts: refused; removed, left for sitting two" >&2
  exit 1
fi
```

`EnsureCredentials` signs in to the server, and its error names the username, so the error goes to a file in `S`
and never to the screen, as do `AddAccount`'s and `jq`'s errors, in `err`. The CalDAV and CardDAV addresses are
used only when each is an `https` address with no user part on the item's host or a host under it. Gate 4's
`GetManagedObjects` count then prints `1`. On a miss, step 15 adds the account in
Settings with nothing left over from this try.

#### Hylki, by its keyring entry

Hylki 2.0.0 keeps its account in `~/.var/app/co.hyprlab.Hylki/config/hylki/accounts.toml`, which the restore
brings back, and its password in the keyring through the Rust `keyring` crate v3: the secret is the plain
password, under the attributes `application rust-keyring`, `service co.hyprlab.Hylki`, `target default`, and
`username`, set to the account's email (`src/config/secrets.rs`, `store_password`). The account uses no OAuth and
no separate SMTP password, so this one entry is all it reads:

```bash
set -o pipefail; [[ ${S:?} == /dev/shm/* && -d $S && ! -L $S ]] && cd "$S" || exit 1; umask 077
trap 'rm -f hylki.json' EXIT
toml=~/.var/app/co.hyprlab.Hylki/config/hylki/accounts.toml
[[ $(grep -c '^email *=' "$toml") == 1 ]] || { echo "not one account: sitting two" >&2; exit 1; }
email=$(sed -n 's/^email *= *"\(.*\)"$/\1/p' "$toml")
grep -q 'org.freedesktop.secrets' < <(flatpak info --show-permissions co.hyprlab.Hylki) \
  || { echo "Hylki can't reach the keyring: sitting two" >&2; exit 1; }
flatpak kill co.hyprlab.Hylki 2>/dev/null
[[ -n $(jq -r '[.. | objects | .password? | strings | select(length > 0)][0] // empty' hylki.json 2>>err | head -c1) ]] \
  || { echo "no password field: sitting two" >&2; exit 1; }
jq -j '[.. | objects | .password? | strings | select(length > 0)][0]' hylki.json 2>>err \
  | secret-tool store --label "$email@co.hyprlab.Hylki:default (keyring v3.6.3)" \
      application rust-keyring service co.hyprlab.Hylki target default username "$email"
```

Gate 4's `busctl` count then prints `1`. Hylki may ask about its message cache the first time it opens, since the
key that encrypted the cache stayed in the old keyring. That question waits for sitting two, and the log says it
came.

#### sportsyou, by a browser on its profile folder

The `sportsyou` window keeps its sign-in in `~/.local/share/sportsyou-chromium`, with its cookies under the keyring's key, and its script seeds that folder's
`Default/Preferences` on a first run. Claude seeds it the same way, then drives Chrome on the folder with
`playwright-core` 1.66.0, installed in `S` without its install scripts and gone with it. Playwright's own
`--password-store=basic` is dropped, so the cookies it writes are encrypted as the window's are. The window must be closed while the browser runs:

```bash
set -o pipefail; [[ ${S:?} == /dev/shm/* && -d $S && ! -L $S ]] && cd "$S" || exit 1; umask 077
trap 'rm -f "${S:?}/sy.json"' EXIT
profile="$HOME/.local/share/sportsyou-chromium"
pgrep -f -- "--user-data-dir=$profile" >/dev/null && { echo "the sportsyou window is open: sitting two" >&2; exit 1; }
if [[ ! -e "$profile/Default/Preferences" ]]; then
  mkdir -p "$profile/Default"
  printf '%s\n' '{"profile":{"content_settings":{"exceptions":{"notifications":{"https://sportsyou.com:443,*":{"setting":1}}}}}}' \
    > "$profile/Default/Preferences"
fi
mkdir sy && cd sy && mise exec node@lts -- npm install --silent --ignore-scripts playwright-core@1.66.0 || exit 1
cat > login.mjs <<'JS'
import { chromium } from 'playwright-core';
import { readFileSync } from 'node:fs';
const [user, pass] = readFileSync(0, 'utf8').split('\n');
const ctx = await chromium.launchPersistentContext(process.argv[2], {
  executablePath: process.argv[3], headless: false, chromiumSandbox: true,
  ignoreDefaultArgs: ['--password-store=basic', '--use-mock-keychain'], args: ['--password-store=gnome-libsecret'],
});
// Playwright's errors quote a filled value, so every failure prints a fixed line and nothing else.
const onSite = (page) => {
  const u = new URL(page.url()), h = u.hostname;
  if (u.protocol !== 'https:' || (h !== 'sportsyou.com' && !h.endsWith('.sportsyou.com'))) throw new Error('off site');
};
try {
  if (!user || !pass) throw new Error('empty field');
  const page = ctx.pages()[0] ?? await ctx.newPage();
  await page.goto('https://sportsyou.com/login/');
  onSite(page);
  await page.locator('input[type=email], input[name*=email i]').first().fill(user, { timeout: 10000 });
  onSite(page);
  const pw = page.locator('input[type=password]').first();
  await pw.fill(pass, { timeout: 10000 });
  await pw.press('Enter');
  await page.waitForURL((u) => !u.pathname.startsWith('/login'), { timeout: 30000 });
  console.log('sportsyou: signed in');
} catch {
  console.error('sportsyou: not signed in; left for sitting two');
  process.exitCode = 1;
}
await ctx.close().catch(() => {});
JS
jq -j '([.. | objects | (.username?, .email?) | strings | select(length > 0)][0] // ""), "\n",
       ([.. | objects | .password? | strings][0] // "")' ../sy.json 2>>../err \
  | mise exec node@lts -- node login.mjs "$profile" "$HOME/.local/bin/dev-browser" 2>>../err
```

A page that asks for a code, or a form these selectors miss, ends on the sign-in page and waits for sitting two.
sportsyou has no gate test that reads no secret, so the owner looks at the feed in sitting two.

## Gates

| Gate | Passes when | If it fails |
| --- | --- | --- |
| 1 Test boot | The laptop entry boots the live session with Secure Boot on; MokManager may ask to enroll the key from the `DAKOTA` volume | Not a failure: turn Secure Boot off, install, run `ujust enroll-secure-boot-key`, turn it on |
| 1 | The touchpad and Wi-Fi work. The reports of `sudo bash /run/media/*/PROBE/probe.sh` and `bash /run/media/*/PROBE/probe-laptop.sh DIR` show a Secret Service bus name, `/opt` and `/etc/opt` mounted `rw`, and no `rpm-ostree`; a report that exists but lacks one of the three fails the gate. The live session's keyring isn't the installed system's, so the keyring's own check waits for gate 3a | Stop. The laptop stays on Classic |
| 1 | The owner plugs the drive in, Files opens it, and the probe report holds its filesystem and a listing of the archive's folder | Not a stop. Pavilion's kept copy, pushed at key path step 7, or R2 becomes the restore's source, and the log says so |
| 2 Backup | On pavilion, with the key cache emptied first (key path step 1), `~/.dotfiles/bluefin/home-archive.sh verify --host thinkpad-x1` exits 0: chunk hashes match, the archive decrypts, the listing equals the manifest. With `main` applied there and the eight dropped formulas uninstalled (move step 4), pavilion's `check-drift` prints no `x` line | Stop before the wipe |
| 2 | On the laptop, `~/.dotfiles/bluefin/home-archive.sh verify --from DIR` exits 0 against the drive's copy, by the same three checks. It downloads nothing and writes nothing under `$HOME`, so the laptop stays frozen | Run `copy` again. A drive that still fails is left out, and the copy pavilion verified carries the move: pushed from pavilion at key path step 7, or read from R2 |
| 2 | On the laptop, `~/.dotfiles/bluefin/home-archive.sh check-list` exits 0: every restore-list entry is in the manifest, and for each one the listing's entry count equals the `find` count `create` took of the live path. The work check then finds nothing unplaced. `check-drift --work-only` shows no line for `~/.dotfiles`. In `~/.dotfiles` and every repo under `~/Projects`, `GIT_OPTIONAL_LOCKS=0 git stash list`, `GIT_OPTIONAL_LOCKS=0 git branch -vv`, `GIT_OPTIONAL_LOCKS=0 git worktree list`, and `GIT_OPTIONAL_LOCKS=0 git status --short` in each worktree show no stash, local-only branch, unpushed commit, or uncommitted file that isn't under a restored path or dropped by the owner by name | Stop |
| 2 | Authenticator on pavilion lists as many entries as the laptop's. For every entry, the Proton account's first, the owner reads the code on both screens inside one 30-second step, and the two match. Key path step 2 then passes. The Classic ISO on pavilion matches its checksum | Stop. The laptop holds the only copy of a second factor |
| 3 Install and restore | `mokutil --sb-state` reads enabled, and the disk opened with the passphrase. `/dev/shm/luks-ok` exists, which the owner's own command at key path step 11 writes only when the recovery key opens the disk. Claude never reads that item or that window. The session logs the image digest `sudo bootc status` prints, and `systemctl --failed` | Log and fix. Unfixable: reinstall from the Classic ISO that pavilion checksummed at gate 2, by the quick card in `bluefin/README.md`. `home-archive.sh restore` runs the same there, because the archive holds the whole home and the script uses no Dakota-only tool |
| 3 | `restore` exits 0, so every restore-list path came back, and every path it printed is on the list. `~/.dotfiles/bluefin/bootstrap.sh setup`, which the session runs after the restore, exits 0 and its printed checklist passes. Each of `agents`, `docs`, `output-styles`, `rules`, `skills`, and `tooling` in `~/.claude` is a link into the repo: `readlink -f ~/.claude/NAME` equals `readlink -f ~/.dotfiles/claude/.claude/NAME` for all six. On Dakota the checklist's `rpm-ostree status`, `docker`, and `restorecon` lines don't apply. `check-drift` prints no `x` line, its grant lines included, and no `!` line outside repo state. Until task 6 renames the grant map's rows, at gate 5 too, the session runs it as `T=$(mktemp -p /dev/shm) && sed -e 's/^thinkpad-claude\t/thinkpad-x1-claude\t/' -e 's/^thinkpad-scripts\t/thinkpad-x1-scripts\t/' ~/.dotfiles/secrets/proton-grants.tsv > "$T" && PASS_GRANTS="$T" check-drift; rm -f "$T"`, so step 10's nine grants are checked against the old agent's nine rows | The same |
| 3a Security | `age-keygen -y /dev/shm/.age-key-$(id -u)` prints `AGE_PUBKEY`'s value; `ws-pass-key --status` printing `path=proton` only points at that check. `~/.dotfiles/scripts/secrets/sync.sh --verify` exits 0. `claude-pass item list --vault-name Infrastructure >/dev/null` exits 0; the titles it prints are discarded, since the log lands in a public repo | The restore stops at that line, and the laptop isn't used for credentials |
| 3a | The keyring works as it does today. After a restart GDM logs `glw907` in with no prompt, as the `/etc/gdm/custom.conf` that `setup` installed says. The login keyring then asks for its password once, the owner types it, and it stays open for the session. That restart opens sitting two. After key path step 14's dialog, `sudo -k`, then `sudo -A true` works; `ssh` reaches each household server; `gh auth status` passes | The same |
| 3a | The owner restores the export into Authenticator on the laptop, and every entry's code matches pavilion's | Make a new export on pavilion and restore that. Pavilion's entries stand either way |
| 3a | Proton Pass fills a login in Zen; `chrome://policy` lists the four policy files' keys, with the password manager off. Then the owner, in key path step 15's window after a fresh `pass-cli login`, runs `pass-cli agent delete NAME` on each old laptop agent the log names (the grant map calls them `thinkpad-scripts` and `thinkpad-claude`), and a second `pass-cli agent list` shows `thinkpad-x1-scripts` and `thinkpad-x1-claude` as the laptop's only agents. The owner ends with `pass-cli logout`. The map keeps the old names until then, since it uses Proton's names, and task 6 moves its rows | The same |
| 4 Experience | Zen with its profile and theme; kitty; GNOME settings and dock; `workstation-sync --status` ok. Claude Code with its history: a session started in `~/.dotfiles` lists that project's earlier sessions under `/resume`, through the link `-home-glw907--dotfiles`. `kitty-headless-shot -c 'echo hi' shot:test` writes its PNG from the new box. No notice from `uupd` or Bazaar has appeared since first boot; one that has is turned off by its own setting and logged | Log and fix. Links that Claude Code won't follow: pause the laptop's `claude-memory` folder, log it, and task 6 decides; pavilion's copy stands |
| 4 | The terminal, against the Ptyxis dump in `docs/research/2026-12-14-dakota-laptop.md`. `xdg-terminal-exec --print-id` prints `com.mitchellh.ghostty.desktop`. `ghostty +show-config` holds `window-width = 110`, `window-height = 24`, `font-size = 11`, and the two-theme line, and `tput cols` and `tput lines` in a new window are logged beside them. `diff <(grep -v '^#' /etc/skel/.config/ghostty/config.ghostty) <(grep -v '^#' ~/.config/ghostty/config.ghostty)` shows only the five lines task 3 names. The owner sees today's colours in light and dark, a coloured prompt, a tab that keeps the title `TAB_TITLE` gave it, the dock's first entry and Ctrl+Alt+T opening Ghostty, and Super+Shift+P opening `phone-check --pause` in a new window. The session logs what `claude-as chain --tab`, `claude-kill`, and the 18 GB tab cap do without Ptyxis | Log and fix. None of it stops the move |
| 4 | Syncthing. Before setup's last step starts it, the session logs the four `find` counts of key path step 11 on the laptop beside pavilion's, and lets setup start it only by key path step 13's rule. Exactly one Syncthing runs, Homebrew's: `brew services list` shows it started, and for Dakota's own unit `systemctl --user is-enabled syncthing.service` prints `disabled` and `systemctl --user is-active syncthing.service` prints `inactive`, since its shell extension can start it without enabling it. Pavilion then shows the laptop under its old device ID, with no new device to accept. After the first scan `find ~/Documents ~/.claude/projects -name '*.sync-conflict*' \| wc -l` prints `0` on both hosts, and pavilion's counts are no lower. A memory file that a laptop session writes in `~/.dotfiles` reaches pavilion under `-var-home-glw907--dotfiles/memory`, and `ls -d ~/.claude/projects/-home-glw907*` on pavilion finds nothing, the stock session's own `-home-glw907` folder included | Stop Syncthing on the laptop with `brew services stop syncthing` and log it. Pavilion's copy stands |
| 4 | The three app sign-ins of key path steps 13 and 15. Two tests read no secret, and the session runs them after step 13. `gdbus call --session --dest org.gnome.OnlineAccounts --object-path /org/gnome/OnlineAccounts --method org.freedesktop.DBus.ObjectManager.GetManagedObjects \| grep -c account_` prints `1`; the reply names the account and goes no further than `grep`. And `for i in $(busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/aliases/default org.freedesktop.Secret.Collection Items \| tr ' ' '\n' \| tr -d '"' \| grep ^/); do busctl --user get-property org.freedesktop.secrets "$i" org.freedesktop.Secret.Item Attributes; done \| grep -c co.hyprlab.Hylki` prints `1`: it reads attributes only, where `secret-tool search` would print the secret. Neither shows that the server took the sign-in, and sportsyou has no such test. So at sitting two the owner looks: GNOME Contacts lists the server's address book, Hylki shows mail that arrived after the archive's date, and the sportsyou window shows the feed. The owner says yes or no to each, and the log holds that word alone | Log and fix. None of it stops the move |
| 4 | Chrome, after the owner adds the Claude extension to its fresh `Default` profile and signs in, with the session starting Chrome on the owner's go-ahead (the owner runs any start the permission check refuses). `dev-browser --version` prints `Google Chrome`, which covers the PNG `chromium-shot` writes. claude-in-chrome reads a tab and the Playwright MCP opens a page, and in each `navigator.userAgentData.brands` holds a brand besides `Chromium` and the placeholder; Chromium holds only those two, and the plain user agent can't tell the browsers apart. One site repo's gate and cairn-cms's fast lane pass | Log and fix. If Chrome itself fails, Playwright's own browser covers the MCP and screenshots, claude-in-chrome waits, and the owner decides whether that blocks |
| 5 After an update | After the next ordinary update and restart, `sudo bootc status` prints a different image digest from the one logged at gate 3. The same digest means no update ran, and the gate waits. Gate 3's second row, less the restore, and gate 3a's checks pass again | Roll back with `sudo bootc rollback`, log it |

## The move, in order

| Step | Who | What |
| --- | --- | --- |
| 1 | The owner, on both hosts | In Authenticator on the laptop, opens Backup & Restore in the main menu, types a password in the Aegis row's "Key / Passphrase" field under Backup, and saves the file in `~/Documents`, which Syncthing carries to pavilion. An empty field still writes a file, locked with an empty password, so the field must be filled. In Authenticator on pavilion, restores from that file with the same password. Then gate 2's Authenticator row and key path step 2. The laptop's Authenticator stays as it is until the wipe. If pavilion lacks Authenticator: `flatpak install flathub com.belmoussaoui.Authenticator`, or the owner adds each entry on pavilion by hand |
| 2 | Claude, then the owner | Runs gate 2's work check; the owner has each finding pushed or dropped by name. Two folders stay off the restore list: `household-it`'s second checkout, whose branch is gone from `origin`, once its one changed file is placed, and `puppy`, once its `notes.md` is moved to `~/Documents` |
| 3 | The owner, in a terminal | Closes Zen, runs `brew services stop syncthing`, and ends every Claude session on the laptop, then `~/.dotfiles/bluefin/home-archive.sh create`, then `~/.dotfiles/bluefin/home-archive.sh upload`. Plugs in the drive and runs `~/.dotfiles/bluefin/home-archive.sh copy DIR`, with `DIR` a folder on it. The drive needs 17 GB free and a filesystem both systems mount: exFAT or FAT32 by choice, and nothing here formats it. From `create` on the laptop is frozen. Zen and Syncthing stay stopped, and nothing changes but the probe reports on `PROBE` and the checking session's own files under `~/.claude`, which go with the disk. Any other change means a second `create`, and then `upload`, `copy`, and gate 2 again |
| 4 | A Claude session the owner starts on pavilion, once `workstation-sync` has applied `main` | Key path step 1, which runs `~/.dotfiles/bluefin/home-archive.sh verify --host thinkpad-x1`; downloads the Classic ISO and checks it. Runs `brew uninstall socat ttyd chafa pandoc git-filter-repo gofumpt hugo bats-core`, then `check-drift`, which must print no `x` line. An app its Flatpak leg names as missing is installed first, since pavilion's list of the six is unread |
| 5 | Claude on the laptop | The rest of gate 2. Then `cp ~/.dotfiles/bluefin/probe-laptop.sh /run/media/$USER/PROBE/` and `bash /run/media/$USER/PROBE/probe-laptop.sh DIR`, which writes its report under `PROBE/probe-out/` as a baseline from Classic and leaves the script on the stick for gate 1. The stick's plain `Bluefin Live` entry, copied from `PROBE/dakota-live.conf.orig`, is already its default (2026-12-14) |
| 6 | The owner | Gate 1, with the drive at hand: in the live session, `sudo bash /run/media/*/PROBE/probe.sh`, then `bash /run/media/*/PROBE/probe-laptop.sh DIR`, with no `sudo`, so it sees the session's Secret Service. Then the install: host `thinkpad-x1`, user `glw907`, passphrase unlock, Secure Boot key on. Key path steps 3 to 5 |
| 7 | Claude on Dakota, with the owner at the two sittings | Key path steps 6 to 15: the preparation; sitting one; the restore, gate 4's count comparison, setup, and the three app sign-ins, with nobody asked; the restart; sitting two. It logs the old agents' names and the expiry date as the owner gives them, finishes gates 3, 3a, and 4, and writes every step and every miss to `bluefin/dakota-move-log.md` in `~/.dotfiles` |
| 8 | Claude | After gate 5, repoints `print.sh` and `webmail-check.py` in their repos, and task 6 starts |
| 9 | The owner | Thirty days after gate 5, deletes the R2 prefix, the drive's folder, and `~/home-archive` on both hosts. Pavilion keeps Chromium until its own move |

A fix the repo needs during move step 7 lands by "Direct changes" when it qualifies; otherwise it joins task 6.

## Start prompt

The owner pastes this at key path step 5, in a session started in `~` with step 5's command and its deny rules.

```text
You are the dakota-move session on thinkpad-x1, a fresh Dakota install. Follow the card bluefin/DAKOTA-MOVE.md
from https://github.com/glw907/workstation, key path steps 6 to 15 in order, and write every step and every miss
to the log, bluefin/dakota-move-log.md, one table row each: step, what happened, miss, fix, runbook change. The
log is public: it holds no item title, no username, and no secret.

Step 6: check that echo $HOME prints /home/glw907, then git clone https://github.com/glw907/workstation.git
~/.dotfiles, install and pin the brew formulas the card names, mkdir -p ~/.local/bin ~/.local/share, and
stow -d ~/.dotfiles -t ~ bin. Your shell predates ~/.local/bin, so run every later command as
PATH="$HOME/.local/bin:$PATH" SUDO_ASKPASS="$HOME/.local/bin/claude-askpass" COMMAND. Open each window for me with
D=$(mktemp -d -p /dev/shm) && echo "$D" && setsid -f ghostty -e env PATH="$HOME/.local/bin:$PATH" SUDO_ASKPASS="$HOME/.local/bin/claude-askpass" PROTON_PASS_SESSION_DIR="$D" HISTFILE=/dev/null bash
and a fresh D, a new session folder, for each window.

Sitting one is steps 7 to 11. List its items first, then walk them in order, each with a check that reads no
secret: 7, the drive mounts and DIR lists the chunks and manifest.txt.age, then claude-sudo-setup and sudo -A
true; 8, in a window you open, I echo PROTON_PASS_SESSION_DIR and read the path out, run pass-cli login and
pass-cli agent list, and tell you the old agents' names for the log; 9, the thinkpad-x1-scripts agent and
ws-pass-key --store, then you check ws-pass-key --status; 10, the thinkpad-x1-claude agent, its nine grants from
the grant map, which you print for me, and its secret-tool store, then I give you the expiry date and you check
claude-pass --status; 11, the recovery key's test that writes /dev/shm/luks-ok, gh auth login, and the four find
counts I read out from pavilion. Sitting one ends with the two token checks: ws-pass-key fills the key cache and
age-keygen -y on it prints AGE_PUBKEY's value, then claude-pass item list --vault-name Infrastructure >/dev/null
exits 0. Then I type pass-cli logout and close the window, and you remove its session folder.

Steps 12 and 13 run with nobody there: the restore, the counts, setup once, the three app sign-ins by the card's
routes, every gate check that needs nobody, and then you ask me to restart. If this session dies before the
restart, I run cd ~ && claude --resume dakota-move --permission-mode auto --disallowedTools 'Bash(pass-cli *)' 'Bash(secret-tool lookup *)' 'Bash(secret-tool search *)' 'Bash(keyctl *)' 'Bash(wl-paste *)' 'Read(//dev/shm/**)' 'Grep(//dev/shm/**)' 'Read(~/.local/share/proton-pass-cli/**)'
(or --continue in place of --resume dakota-move), and you read the log first.

Sitting two is steps 14 and 15. After the restart I type the login keyring's password and run
cd ~ && claude --resume dakota-move --chrome, or cd ~ && claude --continue --chrome if that finds no session.
List the sitting's items and run claude-sudo-setup again; then 15: Authenticator's export restored and every code
compared, Zen's Proton Pass extension unlocked, the Claude extension added to Chrome's Default profile, any app
sign-in the log shows unfinished, the trust prompt in ~/.dotfiles and each repo under ~/Projects, the terminal,
gate 4's memory check from pavilion, a held Syncthing start, the old agents deleted in a new window after a fresh
pass-cli login and then pass-cli logout, and the export deleted from ~/Documents.

Rules for the whole move:
- You run no pass-cli command, and reach Proton only through claude-pass. You read no window you open for me and
  no session folder you make for one, and nothing under ~/.local/share/proton-pass-cli or claude-pass's own folders.
- You run no secret-tool lookup or secret-tool search, and read no agent token from the keyring.
- A credential you read through claude-pass goes to a pipe or a file under /dev/shm that you remove after use,
  never to the screen, an argument, or the log. A username may go to an argument where the card's block puts it.
- You never read the err or goa-err files in that folder; you log a block's exit status only.
- You never run the item list without its jq filter.
- A keyring entry's format comes from the app's source as the card gives it, never from an old entry.
- After each token or key I paste or select, I run wl-copy --clear; wl-copy --primary --clear.
- A step that raises a prompt mid-run, such as a second factor, a dialog, or a command the permission check
  refuses, is logged and kept for sitting two.
- Space every Proton call 150 seconds after the last. Throttled: wait 25 minutes first.
```
