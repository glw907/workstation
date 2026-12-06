#!/usr/bin/env bash
# secret-sync-wrangler.test.sh: wrangler gets the token. sync.sh --worker and sync.sh --verify run
# with CLOUDFLARE_API_TOKEN unset and a stub npx that logs the token each call saw. --worker must
# hand wrangler the token from the decrypted store, and --verify the one in the local secrets file.
# A store or file without the token stops the run before any wrangler call. Every run uses a temp
# HOME, a fixture store under a generated age key, and a failing ws-pass-key stub.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
repo="$(pwd)"
SYNC="${SYNC:-$repo/scripts/secrets/sync.sh}"
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_eq() {
  [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }
}

home="$root/home"
mkdir -p "$home/.local" "$root/bin" "$root/run" "$root/store"
age-keygen -o "$root/key.txt" 2>/dev/null
recip=$(age-keygen -y "$root/key.txt")
cp "$root/key.txt" "$root/cache"
chmod 600 "$root/cache"
printf 'ANTHROPIC_API_KEY=fixture-anthropic\nCLOUDFLARE_API_TOKEN=cf-from-store\n' > "$root/plain"
age -r "$recip" -o "$root/store/values.age" "$root/plain"
printf 'ANTHROPIC_API_KEY=fixture-anthropic\n' > "$root/plain-no-cf"
age -r "$recip" -o "$root/store/no-cf.age" "$root/plain-no-cf"
printf 'export CLOUDFLARE_API_TOKEN=cf-from-local\nexport OTHER_NAME=x\n' > "$root/local-secrets"
printf 'export OTHER_NAME=x\n' > "$root/local-no-cf"

printf '#!/usr/bin/env bash\ntouch "%s/key-fetched"\nexit 1\n' "$root" > "$root/bin/ws-pass-key"
# The stub npx logs its arguments and the token it saw, and answers `secret list` with every
# routed name so --verify passes.
cat > "$root/bin/npx" <<EOF
#!/usr/bin/env bash
echo "\$*|\${CLOUDFLARE_API_TOKEN:-unset}|\${OTHER_NAME:-unset}" >> "$root/npx.log"
cat > /dev/null
if [[ "\$*" == "wrangler secret list"* ]]; then
  for n in GITHUB_APP_PRIVATE_KEY_B64 GOOGLE_SA_KEY_B64 ANTHROPIC_API_KEY RESEND_API_KEY; do
    echo "  \"name\": \"\$n\","
  done
fi
EOF
chmod +x "$root/bin/ws-pass-key" "$root/bin/npx"

run_sync() {
  rm -f "$root/npx.log"
  env -u CLOUDFLARE_API_TOKEN -u OTHER_NAME HOME="$home" PATH="$root/bin:$PATH" XDG_RUNTIME_DIR="$root/run" \
    CACHE="$root/cache" WS_PASS_KEY="$root/bin/ws-pass-key" "$@" < /dev/null 2>&1
}
tokens() { cut -d'|' -f2- "$root/npx.log" 2>/dev/null | sort -u | tr '\n' ' '; }
in_argv() { cut -d'|' -f1 "$root/npx.log" 2>/dev/null | grep -c 'cf-from'; }
calls() { if [ -f "$root/npx.log" ]; then wc -l < "$root/npx.log"; else echo 0; fi; }

# 1. --worker hands wrangler the store's token.
out=$(run_sync bash "$SYNC" --values "$root/store/values.age" --worker asc-site)
assert_eq "$?" "0" "sync --worker exits 0 ($out)"
assert_eq "$(calls)" "1" "sync --worker calls wrangler once"
assert_eq "$(tokens)" "cf-from-store|unset " "sync --worker's wrangler token"
assert_eq "$(in_argv)" "0" "the token stays out of wrangler's argv"

# 2. --verify hands wrangler the local file's token, and no other name from the file.
out=$(run_sync env LOCAL_SECRETS="$root/local-secrets" bash "$SYNC" --verify)
assert_eq "$?" "0" "sync --verify exits 0 ($out)"
assert_eq "$(calls)" "2" "sync --verify lists each worker"
assert_eq "$(tokens)" "cf-from-local|unset " "sync --verify's wrangler token"
assert_eq "$(in_argv)" "0" "the token stays out of wrangler's argv"

# 3. A store without the token stops --worker before any wrangler call.
out=$(run_sync bash "$SYNC" --values "$root/store/no-cf.age" --worker asc-site)
[ "$?" -ne 0 ] || { echo "FAIL: --worker with no token in the store exited 0"; fail=1; }
case "$out" in *CLOUDFLARE_API_TOKEN*) ;; *) echo "FAIL: --worker didn't name the missing token: $out"; fail=1 ;; esac
assert_eq "$(calls)" "0" "no wrangler call without the store's token"

# 4. A local file without the token fails --verify before any wrangler call.
out=$(run_sync env LOCAL_SECRETS="$root/local-no-cf" bash "$SYNC" --verify)
[ "$?" -ne 0 ] || { echo "FAIL: --verify with no token in the local file exited 0"; fail=1; }
case "$out" in *CLOUDFLARE_API_TOKEN*) ;; *) echo "FAIL: --verify didn't name the missing token: $out"; fail=1 ;; esac
assert_eq "$(calls)" "0" "no wrangler call without the local token"

[ ! -e "$root/key-fetched" ] || { echo "FAIL: a run fetched the age key"; fail=1; }
[ "$fail" = 0 ] && echo "secret-sync-wrangler: wrangler gets the token: ok"
exit "$fail"
