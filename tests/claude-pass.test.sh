#!/usr/bin/env bash
# claude-pass.test.sh: prove claude-pass runs one command through the host's claude agent token
# with an audit reason, in a per-run session directory that is gone afterward, and logs out; that
# the token never reaches an argument or the output; that stdin reaches `item create`; that a host
# with no token gets a clear refusal and no pass-cli call; and that --status reports both cases.
# Every run uses the fake pass-cli (tests/fixtures/pass-cli), a stub secret-tool, and a scratch
# XDG_RUNTIME_DIR. The real pass-cli and keyring are never touched.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
repo="$(pwd)"
HELPER="$repo/bin/.local/bin/claude-pass"
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_eq() {
  [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }
}

mkdir -p "$root/bin" "$root/run" "$root/vault/Infrastructure/thing" "$root/home"
cp "$repo/tests/fixtures/pass-cli" "$root/bin/pass-cli"
echo "fixture-value" > "$root/vault/Infrastructure/thing/note"
TOKEN='pst_fake::KEY'

# secret-tool stub: lookup prints the token file when present and logs its arguments.
cat > "$root/bin/secret-tool" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$root/secret-tool.log"
[ "\$1" = lookup ] && [ -s "$root/token" ] && cat "$root/token" || exit 1
EOF
chmod +x "$root/bin/"*

reset() { rm -f "$root/pass.log" "$root/pass.log.stdin" "$root/token" "$root/secret-tool.log"; rm -rf "$root"/run/pass-agent.*; }
sessions_left() { ls -d "$root"/run/pass-agent.* 2>/dev/null | wc -l; }
pass_calls() { [ -f "$root/pass.log" ] && wc -l < "$root/pass.log" || echo 0; }
helper() {  # helper <args...>; reads stdin
  env HOME="$root/home" PATH="$root/bin:$PATH" XDG_RUNTIME_DIR="$root/run" WS_HOST=testhost \
    FAKE_PASS_LOG="$root/pass.log" FAKE_PASS_FIXTURE="$root/vault" bash "$HELPER" "$@" 2>&1
}

# 1. A token in the keyring: the command runs through an agent login with a reason, then logs out.
reset; echo "$TOKEN" > "$root/token"
out=$(helper item view pass://Infrastructure/thing/note </dev/null)
assert_eq "$?" "0" "token path exits 0 ($out)"
assert_eq "$out" "fixture-value" "the command's output passes through"
grep -q 'service proton-pass-agent-claude host testhost' "$root/secret-tool.log" || { echo "FAIL: the token lookup did not name the claude service and host"; fail=1; }
grep -q '^login .*token=set' "$root/pass.log" || { echo "FAIL: no agent-token login"; fail=1; }
grep -q '^item view pass://Infrastructure/thing/note .*reason=claude-pass on testhost: item view' "$root/pass.log" || { echo "FAIL: the command carried no default reason: $(cat "$root/pass.log")"; fail=1; }
assert_eq "$(grep -c "session=$root/run/pass-agent\.[A-Za-z0-9]* " "$root/pass.log")" "$(pass_calls)" "every call used a per-run session directory under XDG_RUNTIME_DIR"
grep -q 'logout' "$root/pass.log" || { echo "FAIL: claude-pass never logged out"; fail=1; }
assert_eq "$(sessions_left)" "0" "the session directory is removed"
grep -q "$TOKEN" "$root/pass.log" && { echo "FAIL: the token leaked into a recorded argument"; fail=1; }
case "$out" in *"$TOKEN"*) echo "FAIL: the token leaked into the output"; fail=1 ;; esac

# 2. CLAUDE_PASS_REASON sets the reason, and stdin reaches item create.
reset; echo "$TOKEN" > "$root/token"
out=$(printf 'name: x\npassword: s3cret\n' | env CLAUDE_PASS_REASON="store a test login" \
  HOME="$root/home" PATH="$root/bin:$PATH" XDG_RUNTIME_DIR="$root/run" WS_HOST=testhost \
  FAKE_PASS_LOG="$root/pass.log" FAKE_PASS_FIXTURE="$root/vault" \
  bash "$HELPER" item create login --vault-name "Infrastructure" --from-template - 2>&1)
assert_eq "$?" "0" "item create exits 0 ($out)"
grep -q '^item create login --vault-name Infrastructure --from-template - .*reason=store a test login' "$root/pass.log" || { echo "FAIL: item create did not carry the given reason: $(cat "$root/pass.log")"; fail=1; }
assert_eq "$(cat "$root/pass.log.stdin" 2>/dev/null)" "$(printf 'name: x\npassword: s3cret')" "stdin reached item create"
grep -q 's3cret' "$root/pass.log" && { echo "FAIL: the value from stdin landed in an argument"; fail=1; }
assert_eq "$(sessions_left)" "0" "item create leaves no session directory"

# 3. No token in the keyring: exit 1 with the message, and no pass-cli call at all.
reset
out=$(helper item list </dev/null)
assert_eq "$?" "1" "the no-token path exits 1"
case "$out" in *"no agent token for testhost"*"proton-pass-agent-claude"*) ;; *) echo "FAIL: the no-token path did not say so: $out"; fail=1 ;; esac
assert_eq "$(pass_calls)" "0" "the no-token path makes no pass-cli call"
assert_eq "$(sessions_left)" "0" "the no-token path makes no session directory"

# 4. A bad token fails the login loudly and still cleans up.
reset; echo "pst_wrong::KEY" > "$root/token"
out=$(helper item list </dev/null)
[ "$?" -ne 0 ] || { echo "FAIL: a bad token exited 0"; fail=1; }
case "$out" in *"login failed"*) ;; *) echo "FAIL: a bad token did not say the login failed: $out"; fail=1 ;; esac
grep -q '^item list' "$root/pass.log" && { echo "FAIL: the command ran after a failed login"; fail=1; }
assert_eq "$(sessions_left)" "0" "a bad token leaves no session directory"

# 4b. A command that fails after a good login keeps its exit code, and cleanup still runs.
reset; echo "$TOKEN" > "$root/token"
out=$(helper item update pass://Infrastructure/thing/note </dev/null)
assert_eq "$?" "2" "a failing command's exit code is preserved ($out)"
grep -q 'logout' "$root/pass.log" || { echo "FAIL: a failing command skipped the logout"; fail=1; }
assert_eq "$(sessions_left)" "0" "a failing command leaves no session directory"

# 4c. A subcommand off the allowlist is refused before the token is read: no lookup, no call.
# Second-level checks: item and vault refuse sharing, transfer, membership, and deletion, and
# folder refuses deletion.
for sub in run login agent ssh-agent invite export \
    "share delete" "share leave" "share create" \
    "vault share" "vault transfer" "vault member" "vault delete" "vault create" \
    "item share" "item member" "item delete" "folder delete"; do
  reset; echo "$TOKEN" > "$root/token"
  read -ra words <<< "$sub"
  out=$(helper "${words[@]}" -- true </dev/null)
  assert_eq "$?" "1" "'$sub' is refused with exit 1"
  case "$out" in *"subcommand '$sub' is not allowed"*) ;; *) echo "FAIL: '$sub' refusal did not say so: $out"; fail=1 ;; esac
  [ -s "$root/secret-tool.log" ] && { echo "FAIL: '$sub' read the keyring"; fail=1; }
  assert_eq "$(pass_calls)" "0" "'$sub' makes no pass-cli call"
done

# 4c2. `share list` is the one share verb that runs: it lists what the agent can reach and
# reaches the fake with a reason. The synthetic reply comes from the fixture's _shares.json.
reset; echo "$TOKEN" > "$root/token"
echo '{"shares":[{"share_type":"Vault","name":"Infrastructure","share_role":"Manager"}]}' > "$root/vault/_shares.json"
out=$(helper share list --output json </dev/null)
assert_eq "$?" "0" "share list exits 0 ($out)"
case "$out" in *'"share_type":"Vault"'*) ;; *) echo "FAIL: share list did not pass the reply through: $out"; fail=1 ;; esac
grep -q '^share list --output json .*reason=claude-pass on testhost: share list' "$root/pass.log" || { echo "FAIL: share list carried no default reason: $(cat "$root/pass.log")"; fail=1; }
assert_eq "$(sessions_left)" "0" "share list leaves no session directory"

# 4c3. find signs in once, lists every vault in the agent's shares in that one session, prints
# only the matching active rows, and logs out. A pattern that would print every title, a short
# one, and a vault that cannot be listed are each refused or reported.
reset; echo "$TOKEN" > "$root/token"
echo '{"shares":[{"share_type":"Vault","name":"Alpha","share_role":"Editor"},{"share_type":"Vault","name":"Beta two","share_role":"Editor"},{"share_type":"Item","name":"x","share_role":"Viewer"}]}' > "$root/vault/_shares.json"
echo '{"items":[{"id":"a1","state":"Active","content":{"title":"Mail (one)"}},{"id":"a2","state":"Trashed","content":{"title":"Mail (old)"}},{"id":"a3","state":"Active","content":{"title":"Other"}}]}' > "$root/vault/_items-Alpha.json"
echo '{"items":[{"id":"b1","state":"Active","content":{"title":"SportsYou"}},{"id":"b2","state":"Active","content":{"title":"webMAIL"}}]}' > "$root/vault/_items-Beta two.json"
out=$(helper find mail </dev/null)
assert_eq "$?" "0" "find exits 0 with a match ($out)"
assert_eq "$out" "$(printf 'Alpha\ta1\tMail (one)\nBeta two\tb2\twebMAIL')" "find prints the matching active rows only"
assert_eq "$(grep -c '^login ' "$root/pass.log")" "1" "find signs in once"
assert_eq "$(grep -c '^item list ' "$root/pass.log")" "2" "find lists each vault share, and no item share"
assert_eq "$(grep -c "session=$root/run/pass-agent\.[A-Za-z0-9]* " "$root/pass.log")" "$(pass_calls)" "find keeps to one per-run session directory"
grep -q 'logout' "$root/pass.log" || { echo "FAIL: find never logged out"; fail=1; }
assert_eq "$(sessions_left)" "0" "find leaves no session directory"
out=$(helper find nomatchhere </dev/null); assert_eq "$?" "1" "find exits 1 with no match"
assert_eq "$out" "" "find prints nothing with no match"
grep -q 'logout' "$root/pass.log" || { echo "FAIL: a find with no match never logged out"; fail=1; }
assert_eq "$(sessions_left)" "0" "a find with no match leaves no session directory"
for bad in "" "ab" ".*" "a*" "(unclosed"; do
  reset; echo "$TOKEN" > "$root/token"
  out=$(helper find "$bad" </dev/null)
  assert_eq "$?" "2" "find refuses the pattern '$bad' with exit 2, never the no-match 1"
  [ -s "$root/secret-tool.log" ] && { echo "FAIL: find '$bad' read the keyring"; fail=1; }
  assert_eq "$(pass_calls)" "0" "find '$bad' makes no pass-cli call"
done
reset; echo "$TOKEN" > "$root/token"; rm "$root/vault/_items-Alpha.json"
out=$(helper find sports </dev/null)
assert_eq "$?" "2" "find exits 2 when a vault cannot be listed"
case "$out" in *"could not read a vault: Alpha"*"SportsYou"*) ;; *) echo "FAIL: find did not name the vault and still print the other match: $out"; fail=1 ;; esac
assert_eq "$(sessions_left)" "0" "a failed listing leaves no session directory"
grep -q 'logout' "$root/pass.log" || { echo "FAIL: a failed listing never logged out"; fail=1; }

# 4c4. Exit 1 means only "every vault listed, none matched": every other miss is exit 2.
items_alpha='{"items":[{"id":"a1","state":"Active","content":{"title":"Mail (one)"}}]}'
reset; echo "pst_wrong::KEY" > "$root/token"; echo "$items_alpha" > "$root/vault/_items-Alpha.json"
out=$(helper find mail </dev/null)
assert_eq "$?" "2" "find with a refused sign-in exits 2 ($out)"
assert_eq "$(sessions_left)" "0" "find with a refused sign-in leaves no session directory"
reset; echo "$TOKEN" > "$root/token"; mv "$root/vault/_shares.json" "$root/shares.keep"
out=$(helper find mail </dev/null)
assert_eq "$?" "2" "find exits 2 when the shares cannot be listed ($out)"
grep -q 'logout' "$root/pass.log" || { echo "FAIL: a failed share list never logged out"; fail=1; }
echo 'not json' > "$root/vault/_shares.json"
out=$(helper find mail </dev/null); assert_eq "$?" "2" "find exits 2 on a share list that is not JSON"
mv "$root/shares.keep" "$root/vault/_shares.json"
# An earlier vault matches and a later one fails: the match prints, and the exit is 2.
reset; echo "$TOKEN" > "$root/token"; rm -f "$root/vault/_items-Beta two.json"
out=$(helper find mail </dev/null)
assert_eq "$?" "2" "a match followed by a failed vault exits 2"
case "$out" in *"Alpha	a1	Mail (one)"*) ;; *) echo "FAIL: the earlier match did not print: $out"; fail=1 ;; esac
# A reply that is JSON but no item list is a failed vault, not an empty one.
for reply in '{"items":null}' '{"error":"denied"}' '"text"'; do
  reset; echo "$TOKEN" > "$root/token"; echo "$reply" > "$root/vault/_items-Beta two.json"
  out=$(helper find nomatchhere </dev/null)
  assert_eq "$?" "2" "a vault reply of $reply exits 2"
done
# A title that is no string, and a control character in one, neither break a row nor reach it raw.
reset; echo "$TOKEN" > "$root/token"
printf '{"items":[{"id":"b1","state":"Active","content":{"title":12345}},{"id":"b2","state":"Active","content":{"title":"web\\u001b[31mmail"}}]}' > "$root/vault/_items-Beta two.json"
out=$(helper find 'mail|123' </dev/null)
assert_eq "$?" "0" "odd titles still match ($out)"
assert_eq "$out" "$(printf 'Alpha\ta1\tMail (one)\nBeta two\tb1\t12345\nBeta two\tb2\tweb [31mmail')" "a number matches as text, and an escape character prints as a space"
# A pattern that passes the gate but matches more than 25 items prints no title and exits 2.
reset; echo "$TOKEN" > "$root/token"
jq -cn '{items: [range(26) | {id: "m\(.)", state: "Active", content: {title: "Mailbox \(.)"}}]}' > "$root/vault/_items-Beta two.json"
out=$(helper find '...' </dev/null)
assert_eq "$?" "2" "a pattern with too many matches exits 2"
case "$out" in *"matched 27 items, over 25"*) ;; *) echo "FAIL: too many matches did not say so: $out"; fail=1 ;; esac
case "$out" in *Mail*) echo "FAIL: too many matches still printed a title: $out"; fail=1 ;; esac
assert_eq "$(sessions_left)" "0" "too many matches leaves no session directory"
# The limit is a constant: a value in the environment is neither used nor evaluated.
reset; echo "$TOKEN" > "$root/token"
out=$(cd "$root" && env CLAUDE_PASS_FIND_MAX='BASH_VERSINFO[$(touch PROOF)0]' FIND_MAX='BASH_VERSINFO[$(touch PROOF)0]' \
  HOME="$root/home" PATH="$root/bin:$PATH" XDG_RUNTIME_DIR="$root/run" WS_HOST=testhost \
  FAKE_PASS_LOG="$root/pass.log" FAKE_PASS_FIXTURE="$root/vault" bash "$HELPER" find '...' 2>&1 </dev/null)
assert_eq "$?" "2" "a limit from the environment changes nothing ($out)"
[ -e "$root/PROOF" ] && { echo "FAIL: a limit from the environment ran a command"; fail=1; }
# No vault among the shares, and a session directory that cannot be made, are exit 2 too.
reset; echo "$TOKEN" > "$root/token"; cp "$root/vault/_shares.json" "$root/shares.keep"
echo '{"shares":[{"share_type":"Item","name":"x"}]}' > "$root/vault/_shares.json"
out=$(helper find mail </dev/null); assert_eq "$?" "2" "find exits 2 when the shares hold no vault"
mv "$root/shares.keep" "$root/vault/_shares.json"
reset; echo "$TOKEN" > "$root/token"
out=$(env HOME="$root/home" PATH="$root/bin:$PATH" XDG_RUNTIME_DIR="$root/no-such-dir" WS_HOST=testhost \
  FAKE_PASS_LOG="$root/pass.log" FAKE_PASS_FIXTURE="$root/vault" bash "$HELPER" find mail 2>&1 </dev/null)
assert_eq "$?" "2" "find exits 2 when no session directory can be made ($out)"

# 4d. A reason over 300 characters is refused before the token is read.
reset; echo "$TOKEN" > "$root/token"
long=$(printf 'x%.0s' $(seq 301))
out=$(env CLAUDE_PASS_REASON="$long" HOME="$root/home" PATH="$root/bin:$PATH" XDG_RUNTIME_DIR="$root/run" \
  WS_HOST=testhost FAKE_PASS_LOG="$root/pass.log" bash "$HELPER" item list 2>&1 </dev/null)
assert_eq "$?" "1" "an over-long reason exits 1"
case "$out" in *"1 to 300 characters"*) ;; *) echo "FAIL: an over-long reason did not say so: $out"; fail=1 ;; esac
assert_eq "$(pass_calls)" "0" "an over-long reason makes no pass-cli call"

# 5. --status names the path without printing the token or calling pass-cli.
reset; echo "$TOKEN" > "$root/token"
out=$(helper --status)
assert_eq "$out" "path=proton host=testhost" "--status with a token"
assert_eq "$(pass_calls)" "0" "--status makes no pass-cli call"
reset
out=$(helper --status)
assert_eq "$out" "path=none host=testhost" "--status without a token"

exit "$fail"
