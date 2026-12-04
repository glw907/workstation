#!/usr/bin/env bash
# secret-set-quoting.test.sh: prove the ~/.local/secrets file secret-set.sh writes gives every
# value back byte-exact when a shell sources it, including spaces, $, backticks, quotes, a
# backslash, and trailing "=". The run uses a generated age key and fake values only.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
SCRIPT="$(pwd)/scripts/secrets/secret-set.sh"
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_eq() {
  [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }
}

age-keygen -o "$root/key.txt" 2>/dev/null
recip=$(age-keygen -y "$root/key.txt")
cp "$root/key.txt" "$root/cache"
chmod 600 "$root/cache"

nasty='a b $HOME `id` $(id) "dq" '"'sq'"' back\slash ;|&<>*? #x ~ pad=='
plain='plainvalue123'
printf 'PLAIN_ONE=%s\nNASTY_ONE=%s\n' "$plain" "$nasty" > "$root/plain"
age -r "$recip" -o "$root/values.age" "$root/plain"

out=$(VALUES="$root/values.age" LOCAL_SECRETS="$root/local-secrets" RECIP="$recip" CACHE="$root/cache" \
  XDG_RUNTIME_DIR="$root" bash "$SCRIPT" --sync 2>&1)
assert_eq "$?" "0" "sync exits 0 ($out)"

# Source in a clean subshell and print each value; a lone sentinel proves nothing ran.
got_nasty=$(env -i bash -c '. "$1" && printf %s "$NASTY_ONE"' _ "$root/local-secrets")
got_plain=$(env -i bash -c '. "$1" && printf %s "$PLAIN_ONE"' _ "$root/local-secrets")
assert_eq "$got_nasty" "$nasty" "special-character value round-trips"
assert_eq "$got_plain" "$plain" "plain value round-trips"

# A --value write goes through the same path.
VALUES="$root/values.age" LOCAL_SECRETS="$root/local-secrets" RECIP="$recip" CACHE="$root/cache" \
  XDG_RUNTIME_DIR="$root" bash "$SCRIPT" ADDED_ONE --value "$nasty" >/dev/null 2>&1
assert_eq "$?" "0" "value write exits 0"
got_added=$(env -i bash -c '. "$1" && printf %s "$ADDED_ONE"' _ "$root/local-secrets")
assert_eq "$got_added" "$nasty" "a value written with --value round-trips"
assert_eq "$(grep -c '^export ' "$root/local-secrets")" "3" "three exports written"

# The API key is written unexported: a sourcing shell reads it, and no program it starts sees
# it, so Claude Code bills the claude.ai plan (Geoff, 2026-12-04).
api_value='sk-test-0123456789abcdefghijklmnopqrstuvwxyz'
VALUES="$root/values.age" LOCAL_SECRETS="$root/local-secrets" RECIP="$recip" CACHE="$root/cache" \
  XDG_RUNTIME_DIR="$root" bash "$SCRIPT" ANTHROPIC_API_KEY --value "$api_value" >/dev/null 2>&1
assert_eq "$?" "0" "API key write exits 0"
assert_eq "$(grep -c '^ANTHROPIC_API_KEY=' "$root/local-secrets")" "1" "API key written as a plain assignment"
assert_eq "$(grep -c '^export ANTHROPIC_API_KEY=' "$root/local-secrets")" "0" "API key not exported"
got_api=$(env -i bash -c '. "$1" && printf %s "$ANTHROPIC_API_KEY"' _ "$root/local-secrets")
assert_eq "$got_api" "$api_value" "a sourcing script still reads the API key"
child_api=$(env -i bash -c '. "$1" && bash -c "printf %s \"\${ANTHROPIC_API_KEY-unset}\""' _ "$root/local-secrets")
assert_eq "$child_api" "unset" "a program the shell starts does not inherit the API key"
inherited=$(env -i ANTHROPIC_API_KEY=old bash -c '. "$1" && bash -c "printf %s \"\${ANTHROPIC_API_KEY-unset}\""' _ "$root/local-secrets")
assert_eq "$inherited" "unset" "sourcing withdraws a key the shell had already exported"
under_set_a=$(env -i bash -c 'set -a; . "$1"; set +a; bash -c "printf %s \"\${ANTHROPIC_API_KEY-unset}\""' _ "$root/local-secrets")
assert_eq "$under_set_a" "unset" "sourcing under set -a still withholds the key"
bad_name=$(bash -c '. "$1"; local_secret_line "X\$(id)" v' _ scripts/secrets/local-line.sh 2>/dev/null; echo "exit=$?")
assert_eq "$bad_name" "exit=1" "a malformed secret name is refused and writes nothing"
child_plain=$(env -i bash -c '. "$1" && bash -c "printf %s \"\$PLAIN_ONE\""' _ "$root/local-secrets")
assert_eq "$child_plain" "$plain" "other secrets stay exported"
regen=$(VALUES="$root/values.age" LOCAL_SECRETS="$root/local-secrets" RECIP="$recip" CACHE="$root/cache" \
  XDG_RUNTIME_DIR="$root" bash "$SCRIPT" --sync 2>&1)
assert_eq "$(printf %s "$regen" | grep -c '(4 secrets)')" "1" "the regenerate count includes the unexported key ($regen)"

# Both writers format lines through the one helper.
for writer in scripts/secrets/sync.sh scripts/secrets/secret-set.sh; do
  assert_eq "$(grep -c 'local_secret_line ' "$writer")" "1" "$writer writes through local_secret_line"
  assert_eq "$(grep -c "printf 'export" "$writer")" "0" "$writer formats no export line itself"
done

exit "$fail"
