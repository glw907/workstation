#!/usr/bin/env bash
# check-drift-dakota.test.sh: prove check-drift's GNOME and /etc legs read the Dakota branch
# where rpm-ostree is absent and read as today where it is present. Each run gets a PATH of the
# core tools and stubs only, so the stub rpm-ostree's presence picks the branch and no real
# gsettings or sudo is reached.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
DRIFT="$(pwd)/bin/.local/bin/check-drift"
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_has() {  # assert_has <output> <fragment> <label>
  case "$1" in *"$2"*) ;; *) echo "FAIL: $3: no '$2' in: $1"; fail=1 ;; esac
}
assert_lacks() {  # assert_lacks <output> <fragment> <label>
  case "$1" in *"$2"*) echo "FAIL: $3: found '$2' in: $1"; fail=1 ;; esac
}

core="$root/core" stubs="$root/stubs" classic="$root/classic"
mkdir -p "$core" "$stubs" "$classic" "$root/home"
for tool in bash env grep sed awk cat jq sort diff comm basename dirname stat; do
  ln -s "$(command -v "$tool")" "$core/$tool"
done
ln -s "$(pwd)" "$root/home/.dotfiles"
# The stub gsettings answers every get with nothing, so each line names the value it compared.
printf '#!/bin/sh\nexit 0\n' > "$stubs/gsettings"
printf '#!/bin/sh\nexit 1\n' > "$stubs/sudo"
printf '#!/bin/sh\necho thinkpad-x1\n' > "$stubs/hostname"
printf '#!/bin/sh\nexit 0\n' > "$classic/rpm-ostree"
chmod +x "$stubs"/* "$classic"/*

leg() {  # leg <flag> <PATH>
  env -i HOME="$root/home" PATH="$2" GSETTINGS="$stubs/gsettings" CHROME_DIR="$root/no-chrome" \
    bash "$DRIFT" "$1" 2>&1
}
lines() { grep -vE '^[[:space:]]*(#|$)' "$1"; }

dakota_gnome=$(leg --gnome-only "$stubs:$core")
classic_gnome=$(leg --gnome-only "$classic:$stubs:$core")
while read -r schema key value; do
  shared=$(lines bluefin/gnome-settings.txt | grep -E "^$schema $key ")
  read -r _ _ shared_value <<< "$shared"
  assert_has "$dakota_gnome" "$schema $key is unreadable, manifest says $value" "Dakota compares $key with its value"
  assert_lacks "$dakota_gnome" "$schema $key is unreadable, manifest says $shared_value" "Dakota skips the shared $key"
  assert_has "$classic_gnome" "$schema $key is unreadable, manifest says $shared_value" "Classic compares the shared $key"
  assert_lacks "$classic_gnome" "manifest says $value" "Classic never reads the Dakota $key"
done < <(lines bluefin/gnome-settings-dakota.txt)
assert_has "$(grep -c 'manifest says' <<< "$dakota_gnome")" "$(lines bluefin/gnome-settings.txt | wc -l)" \
  "Dakota compares as many keys as the shared file holds"

assert_lacks "$(leg --etc-only "$stubs:$core")" "systemd-remount-fs" "Dakota pairs no remount mask"
assert_has "$(leg --etc-only "$classic:$stubs:$core")" "/etc/systemd/system/systemd-remount-fs.service" \
  "Classic pairs the remount mask"
for path in "$stubs:$core" "$classic:$stubs:$core"; do
  assert_has "$(leg --etc-only "$path")" "/etc/systemd/user.conf.d/10-oom-continue.conf" "Both images pair the OOM policy"
  assert_has "$(leg --etc-only "$path")" "/etc/systemd/system/user@.service.d/10-oomd-swap-kill.conf" \
    "Both images pair the swap rule"
done

if [[ $fail -eq 0 ]]; then
  echo "check-drift-dakota: OK"
fi
exit "$fail"
