#!/usr/bin/env bash
# bootstrap-dakota.test.sh: prove bluefin/bootstrap.sh takes its Dakota branch without rpm-ostree
# (BOOTSTRAP_NO_RPM_OSTREE=1) and leaves Classic as it was. Every command the script runs is a
# stub that writes one line to a log, on a PATH that holds only the stubs and the core tools, so
# no real sudo, rpm-ostree, restorecon, or gsettings is reached. The script runs from a copy of
# bluefin/, so nothing in the repo or under /etc is written.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_has() {  # assert_has <output> <fragment> <label>
  case "$1" in *"$2"*) ;; *) echo "FAIL: $3: no '$2' in: $1"; fail=1 ;; esac
}
assert_lacks() {  # assert_lacks <output> <fragment> <label>
  case "$1" in *"$2"*) echo "FAIL: $3: found '$2' in: $1"; fail=1 ;; esac
}
assert_eq() {  # assert_eq <got> <want> <label>
  if [[ "$1" != "$2" ]]; then
    echo "FAIL: $3:"
    diff <(printf '%s\n' "$2") <(printf '%s\n' "$1") | sed 's/^/  /'
    fail=1
  fi
}

# A copy of the repo's bluefin/ and the one bin script setup calls by path.
dot="$root/dot"
mkdir -p "$dot/bin/.local/bin"
cp -R bluefin "$dot/bluefin"
printf '#!/bin/sh\necho "claude-tooling-sync $*" >> "$STUB_LOG"\n' > "$dot/bin/.local/bin/claude-tooling-sync"
printf '#!/bin/sh\necho "kitty-headless-shot $*" >> "$STUB_LOG"\n' > "$dot/bin/.local/bin/kitty-headless-shot"
chmod +x "$dot/bin/.local/bin/claude-tooling-sync" "$dot/bin/.local/bin/kitty-headless-shot"
BOOT="$dot/bluefin/bootstrap.sh"

# The core tools, linked one by one so the rest of the host's PATH stays out of reach.
core="$root/core"
mkdir -p "$core"
for tool in bash sh env grep sed awk cat mkdir ln rm mv dirname basename find realpath jq sort \
    tr head tail mktemp id date diff chmod cp readlink wc cut tar sha256sum python3 tee; do
  ln -s "$(command -v "$tool")" "$core/$tool"
done

# Each stub logs its name and arguments. sudo answers the `sudo -k -A true` probe with STUB_PROBE.
stubs="$root/stubs"
mkdir -p "$stubs"
for cmd in ujust rpm-ostree flatpak brew mise uv stow git systemctl loginctl xdg-settings \
    gsettings claude chrome-update vale udevadm distrobox; do
  printf '#!/bin/sh\necho "%s $*" >> "$STUB_LOG"\n' "$cmd" > "$stubs/$cmd"
done
cat > "$stubs/sudo" <<'STUB'
#!/bin/sh
echo "sudo $*" >> "$STUB_LOG"
if [ "$1" = -k ] && [ "$2" = -A ] && [ "$3" = true ]; then exit "${STUB_PROBE:-0}"; fi
exit 0
STUB
cat > "$stubs/gh" <<'STUB'
#!/bin/sh
echo "gh $*" >> "$STUB_LOG"
if [ "$1" = auth ]; then exit "${STUB_GH_AUTH:-0}"; fi
exit 0
STUB
printf '#!/bin/sh\necho "curl $*" >> "$STUB_LOG"\nexit 1\n' > "$stubs/curl"
printf '#!/bin/sh\necho "${STUB_HOST-thinkpad-x1}"\n' > "$stubs/hostname"
mkdir -p "$root/selinux"
printf '#!/bin/sh\necho "restorecon $*" >> "$STUB_LOG"\n' > "$root/selinux/restorecon"
printf '#!/bin/sh\nexit 0\n' > "$root/askpass"
chmod +x "$stubs"/* "$root/selinux/restorecon" "$root/askpass"
printf '{"image-name": "bluefin-dx"}\n' > "$root/image-info.json"

# boot [VAR=value...] -- ARGS...: runs bootstrap.sh in a fresh HOME with the stubs. Prints its
# output and leaves the stub log in $root/log.
boot() {
  local vars=()
  while [[ "$1" != -- ]]; do vars+=("$1"); shift; done
  shift
  rm -rf "${root:?}/home" "${root:?}/log"
  mkdir -p "$root/home"
  : > "$root/log"
  env -i HOME="$root/home" USER=tester PATH="$stubs:$core" STUB_LOG="$root/log" \
    IMAGE_INFO_FILE="$root/image-info.json" GSETTINGS="$stubs/gsettings" \
    DEV_BROWSER_CHROME="$root/no-chrome" FIREFOX_IMAGE_TMPFILES="$root/no-tmpfiles" \
    "${vars[@]}" bash "$BOOT" "$@" 2>&1
}
log() { cat "$root/log"; }
# The lines the checklist prints, from its heading to its last line.
checklist() { sed -n '/^== Post-setup verification checklist ==$/,/^arrives by other means/p'; }
# The gsettings calls, less the --schemadir option, whose folder depends on the host.
gsettings_calls() { grep '^gsettings ' "$root/log" | sed -E 's/^gsettings --schemadir [^ ]+ /gsettings /'; }
# Every sudo call but the -A probe.
sudo_calls() { grep '^sudo ' "$root/log" | grep -vx 'sudo -k -A true'; }

dakota=BOOTSTRAP_NO_RPM_OSTREE=1

# devmode and layer have nothing to do on Dakota, and call nothing.
for phase in devmode layer; do
  out=$(boot "$dakota" -- "$phase"); rc=$?
  assert_eq "$rc" 0 "Dakota $phase exits 0"
  assert_has "$out" "no rpm-ostree" "Dakota $phase says why"
  assert_eq "$(log)" "" "Dakota $phase calls no command"
done

# Step lists. Classic's is today's order.
classic_steps="setup_etc_drops
setup_dx_group
setup_remove_conflicting_flatpaks
setup_flatpaks
setup_brew
setup_mise_uv
setup_stow
setup_projects_repos
setup_git_hooks
setup_vale_styles
setup_upkeep_timer
setup_kitty
setup_firefox
setup_gnome_settings
setup_verify_claude_code
setup_claude_settings
setup_syncthing"
assert_eq "$(boot -- setup --steps)" "$classic_steps" "Classic steps are today's"
assert_eq "$(log)" "" "Classic --steps runs nothing"
out=$(boot "$dakota" -- setup --steps)
assert_eq "$(log)" "" "Dakota --steps runs nothing"
assert_has "$out" "chrome-setup" "Dakota steps run chrome-setup"
assert_lacks "$out" "setup_dx_group" "Dakota steps skip the dx group"
assert_lacks "$out" "require_dx_image" "Dakota steps skip the DX check"

# A Dakota setup: no Chromium policy drop, the GDM drop, Chrome, Dakota's GNOME lines, and a
# note in place of the initiatives clone when gh is signed out.
out=$(boot "$dakota" STUB_GH_AUTH=1 -- setup)
assert_lacks "$(log)" " /etc/chromium" "Dakota writes nothing under /etc/chromium"
assert_has "$(sudo_calls)" "sudo install -D -m 0644 $dot/bluefin/etc/gdm/custom.conf /etc/gdm/custom.conf" \
  "Dakota installs the GDM drop"
assert_has "$(log)" "chrome-update" "Dakota runs chrome-setup"
assert_has "$out" "note: gh is not signed in" "signed-out gh gets a note"
assert_lacks "$out" "FAILED: setup_projects_repos" "signed-out gh is no failure"
assert_lacks "$(log)" "gh repo clone" "signed-out gh clones nothing"
got_gnome=$(gsettings_calls)
while IFS= read -r line; do
  read -r schema key value <<< "$line"
  assert_has "$got_gnome" "gsettings set $schema $key $value" "Dakota GNOME line $key"
  shared=$(grep -E "^$schema $key " bluefin/gnome-settings.txt)
  read -r _ _ shared_value <<< "$shared"
  assert_lacks "$got_gnome" "gsettings set $schema $key $shared_value" "shared GNOME line $key"
done < <(grep -vE '^[[:space:]]*(#|$)' bluefin/gnome-settings-dakota.txt)
assert_eq "$(grep -vE '^[[:space:]]*(#|$)' bluefin/gnome-settings-dakota.txt | wc -l)" 0 \
  "the Dakota GNOME file holds no lines, since both hosts run Ghostty"
assert_has "$got_gnome" "gsettings set org.gnome.shell favorite-apps ['com.mitchellh.ghostty.desktop'," \
  "Dakota takes the shared dock, Ghostty first"
dakota_checklist=$(checklist <<< "$out")
assert_has "$dakota_checklist" "bootc status" "Dakota checklist names bootc status"
assert_lacks "$dakota_checklist" "rpm-ostree status" "Dakota checklist drops rpm-ostree status"
assert_lacks "$dakota_checklist" "docker --version" "Dakota checklist drops docker"
assert_lacks "$dakota_checklist" "restorecon" "no restorecon, no SELinux block"

out=$(boot "$dakota" STUB_HOST=pavilion -- setup)
assert_has "$(sudo_calls)" "sudo install -D -m 0644 $dot/bluefin/etc/gdm/custom.conf.pavilion /etc/gdm/custom.conf" \
  "pavilion gets its own GDM drop"
assert_has "$(sudo_calls)" "/etc/environment.d/60-steam-scale.conf" "pavilion gets Steam's window scale"
# An image that ships Steam doesn't get the Flatpak as well; the laptop's image doesn't ship it.
printf '#!/bin/sh\n' > "$root/steam"
chmod +x "$root/steam"
out=$(boot "$dakota" STEAM_BIN="$root/steam" -- setup)
assert_lacks "$(grep "^flatpak install" "$root/log")" "com.valvesoftware.Steam" "an image with Steam skips the Flatpak"
assert_lacks "$(sudo_calls)" "60-steam-scale.conf" "the laptop gets no Steam window scale"
out=$(boot "$dakota" STEAM_BIN="$root/no-steam" -- setup)
assert_has "$(grep "^flatpak install" "$root/log")" "com.valvesoftware.Steam" "an image without Steam gets the Flatpak"
# Auto-login only on thinkpad-x1: an unset host name gets the drop without it.
out=$(boot "$dakota" STUB_HOST= -- setup)
assert_has "$(sudo_calls)" "sudo install -D -m 0644 $dot/bluefin/etc/gdm/custom.conf.pavilion /etc/gdm/custom.conf" \
  "an unset host name gets no auto-login"
out=$(boot "$dakota" PATH="$root/selinux:$stubs:$core" -- setup)
assert_has "$(checklist <<< "$out")" "sudo restorecon -R -v $root/home" "restorecon on PATH, SELinux block for HOME"
chrome="$root/chrome/chrome"
mkdir -p "$root/chrome"
printf '#!/bin/sh\n' > "$chrome"
chmod +x "$chrome"
out=$(boot "$dakota" DEV_BROWSER_CHROME="$chrome" -- setup)
assert_has "$(checklist <<< "$out")" "chrome://policy in Chrome shows" "checklist names Chrome where it runs"

# sudo -A on every call when SUDO_ASKPASS names a helper and the probe passes, plain sudo otherwise.
boot "$dakota" SUDO_ASKPASS="$root/askpass" -- setup > /dev/null
calls=$(sudo_calls)
assert_has "$calls" "sudo " "setup makes sudo calls"
assert_eq "$(grep -vc '^sudo -A ' <<< "$calls")" 0 "askpass works: every sudo call takes -A"
boot "$dakota" SUDO_ASKPASS="$root/askpass" STUB_PROBE=1 -- setup > /dev/null
assert_lacks "$(sudo_calls)" "sudo -A" "probe fails: plain sudo"
boot "$dakota" -- setup > /dev/null
assert_lacks "$(log)" "sudo -A" "no SUDO_ASKPASS: plain sudo, no probe"
boot "$dakota" SUDO_ASKPASS="$root/no-askpass" -- setup > /dev/null
assert_lacks "$(log)" "-A" "SUDO_ASKPASS names no helper: plain sudo, no probe"
assert_has "$(boot "$dakota" -- setup --step 2>&1; echo "exit $?")" "exit 2" "setup refuses an unknown argument"
assert_lacks "$(log)" "sudo " "an unknown argument runs nothing"

# An image that owns Firefox's config folder keeps a stock Firefox: no policies, no sudo call.
: > "$root/ff-tmpfiles.conf"
out=$(boot "$dakota" FIREFOX_IMAGE_TMPFILES="$root/ff-tmpfiles.conf" -- setup)
assert_has "$out" "Firefox stays stock: no policies" "an image-owned Firefox config folder gets a note"
assert_lacks "$(sudo_calls)" "firefox" "an image-owned Firefox config folder gets no sudo call"
assert_has "$out" "no Firefox profile yet" "no profile: user.js waits for one"
mkdir -p "$root/ff-profiles/abc.default" "$root/ff-profiles/own.other"
: > "$root/ff-profiles/abc.default/prefs.js"; : > "$root/ff-profiles/own.other/prefs.js"
echo '// mine' > "$root/ff-profiles/own.other/user.js"
out=$(boot "$dakota" FIREFOX_IMAGE_TMPFILES="$root/ff-tmpfiles.conf" FIREFOX_PROFILES="$root/ff-profiles" -- setup)
assert_has "$(cat "$root/ff-profiles/abc.default/user.js")" 'user_pref("signon.rememberSignons", false);' "a profile gets the repo's user.js"
assert_eq "$(cat "$root/ff-profiles/own.other/user.js")" "// mine" "a user.js that isn't the repo's is left alone"

# Classic is as it was: today's checklist, today's sudo calls, no GDM drop, the shared GNOME
# lines exactly.
boot -- setup > "$root/out"
out=$(cat "$root/out")
assert_eq "$(sudo_calls)" "sudo mkdir -p /etc/chromium/policies/managed
sudo install -m 0644 $(printf '%s ' "$dot"/bluefin/etc/chromium-policies/*.json)/etc/chromium/policies/managed/
sudo install -m 0644 $dot/bluefin/etc/udev/51-android.rules /etc/udev/rules.d/51-android.rules
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo install -D -m 0644 $dot/bluefin/firefox/policies.json /var/lib/flatpak/extension/org.mozilla.firefox.systemconfig/x86_64/stable/policies/policies.json" "Classic sudo calls are today's"
assert_eq "$(gsettings_calls)" \
  "$(grep -vE '^[[:space:]]*(#|$)' bluefin/gnome-settings.txt | sed 's/^/gsettings set /')" \
  "Classic gsettings get the shared lines exactly"
# Today's checklist, word for word, with the fixture's HOME in the SELinux line.
read -r -d '' today <<'TODAY'
== Post-setup verification checklist ==

Proton Pass (the age key's only scripted path):
  - `pass-cli --version` works (Brewfile).
  - `ws-pass-key --status` prints path=proton once the host's agent token is
    stored (`ws-pass-key --store`); see ~/.claude/docs/bluefin-admin/secrets.md.

SELinux (brief: skipping this is a documented cause of broken logins):
  - After restoring anything into /var/home, run:
      sudo restorecon -R -v @HOME@

Browsers:
  - chrome://policy in Chromium shows the managed policies applied (Kagi
    search and homepage, no Google telemetry, built-in password manager off,
    no default-browser prompt).
  - Chromium has one profile, `Default`, for development work. It carries
    only the Claude extension, installed by hand: policy is browser-wide and
    would reach every test browser too. Proton Pass is in Firefox.
  - the layered Chromium is the test browser, and the Firefox Flatpak is the
    daily one.
  - `xdg-settings get default-web-browser` prints org.mozilla.firefox.desktop.
  - about:policies in Firefox lists the policies from
    bluefin/firefox/policies.json as active, and Proton Pass appears in
    about:addons. Sign in to Firefox Sync for bookmarks and history.

Hylki (desktop mail client) and GNOME Online Accounts:
  - `flatpak list | grep -i thunderbird` returns nothing.
  - Add the ward account (Calendar and Contacts on mail.907.life) in
    Settings > Online Accounts; GNOME Contacts and GNOME Calendar read it,
    and Hylki uses those address books and calendars.
  - Launch Hylki once and sign in over JMAP at https://mail.907.life.

Android:
  - `adb devices` sees a plugged-in device (uaccess tagging applies
    immediately on replug, no login required).

Homebrew / mise / uv:
  - `brew doctor`
  - `mise doctor`
  - `uv tool list` matches bluefin/uv-tools.txt (check-drift verifies)
  - `vale sync` already ran; `vale --version` works and ~/.config/vale/styles
    is populated

Dotfiles:
  - `stow -n $(grep -vE '^[[:space:]]*(#|$)' bluefin/stow-packages.txt)`
    reports no conflicts (already stowed by this script; -n dry-runs to confirm).

Terminal:
  - Ghostty is the daily terminal; the ghostty stow package holds its config,
    today's palette as two themes, light and dark, and the default-terminal list.
    On Classic it is layered from the COPR in bluefin/etc/yum.repos.d.

TUI verification gate (standards:tui-visual-verify / kitty-shot):
  - `kitty --version` and `xdotool --version` both work.
  - Launch kitty, then confirm `xdotool search --name kitty` finds it. If it
    finds nothing, the `linux_display_server x11` line in kitty.conf did not
    take and kitty is running on native Wayland, where xdotool and
    ImageMagick's `import` are both blind. The harness depends on this.
  - Glyphs render rather than tofu (JetBrains Mono + Symbols Nerd Font Mono,
    both already in the base image; nothing is installed for them).

Claude Code, syncthing:
  - `claude --version`, and `command -v claude` points into
    /home/linuxbrew/.linuxbrew/bin, not ~/.local/bin
  - syncthing web UI reachable at http://127.0.0.1:8384

Image:
  - `rpm-ostree status` shows a bluefin-dx image, and lists chromium as its
    layered package.
  - `docker --version` works (DX ships it; its absence means the devmode
    rebase never landed).

Next: create this host's Proton Pass agent token (viewer on the Age key
vault) and store it with `ws-pass-key --store`.

A home moved from another machine came across before this run, through
home-archive.sh restore (bluefin/README.md, step 8). A workstation with no
home to bring across is DONE at this point; its home directory content
arrives by other means (git clones, syncthing).
TODAY
classic_out=$(boot PATH="$root/selinux:$stubs:$core" -- setup)
assert_eq "$(checklist <<< "$classic_out")" "${today//@HOME@/$root/home}" "Classic checklist is today's"

if [[ $fail -eq 0 ]]; then
  echo "bootstrap-dakota: OK"
fi
exit "$fail"
