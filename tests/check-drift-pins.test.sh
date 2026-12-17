#!/usr/bin/env bash
# check-drift-pins.test.sh: prove `check-drift --pins-only` passes a host with no pinned formulae
# or with every pin current, and fails one line per pinned formula that is behind, from a stub
# brew. No real brew is touched. It also holds two Dakota cases of the layered and /etc legs.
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

# The stub answers the two calls the leg makes and fails any other, so a new call shows up here.
cat > "$root/brew" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  "list --pinned") printf '%s' "${STUB_PINNED:-}" ;;
  "outdated --verbose") printf '%s' "${STUB_OUTDATED:-}" ;;
  *) echo "stub brew: unexpected call: $*" >&2; exit 64 ;;
esac
STUB
chmod +x "$root/brew"

drift() {  # drift [env...]; prints output, then "rc=N"
  local out rc
  out=$(env BREW="$root/brew" "$@" bash "$DRIFT" --pins-only 2>&1)
  rc=$?
  printf '%s\nrc=%s' "$out" "$rc"
}

out=$(drift)
assert_has "$out" "no pinned formulae" "no pins line"
assert_has "$out" "rc=0" "a host with no pins exits 0"

out=$(drift STUB_PINNED=$'libxml2\nproton-pass-cli\n')
assert_has "$out" "pinned formulae current: libxml2 proton-pass-cli" "current pins line"
assert_has "$out" "rc=0" "current pins exit 0"

# An outdated formula that is not pinned is `ujust update`'s business and never fails the leg.
out=$(drift STUB_PINNED=$'libxml2\nproton-pass-cli\n' STUB_OUTDATED=$'mise (2026.11.1) < 2026.11.4\n')
assert_has "$out" "pinned formulae current" "an unpinned outdated formula is ignored"
assert_lacks "$out" "mise" "the unpinned formula is not named"
assert_has "$out" "rc=0" "an unpinned outdated formula exits 0"

out=$(drift STUB_PINNED=$'libxml2\nproton-pass-cli\n' \
  STUB_OUTDATED=$'mise (2026.11.1) < 2026.11.4\nproton-pass-cli (2.7.0) < 2.7.1 [pinned at 2.7.0]\n')
assert_has "$out" "x pinned formula behind: proton-pass-cli (2.7.0) < 2.7.1 (brew unpin" "behind line"
assert_lacks "$out" "mise" "only the pinned formula is named"
assert_has "$out" "rc=1" "a pin behind fails"

out=$(drift STUB_PINNED=$'libxml2\nproton-pass-cli\n' \
  STUB_OUTDATED=$'libxml2 (2.15.4) < 2.15.5 [pinned at 2.15.4]\nproton-pass-cli (2.7.0) < 2.7.1 [pinned at 2.7.0]\n')
assert_has "$out" "behind: libxml2 (2.15.4) < 2.15.5" "first of two behind"
assert_has "$out" "behind: proton-pass-cli (2.7.0) < 2.7.1" "second of two behind"
assert_has "$out" "rc=1" "two pins behind fail"

# Dakota: a PATH with no rpm-ostree skips the layered leg, and the /etc leg pairs the policies
# with the folder of the browser dev-browser runs. The PATH holds the core tools and the stubs
# only; the stub sudo fails `sudo -n true`, so every /etc pair prints its path as unreadable.
core="$root/core"
mkdir -p "$core" "$root/home" "$root/stubs"
for tool in bash env grep sed awk cat jq sort diff comm basename dirname stat; do
  ln -s "$(command -v "$tool")" "$core/$tool"
done
ln -s "$(pwd)" "$root/home/.dotfiles"
printf '#!/bin/sh\nexit 1\n' > "$root/stubs/sudo"
printf '#!/bin/sh\necho thinkpad-x1\n' > "$root/stubs/hostname"
chmod +x "$root/stubs"/*
leg() {  # leg <flag> [env...]; prints output, then "rc=N"
  local flag="$1" out rc
  shift
  out=$(env -i HOME="$root/home" PATH="$root/stubs:$core" "$@" bash "$DRIFT" "$flag" 2>&1)
  rc=$?
  printf '%s\nrc=%s' "$out" "$rc"
}

out=$(leg --layered-only)
assert_has "$out" "skipped: no rpm-ostree" "no rpm-ostree skips the layered leg"
assert_has "$out" "rc=0" "a skipped layered leg exits 0"

mkdir -p "$root/chrome"
out=$(leg --etc-only CHROME_DIR="$root/chrome")
assert_has "$out" "/etc/opt/chrome/policies/managed/kagi-search.json" "Chrome's policy folder where Chrome is"
assert_lacks "$out" "/etc/chromium/" "no Chromium folder where Chrome is"
out=$(leg --etc-only CHROME_DIR="$root/no-chrome")
assert_has "$out" "/etc/chromium/policies/managed/kagi-search.json" "Chromium's policy folder without Chrome"
assert_lacks "$out" "/etc/opt/chrome/" "no Chrome folder without Chrome"

exit "$fail"
