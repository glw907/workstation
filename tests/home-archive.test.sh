#!/usr/bin/env bash
# home-archive.test.sh: drive bluefin/home-archive.sh's six verbs against a fixture home, a
# fixture root for the /etc capture, a throwaway age key, and a fake npx that keeps R2 in a
# folder. The script runs from a scratch copy beside the fixture lists in
# tests/fixtures/home-archive. Stubs on PATH stand in for sudo, pgrep, hostname, and df; a stub
# ws-pass-key and sync.sh stand in for the Proton fetch and the secrets sync. Nothing touches
# the real home, the real key cache, /etc, or R2.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
repo="$(pwd)"
fail=0
root="$(mktemp -d)"
trap 'chmod -R u+w "$root" 2>/dev/null; rm -rf "$root"' EXIT

check() { if "$@"; then :; else echo "FAIL: $*"; fail=1; fi; }
assert_eq() { [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }; }
assert_has() { grep -qF -- "$2" "$1" || { echo "FAIL: $3: '$2' not in $1"; fail=1; }; }
assert_lacks() { ! grep -qF -- "$2" "$1" || { echo "FAIL: $3: '$2' in $1"; fail=1; }; }

MARKER="HOMEARCHIVE-PLAIN-MARKER-5c1e"
AGE_HEADER="age-encryption.org/v1"

# The script under test, beside the fixture lists.
mkdir -p "$root/repo/bluefin"
cp "$repo/bluefin/home-archive.sh" "$root/repo/bluefin/"
cp "$repo/tests/fixtures/home-archive/"*.txt "$root/repo/bluefin/"
HA="$root/repo/bluefin/home-archive.sh"

# Keys: the archive's, and a wrong one.
age-keygen -o "$root/key.txt" 2>/dev/null
age-keygen -o "$root/wrong.txt" 2>/dev/null
pub="$(age-keygen -y "$root/key.txt")"

# The fixture home. Random bytes keep zstd from shrinking it under two chunks.
H="$root/home"
mkdir -p "$H/.ssh" "$H/.gnupg/private-keys-v1.d" "$H/.config/age" "$H/.config/other" \
  "$H/Documents/sub" "$H/Projects/foo/.claude/worktrees/w1" "$H/Projects/foo/node_modules/pkg" \
  "$H/Projects/drop-me" "$H/Projects/keep" "$H/.cache/big" "$H/.local/state/syncthing"
head -c 6000 /dev/urandom > "$H/Documents/sub/random.bin"
head -c 3000 /dev/urandom > "$H/Projects/keep/blob.bin"
printf 'secret %s\n' "$MARKER" > "$H/Documents/plain.txt"
echo "ssh key" > "$H/.ssh/id_ed25519"
echo "gpg key" > "$H/.gnupg/private-keys-v1.d/k.key"
echo "age key" > "$H/.config/age/keys.txt"
chmod 600 "$H/.ssh/id_ed25519" "$H/.gnupg/private-keys-v1.d/k.key" "$H/.config/age/keys.txt"
chmod 700 "$H/.gnupg" "$H/.gnupg/private-keys-v1.d"
# Modes that the script's umask 077 would change, so a restore without -p fails the check.
printf '#!/bin/sh\n' > "$H/Projects/keep/run.sh"
chmod 755 "$H/Projects/keep/run.sh"
chmod 644 "$H/Documents/plain.txt"
echo "not listed" > "$H/.config/other/x"
echo "worktree" > "$H/Projects/foo/.claude/worktrees/w1/f"
echo "excluded at any depth" > "$H/Projects/foo/node_modules/pkg/index.js"
echo "kept" > "$H/Projects/foo/main.go"
echo "dropped" > "$H/Projects/drop-me/f"
echo "cache" > "$H/.cache/big/c"
echo "pem" > "$H/.local/state/syncthing/key.pem"
git -C "$H/Projects/foo" init -q

# The fixture root for the /etc capture: a saved network with the marker, and a drop.
S="$root/sysroot"
mkdir -p "$S/etc/NetworkManager/system-connections" "$S/etc/samba"
printf '[wifi]\npsk=%s\n' "$MARKER" > "$S/etc/NetworkManager/system-connections/home.nmconnection"
head -c 3000 /dev/urandom | base64 > "$S/etc/samba/smb.conf"

# Stubs.
B="$root/bin"
mkdir -p "$B" "$root/r2" "$root/changed-bin"
cat > "$B/npx" <<EOF
#!/usr/bin/env bash
# Fake wrangler: r2 object put|get --remote BUCKET/KEY --file PATH, kept in $root/r2.
if [ -n "\${FAKE_NPX_FAIL:-}" ]; then echo "npx called" >> "$root/npx-fail.log"; exit 99; fi
verb="\$5" key="\$7" file="\$9"
echo "\$verb \$key" >> "$root/npx.log"
echo "token=\${CLOUDFLARE_API_TOKEN:-} other=\${OTHER_SECRET:-}" >> "$root/npx-env.log"
case "\$verb" in
  put) mkdir -p "\$(dirname "$root/r2/\$key")" && cp "\$file" "$root/r2/\$key" ;;
  get) [ -f "$root/r2/\$key" ] || { echo "no such object" >&2; exit 1; }; cp "$root/r2/\$key" "\$file" ;;
  *) exit 2 ;;
esac
EOF
cat > "$B/sudo" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$root/sudo.log"
[ "\$1" = -k ] && shift
if [ "\$1" = -A ]; then
  shift
  if [ "\$1" = true ]; then "\$SUDO_ASKPASS" >/dev/null; exit; fi
fi
case "\$1" in
  tar|install) exec "\$@" ;;
  *) exit 0 ;;
esac
EOF
cat > "$B/pgrep" <<'EOF'
#!/usr/bin/env bash
name="${!#}"
for r in ${FAKE_RUNNING:-}; do [ "$r" = "$name" ] && exit 0; done
exit 1
EOF
printf '#!/usr/bin/env bash\necho "${FAKE_HOST:-testhost}"\n' > "$B/hostname"
cat > "$B/df" <<'EOF'
#!/usr/bin/env bash
if [ -n "${FAKE_DF:-}" ]; then printf 'Avail\n%s\n' "$FAKE_DF"; exit 0; fi
exec /usr/bin/df "$@"
EOF
printf '#!/usr/bin/env bash\nexit 0\n' > "$B/askpass-ok"
printf '#!/usr/bin/env bash\nexit 1\n' > "$B/askpass-bad"
cat > "$B/ws-pass-key" <<EOF
#!/usr/bin/env bash
[ -s "\$CACHE" ] || cp "\${KEY_SRC:-$root/key.txt}" "\$CACHE"
EOF
printf '#!/usr/bin/env bash\necho "sync $* cache=$CACHE" >> "%s/sync.log"\n' "$root" > "$B/sync.sh"
cat > "$root/changed-bin/tar" <<'EOF'
#!/usr/bin/env bash
echo "tar: ./Documents/plain.txt: file changed as we read it" >&2
exit 1
EOF
chmod +x "$B"/* "$root/changed-bin/tar"

export PATH="$B:$PATH"
export AGE_PUBKEY="$pub" CHUNK_SIZE=1024 HOME_ARCHIVE_ROOT="$S"
export WS_PASS_KEY="$B/ws-pass-key" SECRETS_SYNC="$B/sync.sh" CLOUDFLARE_API_TOKEN=fake
# The script keeps its key cache under /dev/shm or $XDG_RUNTIME_DIR, so the test's does too.
shm="$(mktemp -d -p /dev/shm home-archive-test.XXXXXX)"
trap 'chmod -R u+w "$root" 2>/dev/null; rm -rf "$root" "$shm"' EXIT
export AGE_KEY_CACHE="$shm/key" CACHE="$root/unrelated"
echo "unrelated" > "$CACHE"
unset SUDO_ASKPASS FAKE_RUNNING FAKE_DF FAKE_NPX_FAIL FAKE_HOST KEY_SRC
A="$root/archive"
export ARCHIVE_DIR="$A"

# run HOME_DIR ARGS...: runs the script with that home, output to $root/out, and sets rc.
run() {
  local h="$1"; shift
  HOME="$h" bash "$HA" "$@" > "$root/out" 2>&1
  rc=$?
}
fresh_cache() { rm -f "$AGE_KEY_CACHE"; }

# create refuses while Firefox, Syncthing, or a Claude session runs.
for p in firefox syncthing claude; do
  FAKE_RUNNING="$p" run "$H" create
  assert_eq "$rc" 1 "create with $p running"
  assert_has "$root/out" "$p" "create names $p"
done
check test ! -e "$A/home.tar.zst.age.000"

# create fails when tar reports a changed file.
PATH="$root/changed-bin:$PATH" run "$H" create
assert_eq "$rc" 1 "create with a changed file"
assert_has "$root/out" "changed" "create says a file changed"

# The sudo pick: -A when SUDO_ASKPASS names a helper that works, plain sudo otherwise.
: > "$root/sudo.log"
SUDO_ASKPASS="$B/askpass-bad" run "$H" create
assert_eq "$rc" 0 "create with a failing askpass"
check grep -qx "tar -C $S -c -f - etc/NetworkManager/system-connections etc/samba/smb.conf" "$root/sudo.log"
: > "$root/sudo.log"
run "$H" create
check grep -qx "tar -C $S -c -f - etc/NetworkManager/system-connections etc/samba/smb.conf" "$root/sudo.log"
: > "$root/sudo.log"
SUDO_ASKPASS="$B/askpass-ok" run "$H" create
assert_eq "$rc" 0 "create"
check grep -qx -- "-A tar -C $S -c -f - etc/NetworkManager/system-connections etc/samba/smb.conf" "$root/sudo.log"
M="$A/manifest.txt"

# At least two chunks per archive, each archive's first chunk and the manifest encrypted.
check test -e "$A/home.tar.zst.age.001"
check test -e "$A/etc.tar.zst.age.001"
assert_eq "$(head -c 21 "$A/home.tar.zst.age.000")" "$AGE_HEADER" "home first chunk header"
assert_eq "$(head -c 21 "$A/etc.tar.zst.age.000")" "$AGE_HEADER" "etc first chunk header"
assert_eq "$(head -c 21 "$A/manifest.txt.age")" "$AGE_HEADER" "manifest header"

# The manifest lists the saved network, and no excluded path.
assert_has "$M" $'list\tetc\tetc/NetworkManager/system-connections/home.nmconnection' "manifest etc listing"
assert_has "$M" $'list\thome\tDocuments/plain.txt' "manifest home listing"
assert_lacks "$M" ".cache" "excluded ./.cache"
assert_lacks "$M" "node_modules" "excluded node_modules"
assert_has "$M" $'count\t.ssh\t2' "find count of .ssh"

# check-list passes, then fails on an unlisted entry and on a count that differs.
run "$H" check-list
assert_eq "$rc" 0 "check-list"
echo "Unlisted/thing" >> "$root/repo/bluefin/home-restore-list.txt"
run "$H" check-list
assert_eq "$rc" 1 "check-list with an unlisted entry"
assert_has "$root/out" "missing from the manifest: Unlisted/thing" "check-list names it"
cp "$repo/tests/fixtures/home-archive/home-restore-list.txt" "$root/repo/bluefin/"
cp "$M" "$root/manifest.keep"
sed -i 's/^count\t\.ssh\t2$/count\t.ssh\t3/' "$M"
run "$H" check-list
assert_eq "$rc" 1 "check-list with a count that differs"
assert_has "$root/out" "count differs: .ssh" "check-list names the count"
cp "$root/manifest.keep" "$M"

# A wrong key decrypts nothing.
check bash -c "! cat '$A'/home.tar.zst.age.* | age -d -i '$root/wrong.txt' > '$root/wrong.out' 2>/dev/null"
assert_eq "$(stat -c %s "$root/wrong.out")" 0 "wrong key output"

# upload sends each chunk and the encrypted manifest, then the date to <host>/latest.
: > "$root/npx.log"
: > "$root/npx-env.log"
mkdir -p "$H/.local"
printf 'export CLOUDFLARE_API_TOKEN=tok-from-file\nexport OTHER_SECRET=leaked\n' > "$H/.local/secrets"
CLOUDFLARE_API_TOKEN="" OTHER_SECRET="" run "$H" upload
rm -f "$H/.local/secrets"
assert_eq "$rc" 0 "upload"
assert_eq "$(sort -u "$root/npx-env.log")" "token=tok-from-file other=" "wrangler gets the token and no other secret"
date="$(awk -F'\t' '$1 == "date" { print $2 }' "$M")"
assert_eq "$(cat "$root/r2/workstation-backup/testhost/latest")" "$date" "latest names the date"
assert_eq "$(tail -n1 "$root/npx.log")" "put workstation-backup/testhost/latest" "latest written last"
up="$root/r2/workstation-backup/testhost/$date"
check test -f "$up/manifest.txt.age"
check test ! -e "$up/manifest.txt"
check bash -c "! grep -rqF '$MARKER' '$root/r2'"
assert_eq "$(ls "$up" | wc -l)" "$(( $(grep -c '^chunk' "$M") + 1 ))" "files uploaded"

# copy leaves exactly what upload sends, byte for byte.
run "$H" copy "$root/usb"
assert_eq "$rc" 0 "copy"
check diff -r "$up" "$root/usb"
check bash -c "! grep -rqF '$MARKER' '$root/usb'"
FAKE_DF=10 run "$H" copy "$root/usb-small"
assert_eq "$rc" 1 "copy with too little room"
check test ! -e "$root/usb-small/manifest.txt.age"
cp "$A/home.tar.zst.age.001" "$root/chunk.keep"
printf 'x' >> "$A/home.tar.zst.age.001"
run "$H" copy "$root/usb-bad"
assert_eq "$rc" 1 "copy with a changed chunk"
assert_has "$root/out" "hash differs on the copy of home.tar.zst.age.001" "copy names the chunk"
cp "$root/chunk.keep" "$A/home.tar.zst.age.001"

# verify --host other reads the other host's prefix at the date its latest names.
mkdir -p "$root/r2/workstation-backup/other/2026-01-02"
cp "$up"/* "$root/r2/workstation-backup/other/2026-01-02/"
echo 2026-01-02 > "$root/r2/workstation-backup/other/latest"
: > "$root/npx.log"
fresh_cache
ARCHIVE_DIR="$root/archive2" run "$H" verify --host other
assert_eq "$rc" 0 "verify --host other"
assert_has "$root/npx.log" "get workstation-backup/other/latest" "verify reads other/latest"
assert_has "$root/npx.log" "get workstation-backup/other/2026-01-02/manifest.txt.age" "verify reads other's date"
assert_lacks "$root/npx.log" "testhost" "verify leaves testhost alone"
check diff -r "$up" "$root/archive2"

# restore --from that folder brings back exactly the listed paths, byte for byte.
expected() {
  (cd "$H" && find .ssh .gnupg .config/age Documents Projects .local/state/syncthing/key.pem) \
    | sed 's|^\./||' | grep -Ev '^Projects/[^/]*/\.claude/worktrees(/|$)|^Projects/drop-[^/]*(/|$)|(^|/)node_modules(/|$)' \
    | sort
}
expected > "$root/expected"
assert_has "$root/expected" "Projects/foo/main.go" "expected listing"
restored_ok() {
  local h="$1" got p
  got="$(cd "$h" && find . -mindepth 1 | sed 's|^\./||' \
    | grep -Ev '^(\.config|\.local|\.local/state|\.local/state/syncthing)$' | sort)"
  if [ "$got" != "$(cat "$root/expected")" ]; then
    echo "FAIL: $h holds other paths than the listed ones"
    diff <(echo "$got") "$root/expected"
    fail=1
  fi
  while IFS= read -r p; do
    [ -f "$H/$p" ] && ! cmp -s "$H/$p" "$h/$p" && { echo "FAIL: $h/$p differs"; fail=1; }
  done < "$root/expected"
  # Owners match by construction here, since the test runs as one non-root user.
  for p in .gnupg/private-keys-v1.d/k.key .config/age/keys.txt Documents/plain.txt Projects/keep/run.sh; do
    assert_eq "$(stat -c '%a %u %g' "$h/$p")" "$(stat -c '%a %u %g' "$H/$p")" "mode and owner of $p"
  done
}
mkdir -p "$root/home2" "$root/sys2"
: > "$root/sudo.log"
fresh_cache
HOME_ARCHIVE_ROOT="$root/sys2" run "$root/home2" restore --from "$root/archive2"
assert_eq "$rc" 0 "restore --from the verified folder"
assert_has "$root/out" "restored: .gnupg" "restore prints each path"
assert_has "$root/sync.log" "sync --local cache=$AGE_KEY_CACHE" "restore runs sync.sh --local on its own key cache"
restored_ok "$root/home2"
check test ! -e "$root/home2/Projects/drop-me"
check test ! -e "$root/home2/Projects/foo/.claude/worktrees"
check test ! -e "$root/home2/.config/other"
check grep -qx "install -m 600 .*/etc-out/etc/NetworkManager/system-connections/home.nmconnection $root/sys2/etc/NetworkManager/system-connections/home.nmconnection" "$root/sudo.log"
check grep -qx "install -d -m 700 $root/sys2/etc/NetworkManager/system-connections" "$root/sudo.log"
assert_eq "$(stat -c %a "$root/sys2/etc/NetworkManager/system-connections/home.nmconnection")" 600 "network file mode"
check cmp -s "$S/etc/NetworkManager/system-connections/home.nmconnection" \
  "$root/sys2/etc/NetworkManager/system-connections/home.nmconnection"
check test ! -e "$root/sys2/etc/samba"

# restore exits 1 and names a listed path the archive lacks.
echo "Missing/path" >> "$root/repo/bluefin/home-restore-list.txt"
mkdir -p "$root/home-miss" "$root/sys-miss"
fresh_cache
HOME_ARCHIVE_ROOT="$root/sys-miss" run "$root/home-miss" restore --from "$root/archive2"
assert_eq "$rc" 1 "restore with a listed path the archive lacks"
assert_has "$root/out" "not restored: Missing/path" "restore names it"
cp "$repo/tests/fixtures/home-archive/home-restore-list.txt" "$root/repo/bluefin/"

# A changed chunk in R2 fails verify.
cp "$root/r2/workstation-backup/other/2026-01-02/etc.tar.zst.age.000" "$root/chunk.keep"
printf 'x' >> "$root/r2/workstation-backup/other/2026-01-02/etc.tar.zst.age.000"
fresh_cache
ARCHIVE_DIR="$root/archive3" run "$H" verify --host other
assert_eq "$rc" 1 "verify with a changed chunk"
assert_has "$root/out" "fails its hash" "verify names the chunk"
cp "$root/chunk.keep" "$root/r2/workstation-backup/other/2026-01-02/etc.tar.zst.age.000"

# With an npx that fails when called, --from needs no network and writes nothing under $HOME.
export FAKE_NPX_FAIL=1
listing() { (cd "$H" && find . -printf '%p %s %T@ %m\n' | sort); }
before="$(listing)"
fresh_cache
run "$H" verify --from "$root/usb"
assert_eq "$rc" 0 "verify --from"
assert_eq "$(listing)" "$before" "verify --from leaves the home unchanged"
mkdir -p "$root/home3" "$root/sys3"
fresh_cache
HOME_ARCHIVE_ROOT="$root/sys3" run "$root/home3" restore --from "$root/usb"
assert_eq "$rc" 0 "restore --from"
restored_ok "$root/home3"
check test ! -e "$root/npx-fail.log"
printf 'x' >> "$root/usb/home.tar.zst.age.000"
fresh_cache
run "$H" verify --from "$root/usb"
assert_eq "$rc" 1 "verify --from with a changed chunk"
mkdir -p "$root/home4"
fresh_cache
HOME_ARCHIVE_ROOT="$root/sys4" run "$root/home4" restore --from "$root/usb"
assert_eq "$rc" 1 "restore --from with a changed chunk"
assert_eq "$(ls -A "$root/home4" | wc -l)" 0 "nothing extracted from a changed chunk"

# A wrong key extracts nothing.
mkdir -p "$root/home5"
fresh_cache
KEY_SRC="$root/wrong.txt" HOME_ARCHIVE_ROOT="$root/sys5" run "$root/home5" restore --from "$root/archive2"
assert_eq "$rc" 1 "restore with a wrong key"
assert_eq "$(ls -A "$root/home5" | wc -l)" 0 "nothing extracted with a wrong key"
check test ! -e "$AGE_KEY_CACHE"
assert_eq "$(cat "$CACHE")" "unrelated" "an inherited CACHE is neither used nor shredded"
unset FAKE_NPX_FAIL

# A key cache on disk is refused before any key is fetched.
mkdir -p "$root/home7"
AGE_KEY_CACHE="$root/disk-key" HOME_ARCHIVE_ROOT="$root/sys7" run "$root/home7" restore --from "$root/archive2"
assert_eq "$rc" 1 "restore with a key cache on disk"
check test ! -e "$root/disk-key"
assert_has "$root/out" "AGE_KEY_CACHE must sit under" "the disk cache refusal names the rule"
AGE_KEY_CACHE="/dev/shm/../$root/disk-key" HOME_ARCHIVE_ROOT="$root/sys7" run "$root/home7" restore --from "$root/archive2"
assert_eq "$rc" 1 "restore with a key cache that climbs out of /dev/shm"
check test ! -e "$root/disk-key"

[ "$fail" = 0 ] || exit 1
echo "home-archive: OK"
