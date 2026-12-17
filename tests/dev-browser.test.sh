#!/usr/bin/env bash
# dev-browser.test.sh: prove dev-browser, the two helpers that call it, chrome-update, and
# chrome-setup.sh against stub binaries. Nothing here downloads, runs a real browser, or calls sudo.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
BIN="$(pwd)/bin/.local/bin"
SETUP="$(pwd)/bluefin/chrome-setup.sh"
fail=0
root="$(realpath "$(mktemp -d)")"
trap 'rm -rf "$root"' EXIT

assert_eq() {
    [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }
}

# stub_browser PATH NAME: a browser stub that writes NAME and then each argument, one per line, to $root/ran.
stub_browser() {
    mkdir -p "$(dirname "$1")"
    cat >"$1" <<STUB
#!/usr/bin/env bash
{ echo $2; printf '%s\n' "\$@"; } >"$root/ran"
STUB
    chmod +x "$1"
}

chrome="$root/opt/google/chrome/chrome"
chromium="$root/usr/bin/chromium-browser"
stub_browser "$chrome" chrome
stub_browser "$chromium" chromium
export DEV_BROWSER_CHROME="$chrome" DEV_BROWSER_CHROMIUM="$chromium"

# dev-browser: Chrome when it is executable, and the arguments arrive unchanged.
rm -f "$root/ran"
"$BIN/dev-browser" --headless "two words" "" --x='a b'
assert_eq "$(cat "$root/ran")" "$(printf '%s\n' chrome --headless "two words" "" "--x=a b")" \
    "dev-browser runs Chrome with its arguments"

# dev-browser: Chromium when Chrome's binary isn't executable, or is missing.
chmod -x "$chrome"
"$BIN/dev-browser" --version
assert_eq "$(cat "$root/ran")" "$(printf '%s\n' chromium --version)" "dev-browser falls back to Chromium"
DEV_BROWSER_CHROME="$root/nowhere/chrome" "$BIN/dev-browser" --version
assert_eq "$(head -1 "$root/ran")" chromium "dev-browser with no Chrome at all"
chmod +x "$chrome"

# chromium-launch reaches the stub through dev-browser, with its arguments last.
rm -f "$root/ran"
"$BIN/chromium-launch" --incognito https://example.test
assert_eq "$(head -1 "$root/ran")" chrome "chromium-launch reaches dev-browser"
assert_eq "$(tail -2 "$root/ran" | paste -sd' ')" "--incognito https://example.test" "chromium-launch passes its arguments"

# chromium-shot reaches the stub through dev-browser.
rm -f "$root/ran"
out=$("$BIN/chromium-shot" -o "$root/shot.png" https://example.test)
assert_eq "$out" "$root/shot.png" "chromium-shot prints its output path"
assert_eq "$(head -1 "$root/ran")" chrome "chromium-shot reaches dev-browser"
grep -qx -- "--screenshot=$root/shot.png" "$root/ran" || { echo "FAIL: chromium-shot passed no --screenshot"; fail=1; }

# chrome-update's stubs. curl: a HEAD request prints the ETag in $root/etag-served; a download
# writes a fake RPM holding $root/version and logs one line to $root/downloads. rpm2cpio prints
# the RPM; cpio unpacks it as ./opt/google/chrome/chrome, or fails when $root/cpio-fails exists.
stubs="$root/stubs"
mkdir -p "$stubs"
cat >"$stubs/curl" <<STUB
#!/usr/bin/env bash
case " \$* " in
*" -fsSI "*) printf 'HTTP/2 200\r\netag: %s\r\n\r\n' "\$(cat "$root/etag-served")" ;;
*) out=; while [ \$# -gt 0 ]; do [ "\$1" = -o ] && out=\$2; shift; done
   echo download >>"$root/downloads"; cat "$root/version" >"\$out" ;;
esac
STUB
cat >"$stubs/rpm2cpio" <<'STUB'
#!/usr/bin/env bash
cat "$1"
STUB
cat >"$stubs/cpio" <<STUB
#!/usr/bin/env bash
[ ! -e "$root/cpio-fails" ] || exit 1
mkdir -p opt/google/chrome
{ echo '#!/bin/sh'; cat; } >opt/google/chrome/chrome
chmod +x opt/google/chrome/chrome
STUB
chmod +x "$stubs"/*

# update DIR: run chrome-update on DIR/chrome with the stubs first on PATH, its ETag in DIR's etag file.
update() {
    PATH="$stubs:$PATH" CHROME_DIR="$1/chrome" CHROME_ETAG_CACHE="$1/cache/etag" "$BIN/chrome-update" >/dev/null 2>&1
}
downloads() { [ -f "$root/downloads" ] && wc -l <"$root/downloads" | tr -d ' ' || echo 0; }

# A missing parent: exit 0, no download, nothing created.
printf '"e1"' >"$root/etag-served"
echo v1 >"$root/version"
rm -f "$root/downloads"
update "$root/missing"
assert_eq "$?" 0 "chrome-update with a missing parent exits 0"
assert_eq "$(downloads)" 0 "chrome-update with a missing parent downloads nothing"
[ ! -e "$root/missing" ] || { echo "FAIL: chrome-update created $root/missing"; fail=1; }

# A parent that isn't writable: the same.
mkdir -p "$root/ro"
chmod a-w "$root/ro"
update "$root/ro"
assert_eq "$?" 0 "chrome-update with a read-only parent exits 0"
assert_eq "$(find "$root/ro" | wc -l | tr -d ' ')" 1 "chrome-update writes nothing under a read-only parent"
chmod u+w "$root/ro"

# A first run unpacks the binary and saves the ETag.
p="$root/opt2"
mkdir -p "$p"
update "$p"
assert_eq "$?" 0 "first run exits 0"
[ -x "$p/chrome/chrome" ] || { echo "FAIL: first run left no executable chrome"; fail=1; }
assert_eq "$(cat "$p/cache/etag" 2>/dev/null)" '"e1"' "first run saves the ETag"
assert_eq "$(downloads)" 1 "first run downloads once"

# The cached ETag and the binary both present: no download.
update "$p"
assert_eq "$(downloads)" 1 "an unchanged ETag with the binary present downloads nothing"

# The cached ETag but no binary: it downloads.
rm -rf "$p/chrome"
update "$p"
assert_eq "$(downloads)" 2 "an unchanged ETag with the binary missing downloads"
[ -x "$p/chrome/chrome" ] || { echo "FAIL: the second unpack left no chrome"; fail=1; }

# A new ETag swaps in the new tree and saves the new ETag.
printf '"e2"' >"$root/etag-served"
echo v2 >"$root/version"
update "$p"
assert_eq "$(tail -1 "$p/chrome/chrome")" v2 "a new ETag swaps in the new tree"
assert_eq "$(cat "$p/cache/etag")" '"e2"' "a new ETag is saved after the swap"

# A failed unpack leaves the old folder and the old ETag, and no work folder.
printf '"e3"' >"$root/etag-served"
echo v3 >"$root/version"
touch "$root/cpio-fails"
update "$p"
[ "$?" -ne 0 ] || { echo "FAIL: a failed unpack exited 0"; fail=1; }
assert_eq "$(tail -1 "$p/chrome/chrome")" v2 "a failed unpack keeps the old folder"
assert_eq "$(cat "$p/cache/etag")" '"e2"' "a failed unpack keeps the old ETag"
assert_eq "$(find "$p" -maxdepth 1 -name '.chrome-update.*' | wc -l | tr -d ' ')" 0 "a failed unpack leaves no work folder"
rm -f "$root/cpio-fails"

# chrome-setup.sh's stubs. sudo logs its arguments and runs nothing; with -A (after the probe's
# -k) it first runs $SUDO_ASKPASS and fails when that fails, as sudo does. chrome-update and systemctl log a line.
sstubs="$root/setup-stubs"
mkdir -p "$sstubs"
cat >"$sstubs/sudo" <<STUB
#!/usr/bin/env bash
a=\$1; [ "\$a" = -k ] && a=\$2
if [ "\$a" = -A ]; then "\$SUDO_ASKPASS" >/dev/null || exit 1; fi
echo "sudo \$*" >>"$root/setup-log"
STUB
cat >"$sstubs/chrome-update" <<STUB
#!/usr/bin/env bash
echo chrome-update >>"$root/setup-log"
STUB
cat >"$sstubs/systemctl" <<STUB
#!/usr/bin/env bash
echo "systemctl \$*" >>"$root/setup-log"
STUB
printf '#!/bin/sh\necho pw\n' >"$root/askpass-ok"
printf '#!/bin/sh\nexit 1\n' >"$root/askpass-bad"
chmod +x "$sstubs"/* "$root/askpass-ok" "$root/askpass-bad"

# setup_run [ASKPASS]: run chrome-setup.sh with the stubs, SUDO_ASKPASS set to ASKPASS or unset,
# and print the sudo lines it logged other than the `-k -A true` probe.
setup_run() {
    rm -f "$root/setup-log"
    if [ $# -gt 0 ]; then
        PATH="$sstubs:$PATH" SUDO_ASKPASS="$1" "$SETUP" >/dev/null
    else
        (unset SUDO_ASKPASS; PATH="$sstubs:$PATH" "$SETUP" >/dev/null)
    fi
    grep '^sudo ' "$root/setup-log" | grep -vx 'sudo -k -A true'
}

lines=$(setup_run "$root/askpass-ok")
assert_eq "$(grep -c '^sudo -A install ' <<<"$lines")" 6 "a working helper: every install takes -A"
assert_eq "$(grep -vc '^sudo -A ' <<<"$lines")" 0 "a working helper: no plain sudo"
assert_eq "$(tail -2 "$root/setup-log" | paste -sd'|')" \
    "chrome-update|systemctl --user enable --now chrome-update.timer" "setup ends with the update and the timer"
lines=$(setup_run)
assert_eq "$(grep -c '^sudo install ' <<<"$lines")" 6 "SUDO_ASKPASS unset: plain sudo"
assert_eq "$(grep -c '^sudo -A' "$root/setup-log")" 0 "SUDO_ASKPASS unset: no -A at all"
lines=$(setup_run "$root/askpass-bad")
assert_eq "$(grep -c '^sudo install ' <<<"$lines")" 6 "a failing helper: plain sudo"

# --dry-run prints the commands in order and runs none.
rm -f "$root/setup-log"
dry=$(PATH="$sstubs:$PATH" SUDO_ASKPASS='' "$SETUP" --dry-run)
want=$(
    echo 'sudo install -d -o "$USER" /opt/google'
    echo 'sudo install -d /etc/opt/chrome/policies/managed'
    for f in "$(pwd)"/bluefin/etc/chromium-policies/*.json; do
        echo "sudo install -m 0644 $f /etc/opt/chrome/policies/managed/"
    done
    echo chrome-update
    echo 'systemctl --user enable --now chrome-update.timer'
)
assert_eq "$dry" "$want" "--dry-run prints the commands in order"
[ ! -e "$root/setup-log" ] || { echo "FAIL: --dry-run ran a command"; fail=1; }

[ "$fail" = 0 ] && echo "dev-browser: OK"
exit "$fail"
