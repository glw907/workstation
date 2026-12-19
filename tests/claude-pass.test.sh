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
    "item share" "item member" "item delete" "folder delete" \
    "item alias delete" "item alias update"; do
  reset; echo "$TOKEN" > "$root/token"
  read -ra words <<< "$sub"
  out=$(helper "${words[@]}" -- true </dev/null)
  assert_eq "$?" "1" "'$sub' is refused with exit 1"
  case "$out" in *"subcommand '$sub' is not allowed"*) ;; *) echo "FAIL: '$sub' refusal did not say so: $out"; fail=1 ;; esac
  [ -s "$root/secret-tool.log" ] && { echo "FAIL: '$sub' read the keyring"; fail=1; }
  assert_eq "$(pass_calls)" "0" "'$sub' makes no pass-cli call"
done

# 4c1. `item alias create` is the one alias verb that runs, and it reaches the fake with a reason.
reset; echo "$TOKEN" > "$root/token"
out=$(helper item alias create --prefix site --vault-name Private </dev/null)
assert_eq "$?" "0" "item alias create exits 0 ($out)"
grep -q '^item alias create --prefix site --vault-name Private .*reason=claude-pass on testhost: item alias' "$root/pass.log" || { echo "FAIL: item alias create did not reach pass-cli with a reason: $(cat "$root/pass.log")"; fail=1; }
assert_eq "$(sessions_left)" "0" "item alias create leaves no session directory"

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

# 4c5. inventory signs in once, views each active item, and writes only allowlisted metadata to
# a private file. The fixtures copy the key paths of the 2026-12-18 shape probe: a listing's
# folders[] and items[].folder_id, a view's item.content.content.<Type>, item.alias_email, and
# extra_fields elements of name and one tagged content key (from pass-cli's source). SENTINEL
# or KEEPOUT marks every secret: a password, a TOTP URI, two notes, a hidden field, a card
# number, and a stderr line. None may reach the file, stdout, or stderr. The login l1's own
# secrets carry KEEPOUT, so that the compare's six-character runs leave its SENTINEL URLs to
# the URL narrowing those URLs test.
inv_dir="$root/home/.local/state/credential-hygiene"
inv="$inv_dir/inventory.jsonl"
inv_fixtures() {
  rm -rf "$inv_dir" "$root/vault"/_view-*.json
  echo '{"shares":[{"share_type":"Vault","name":"Alpha","share_role":"Editor"},{"share_type":"Vault","name":"Beta two","share_role":"Editor"}]}' > "$root/vault/_shares.json"
  cat > "$root/vault/_items-Alpha.json" <<'EOF'
{"folders":[{"folder_id":"f1","folder_name":"Proj\\One","parent_id":null}],"items":[
 {"id":"l1","item_type":"login","state":"Active","title":"Fixture Login","folder_id":"f1","flags":[],"create_time":"2026-01-02T03:04:05","modify_time":"2026-02-03T04:05:06","share_id":"s1","vault_id":"v1"},
 {"id":"a1","item_type":"alias","state":"Active","title":"Fixture Alias","flags":["AliasDisabled"],"create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","share_id":"s1","vault_id":"v1"},
 {"id":"n1","item_type":"note","state":"Active","title":"Fixture Note","flags":[],"create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","share_id":"s1","vault_id":"v1"},
 {"id":"c1","item_type":"credit_card","state":"Active","title":"Fixture Card","flags":[],"create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","share_id":"s1","vault_id":"v1"},
 {"id":"t1","item_type":"login","state":"Trashed","title":"Fixture Trashed","flags":[],"create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","share_id":"s1","vault_id":"v1"}]}
EOF
  echo '{"folders":[],"items":[{"id":"b1","item_type":"login","state":"Active","title":"Beta Login","flags":[],"create_time":"2026-03-04T05:06:07","modify_time":"2026-03-04T05:06:07","share_id":"s2","vault_id":"v2"}]}' > "$root/vault/_items-Beta two.json"
  cat > "$root/vault/_view-l1.json" <<'EOF'
{"attachments":[{"id":"x"}],"item":{"id":"l1","share_id":"s1","vault_id":"v1","state":"Active","flags":[],"pinned":false,
 "create_time":"2026-01-02T03:04:05","modify_time":"2026-02-03T04:05:06","last_use_time":null,"folder_id":"f1",
 "content":{"title":"Fixture\u001bLogin","note":"Sign in as fixture-user\nSENTINEL-NOTE-LOGIN","item_uuid":"u1","custom_icon":null,"platform_specific":null,
  "extra_fields":[{"name":"Recovery field","content":{"Hidden":"KEEPOUT-HIDDEN keepout-hw-5678"}},{"name":"Backup 2FA","content":{"Totp":"otpauth://totp/x?secret=KEEPOUTB"}},
   {"name":{"x":"KEEPOUT-OBJTITLE"},"content":{"Text":"SENTINEL-TEXT for bare.example"}},{"name":"Odd key","content":{"Hidden\n":"KEEPOUT-ODD"}}],
  "content":{"Login":{"email":"  Keepout-Hidden  ","username":"fixture-user","password":"KEEPOUT.PASS.PHRASE",
   "urls":["https://fixture.example/login","https://u:SENTINEL-URLPW@fixture.example/next?token=SENTINEL-Q#SENTINEL-F","u:SENTINEL-BARE@bare.example/p",
    "https://fixture.example/x?t=SENTINEL-NL\nmore","https://u:p?SENTINEL-QPW@fixture.example/","https://u:pa/SENTINEL-SLASHPW@fixture.example/",
    "//u:SENTINEL-NOSCHEME@fixture.example/x","https://hooks.example/services/SENTINEL-PATH",
    "https://fixture.example?key=me@SENTINEL-QAT","https://fixture.example#x@SENTINEL-FAT",
    "SENTINEL-TOKEN","https://SENTINEL-HOSTPW","https://SENTINEL-PIN:12345","SENTINELSCHEME://fixture.example",
    "https://fixture.example\nSENTINEL-NL2","https://fixture.example\n","KEEPOUT.PASS.PHRASE","https://keepout.pass.phrase/","keepouttotp.example","https://keepoutb.example",
    "keepout-hw-5678.example","https://keepout-odd.example"],"totp_uri":"otpauth://totp/x?issuer=a;secret=KEEP%20OUTTOTP",
   "passkeys":[{"key_id":"SENTINEL-PASSKEY"}],"autofill_urls":[{"mode":"x","url":"https://fixture.example/login"}]}}}}}
EOF
  cat > "$root/vault/_view-a1.json" <<'EOF'
{"attachments":[],"item":{"id":"a1","share_id":"s1","vault_id":"v1","state":"Active","flags":["AliasDisabled"],"pinned":false,
 "create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","last_use_time":null,"alias_email":"fixture.alias@example.test",
 "content":{"title":"Fixture Alias","note":"","item_uuid":"u2","custom_icon":null,"platform_specific":null,"extra_fields":[],"content":{"Alias":null}}}}
EOF
  cat > "$root/vault/_view-n1.json" <<'EOF'
{"attachments":[],"item":{"id":"n1","share_id":"s1","vault_id":"v1","state":"Active","flags":[],"pinned":false,
 "create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","last_use_time":null,
 "content":{"title":"Fixture Note","note":"SENTINEL-NOTE","item_uuid":"u3","custom_icon":null,"platform_specific":null,"extra_fields":[],"content":{"Note":null}}}}
EOF
  cat > "$root/vault/_view-c1.json" <<'EOF'
{"attachments":[],"item":{"id":"c1","share_id":"s1","vault_id":"v1","state":"Active","flags":[],"pinned":false,
 "create_time":"2026-01-02T03:04:05","modify_time":"2026-01-02T03:04:05","last_use_time":null,
 "content":{"title":"Fixture Card","note":"","item_uuid":"u4","custom_icon":null,"platform_specific":null,"extra_fields":[],
  "content":{"CreditCard":{"cardholder_name":"SENTINEL-HOLDER","number":"SENTINEL-CARD","verification_code":"SENTINEL-CVV","pin":"SENTINEL-PIN"}}}}}
EOF
  cat > "$root/vault/_view-b1.json" <<'EOF'
{"attachments":[],"item":{"id":"b1","share_id":"s2","vault_id":"v2","state":"Active","flags":[],"pinned":false,
 "create_time":"2026-03-04T05:06:07","modify_time":"2026-03-04T05:06:07","last_use_time":null,
 "content":{"title":"Beta Login","note":"","item_uuid":"u5","custom_icon":null,"platform_specific":null,"extra_fields":[],
  "content":{"Login":{"email":"","username":"x-Sentinel.Two . Words","password":"Sentinel.Two.Words\n","urls":["sentinel.two.words"],"totp_uri":"","passkeys":[],"autofill_urls":[]}}}}}
EOF
}
inv_reset() { reset; echo "$TOKEN" > "$root/token"; inv_fixtures; }
# The inventory paces its views with sleep; a no-op sleep first on PATH keeps the suite fast.
mkdir -p "$root/invbin"; printf '#!/usr/bin/env bash\nexit 0\n' > "$root/invbin/sleep"; chmod +x "$root/invbin/sleep"
inv_run() {  # inv_run [args...]: stdout to $root/inv.out, stderr to $root/inv.err; returns the exit code
  env HOME="$root/home" PATH="$root/invbin:$root/bin:$PATH" XDG_RUNTIME_DIR="$root/run" WS_HOST=testhost \
    FAKE_PASS_LOG="$root/pass.log" FAKE_PASS_FIXTURE="$root/vault" FAKE_PASS_NOISE=1 \
    FAKE_PASS_VIEW_STDERR="SENTINEL-STDERR" bash "$HELPER" inventory "$@" > "$root/inv.out" 2> "$root/inv.err" </dev/null
}
# Every secret in the fixture carries one of these marks, so a hit on either is a leak.
leak='SENTINEL|KEEPOUT'
inv_reset; mkdir -p "$inv_dir"; echo stale > "$inv_dir/.inventory.AbC123"; touch -d '2 hours ago' "$inv_dir/.inventory.AbC123"
inv_run; rc=$?
assert_eq "$rc" "0" "inventory exits 0 ($(cat "$root/inv.err"))"
assert_eq "$(cat "$root/pass.log.core")" "0" "pass-cli runs with core dumps off"
(( 16#$(cat "$root/pass.log.sigign") & 4 )) || { echo "FAIL: login does not ignore Ctrl-\\"; fail=1; }
assert_eq "$(cat "$root/inv.out")" "$(printf 'Alpha\t4\t1\nBeta two\t1\t0\ntotal\t5\t1')" "inventory prints vault, active, and trashed counts and a total"
assert_eq "$(stat -c %a "$inv_dir") $(stat -c %a "$inv" 2>/dev/null)" "700 600" "the folder is 700 and the file 600"
assert_eq "$(ls -A "$inv_dir")" "inventory.jsonl" "the folder holds inventory.jsonl alone, with an earlier run's temp file gone"
for f in "$inv" "$root/inv.out" "$root/inv.err"; do
  grep -qiE "$leak" "$f" && { echo "FAIL: a secret value reached $(basename "$f"): $(grep -oiE "($leak)[A-Z0-9.-]*" "$f" | sort -u | tr '\n' ' ')"; fail=1; }
done
case "$(cat "$root/inv.err")" in *"stderr lines, counted and not kept"*) ;; *) echo "FAIL: inventory did not count pass-cli's stderr: $(cat "$root/inv.err")"; fail=1 ;; esac
assert_eq "$(wc -l < "$inv")" "5" "one line per active item"
assert_eq "$(jq -s '[.[] | select(.vault == null or .id == null or .type == null or .title == null)] | length' "$inv")" "0" "every line has a vault, id, type, and title"
assert_eq "$(jq -c 'select(.id == "l1")' "$inv")" \
  '{"vault":"Alpha","folder":"Proj\\One","id":"l1","title":"Fixture Login","type":"login","created":"2026-01-02T03:04:05","modified":"2026-02-03T04:05:06","note":true,"totp":true,"attachments":1,"fields":[{"title":"Recovery field","type":"Hidden"},{"title":"Backup 2FA","type":"Totp"},{"title":"","type":"Text"},{"title":"Odd key","type":"unknown"}],"username":"fixture-user","email":null,"urls":["https://fixture.example","https://fixture.example","bare.example","https://fixture.example","https://hooks.example"],"redacted":["email","urls"],"passkeys":1}' \
  "a login's line holds its metadata, folder, username, each URL's scheme and host or nothing, and custom field titles and types, and nothing else"
assert_eq "$(jq -c 'select(.id == "a1") | [.alias, .type, .folder, .note, (has("username"))]' "$inv")" '["fixture.alias@example.test","alias",null,false,false]' "an alias line carries its address"
assert_eq "$(jq -c 'select(.id == "n1") | [.type, .note, .totp]' "$inv")" '["note",true,false]' "a note line says a note exists"
assert_eq "$(jq -c 'select(.id == "c1") | keys' "$inv")" '["attachments","created","fields","folder","id","modified","note","title","totp","type","vault"]' "an unknown type carries the common keys only"
assert_eq "$(jq -r 'select(.id == "c1") | .type' "$inv")" "credit_card" "an unknown type is counted under its own type"
assert_eq "$(jq -c 'select(.id == "b1") | [.vault, .username, .email, .totp, .redacted]' "$inv")" '["Beta two",null,null,false,["username","urls"]]' "an empty email is null, and a sign-in name holding the password is dropped and named"
assert_eq "$(grep -c '^login ' "$root/pass.log")" "1" "inventory signs in once"
assert_eq "$(grep -c '^item view ' "$root/pass.log")" "5" "inventory views the active items only"
grep -q 'item view .*--item-id=t1' "$root/pass.log" && { echo "FAIL: inventory viewed a trashed item"; fail=1; }
grep -q 'logout' "$root/pass.log" || { echo "FAIL: inventory never logged out"; fail=1; }
assert_eq "$(sessions_left)" "0" "inventory leaves no session directory"

# 4c6. A third view that fails ends the run with exit 2: no inventory.jsonl, no temp file, and
# a file from an earlier run is left as it was.
inv_reset; rm "$root/vault/_view-n1.json"
inv_run; rc=$?
assert_eq "$rc" "2" "a failing third view exits 2"
assert_eq "$(ls -A "$inv_dir" 2>/dev/null)" "" "a failing third view leaves no file"
grep -qiE "$leak" "$root/inv.out" "$root/inv.err" && { echo "FAIL: a failed run printed a secret value"; fail=1; }
grep -q 'logout' "$root/pass.log" || { echo "FAIL: a failed inventory never logged out"; fail=1; }
assert_eq "$(sessions_left)" "0" "a failed inventory leaves no session directory"
inv_reset; mkdir -p "$inv_dir"; echo old > "$inv"; rm "$root/vault/_view-b1.json"
inv_run; rc=$?
assert_eq "$rc $(cat "$inv") $(ls -A "$inv_dir" | tr '\n' ' ')" "2 old inventory.jsonl " "a failed run leaves an earlier inventory as it was"
inv_reset; echo '{"items":null}' > "$root/vault/_items-Beta two.json"
inv_run; assert_eq "$? $(ls -A "$inv_dir" 2>/dev/null)" "2 " "a vault listing that is no list exits 2 with no file"
inv_reset; echo '{"items":[{"id":"b1","state":"Active"},{"id":null,"state":"Active","password":"SENTINEL-LISTPW"}]}' > "$root/vault/_items-Beta two.json"
inv_run; assert_eq "$? $(ls -A "$inv_dir" 2>/dev/null) $(grep -c 'could not list a vault' "$root/inv.err")" "2  1" "an active item with no id fails its listing: exit 2, no file"
grep -qiE "$leak" "$root/inv.out" "$root/inv.err" && { echo "FAIL: a listing with no id printed a secret value"; fail=1; }
grep -q 'logout' "$root/pass.log" || { echo "FAIL: a listing with no id never logged out"; fail=1; }
inv_reset; jq -c '.item.content.title = "B\u009b31mC\u202eD\u2066E\u200bF\udb40\udc41G\u2028H\ufe0fI\u2060J"' "$root/vault/_view-b1.json" > "$root/vault/_view-b1.c1"
mv "$root/vault/_view-b1.c1" "$root/vault/_view-b1.json"
inv_run; assert_eq "$? $(jq -r 'select(.id == "b1") | .title' "$inv")" "0 B 31mC D E F G H I J" "C1 controls, bidi marks, zero-width, tag, and separator characters become spaces"
inv_reset; jq -c '.item.content.content.Login.username = "Sentinel.Two\u200b.Words"' "$root/vault/_view-b1.json" > "$root/vault/_view-b1.zw"
mv "$root/vault/_view-b1.zw" "$root/vault/_view-b1.json"
inv_run; assert_eq "$? $(jq -c 'select(.id == "b1") | [.username, (.redacted | index("username") != null)]' "$inv")" "0 [null,true]" "a sign-in name hiding the password behind a zero-width space is dropped"
inv_reset; jq -c '.item.content.content.Login.username = "Sentinel.Two\u034f.Words"' "$root/vault/_view-b1.json" > "$root/vault/_view-b1.zw"
mv "$root/vault/_view-b1.zw" "$root/vault/_view-b1.json"
inv_run; assert_eq "$? $(jq -c 'select(.id == "b1") | [.username, (.redacted | index("username") != null)]' "$inv")" "0 [null,true]" "a sign-in name hiding the password behind a combining mark is dropped"
inv_reset; cat "$root/vault/_view-b1.json" "$root/vault/_view-b1.json" > "$root/vault/_view-b1.two"
mv "$root/vault/_view-b1.two" "$root/vault/_view-b1.json"
inv_run; assert_eq "$? $(ls -A "$inv_dir" 2>/dev/null)" "2 " "a view reply of two JSON values exits 2 with no file"
# 4c7. The send-back fixes, one case per review finding. inv_case ID LABEL MARKS EDIT WANT
# rebuilds the fixtures, edits item ID's view with the jq EDIT, runs the inventory, and checks
# that the jq WANT on ID's line prints true and that no line of MARKS (fixed strings, case
# ignored) reaches the file, stdout, or stderr. Each case's secrets share no six-character run
# with its other secrets, so each value is caught only by the fix its case names.
inv_case() {
  inv_reset
  jq -c "$4" "$root/vault/_view-$1.json" > "$root/vault/_view-$1.case" && mv "$root/vault/_view-$1.case" "$root/vault/_view-$1.json"
  inv_run; local rc=$?
  assert_eq "$rc $(jq -c --arg id "$1" "select(.id == \$id) | $5" "$inv" 2>&1)" "0 true" "$2"
  if grep -qiF -f <(printf '%s\n' "$3") "$inv" "$root/inv.out" "$root/inv.err"; then echo "FAIL: $2: its sentinel reached the output"; fail=1; fi
}
b1login='.item.content.content.Login'
# Finding 2: a secret in an item title or a custom field title, on a login and on a note.
inv_case b1 "a title and a field title holding the item's secrets are blanked and named" "sentinel2" \
  "$b1login += {password: \"Sentinel2TitlePw\", urls: [], username: \"beta-user\"} | .item.content.title = \"Beta Sentinel2TitlePw\"
   | .item.content.extra_fields = [{name: \"Sentinel2FieldPw key\", content: {Hidden: \"Sentinel2FieldPw\"}}]" \
  '[.title, .fields[0].title, .redacted] == ["", "", ["title", "fields"]]'
inv_case n1 "a note's title holding its hidden field is blanked and named" "sentinel2note" \
  '.item.content.title = "Fixture Note Sentinel2NoteKey" | .item.content.extra_fields = [{name: "Code", content: {Hidden: "Sentinel2NoteKey"}}]' \
  '[.title, .fields[0].title, .redacted] == ["", "Code", ["title"]]'
# Finding 4: part of a password in a sign-in name and an email.
inv_case b1 "a sign-in name and an email holding part of the password are dropped" "sentinel4" \
  "$b1login += {password: \"Qm4-Sentinel4Kz-9Wr\", urls: [], username: \"sentinel4kz\", email: \"Kz-9Wr.Sentinel4@example.test\"}" \
  '[.username, .email, .redacted] == [null, null, ["username", "email"]]'
inv_case b1 "a sign-in name holding part of a password that contains secret= is dropped" "sentinel4b" \
  "$b1login += {password: \"Sentinel4bLongPw&secret=x\", urls: [], username: \"sentinel4blongpw\"}" \
  '[.username, .redacted] == [null, ["username"]]'
# Finding 6: a Hidden value nested inside a Text field, and one nested inside a Hidden field.
inv_case b1 "a sign-in name holding a Hidden value nested inside a Text field is dropped" "sentinel6" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Sentinel6Wrapped\"}
   | .item.content.extra_fields = [{name: \"N1\", content: {Text: {Hidden: \"Sentinel6Wrapped\"}}}]" \
  '[.username, .redacted, [.fields[].title]] == [null, ["username"], ["N1"]]'
inv_case b1 "values holding a string or number nested inside a Hidden field are dropped" "$(printf 'kq8deep6\n913757')" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"user-913757\", email: \"kq8deep6value@example.test\"}
   | .item.content.extra_fields = [{name: \"N2\", content: {Hidden: {value: [\"Kq8Deep6Value\", 913757]}}}]" \
  '[.username, .email, .redacted, [.fields[].title]] == [null, null, ["username", "email"], ["N2"]]'
# Finding 7: a password in another case, in letters that have no decomposition, then in a
# decomposed form, in fullwidth letters, and with visible separators inside. Last, a secret
# made only of invisible characters.
inv_case b1 "a sign-in name holding the password in another Unicode case is dropped" \
  "$(jq -rn '"\u00f8\u00e6\u0142\u0111\u00fe\u014b", "\u00d8\u00c6\u0141\u0110\u00de\u014a"')" \
  "$b1login += {password: \"\u00d8\u00c6\u0141\u0110\u00de\u014a\u03a3\u039f\u03a6\u0399\u0391\", urls: [], username: \"\u00f8\u00e6\u0142\u0111\u00fe\u014b\u03c3\u03bf\u03c6\u03b9\u03b1\"}" \
  '[.username, .redacted] == [null, ["username"]]'
inv_case b1 "values holding a secret in a decomposed or fullwidth form are dropped" \
  "$(jq -rn '"c\u0327e\u0301n\u0303", "\uff31\uff37\uff25\uff32"')" \
  "$b1login += {password: \"\u00e7\u00e9\u00f1\u00f5\u0155\u00e0\u00e8\u00ec\u00f2\u00f9\", urls: [],
     email: \"c\u0327e\u0301n\u0303o\u0303r\u0301a\u0300e\u0300i\u0300o\u0300u\u0300@x.test\",
     username: \"\uff31\uff37\uff25\uff32\uff34\uff39\uff35\uff29\uff2f\uff30\uff17\"}
   | .item.content.extra_fields = [{name: \"N1\", content: {Hidden: \"QWERTYUIOP7\"}}]" \
  '[.username, .email, .redacted] == [null, null, ["username", "email"]]'
inv_case b1 "values holding a secret with visible separators inside are dropped" "$(printf 'tin.el7\ntin-el7')" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [\"https://sen-tin-el7-sep.example/\"], username: \"Sen.tin.el7.Sep\"}
   | .item.content.extra_fields = [{name: \"N1\", content: {Hidden: \"Sentinel7Sep\"}}]" \
  '[.username, .urls, .redacted] == [null, [], ["username", "urls"]]'
inv_case b1 "a secret made only of invisible characters drops every written string" \
  "$(jq -rn '"\u00a0\u034f\u3000"')" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"x\u00a0\u034f\u3000y\"}
   | .item.content.extra_fields = [{name: \"N1\", content: {Hidden: \"\u00a0\u034f\u3000\"}}]" \
  '[.title, .username, .fields[0].title, .redacted] == ["", null, "", ["username", "title", "fields"]]'
# A modifier letter (Unicode Lm) between short pieces of the password is a separator.
inv_case b1 "a sign-in name holding the password split by modifier letters is dropped" "lmsep" \
  "$b1login += {password: \"lmsepHorseBattery10\", urls: [], username: \"lmsep\u02bcHorse\u02bcBatte\u02bcry10\"}" \
  '[.username, .redacted] == [null, ["username"]]'
# A field in a shape the probe never saw: string content, or a value beside the name. Every
# value in a field but its name is a secret.
inv_case b1 "values holding a field value in an unexpected shape are dropped" "$(printf 'sentinel8\nqx7bare')" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Sentinel8FlatPw\"}
   | .item.content.title = \"Beta Sentinel8StrPw\"
   | .item.content.extra_fields = [{name: \"API\", content: \"Sentinel8StrPw\"}, {name: \"Key\", type: \"Hidden\", value: \"Sentinel8FlatPw\"},
       \"Qx7BareVal5\"] | $b1login.email = \"qx7bareval5@example.test\"" \
  '[.title, .username, .email, .redacted] == ["", null, null, ["username", "email", "title"]]'
# A login with no Login.password key can't be compared, so every written string is dropped.
inv_case b1 "values holding a field value in a list that is not an array are dropped" "zv4mapval" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Zv4MapVal88\"}
   | .item.content.title = \"Beta zv4mapval88\"
   | .item.content.extra_fields = {API: {Hidden: \"Zv4MapVal88\"}}" \
  '[.title, .username, .redacted] == ["", null, ["username", "title"]]'
inv_case b1 "a sign-in name holding a Hidden value nested in a field's name is dropped" "zq9nameobj" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Zq9NameObj77\"}
   | .item.content.extra_fields = [{name: {Hidden: \"Zq9NameObj77\"}, content: {Text: \"x\"}}]" \
  '[.username, .redacted] == [null, ["username"]]'
inv_case b1 "a sign-in name holding a field's unwritten title is dropped" "zq9titlekey" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Zq9TitleKey77\"}
   | .item.content.extra_fields = [{name: \"N\", title: \"Zq9TitleKey77\", content: {Text: \"x\"}}]" \
  '[.username, .redacted, [.fields[].title]] == [null, ["username"], ["N"]]'
inv_case b1 "values holding a Login value, item key, or content key it does not know are dropped" "$(printf 'wv3login\nwv3item\nwv3side')" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Wv3LoginVal\", email: \"wv3sideval@example.test\", totp: \"Wv3LoginVal\"}
   | .item.content.title = \"Beta Wv3ItemVal\" | .item.content.extra = {k: \"Wv3ItemVal\"}
   | .item.content.content.sections = [{v: \"Wv3SideVal\"}]" \
  '[.title, .username, .email, .redacted] == ["", null, null, ["username", "email", "title"]]'
inv_case b1 "values holding a string on the item or beside it in the reply are dropped" "$(printf 'yu6itemlvl\nyu6toplvl')" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"Yu6ItemLvl\", email: \"yu6toplvl@example.test\"}
   | .item.vault_extra = {Hidden: \"Yu6ItemLvl\"} | .extra_fields = [{content: {Hidden: \"Yu6TopLvl\"}}]" \
  '[.username, .email, .redacted] == [null, null, ["username", "email"]]'
inv_case b1 "a sign-in name holding a password with Hangul fillers inside is dropped" "ab3def5ghi7j" \
  "$b1login += {password: \"Ab3d\u3164Ef5g\u3164Hi7j\", urls: [], username: \"ab3def5ghi7j\"}" \
  '[.username, .redacted] == [null, ["username"]]'
inv_case b1 "a sign-in name holding the password percent-encoded is dropped" "%50%71%34" \
  "$b1login += {password: \"Pq4Wz8Kt9\", urls: [], username: \"%50%71%34%57%7A%38%4B%74%39\"}" \
  '[.username, .redacted] == [null, ["username"]]'
inv_case b1 "a sign-in name holding part of the TOTP secret is dropped" "jbswy3dpeh" \
  "$b1login += {password: \"Plain-Pw-01\", urls: [], username: \"jbswy3dpeh\", totp_uri: \"otpauth://totp/x?secret=JBSWY3DPEHPK3PXP\"}" \
  '[.username, .redacted] == [null, ["username"]]'
inv_case b1 "a URL whose narrowed form holds the password is dropped" "ttpsxa77" \
  "$b1login += {password: \"Ttpsxa77\", urls: [\"https://u@xa77.example/\"], username: \"beta-user\"}" \
  '[.urls, .redacted] == [[], ["urls"]]'
inv_case b1 "a login with no password key drops every written string" "sentinel9" \
  "$b1login |= (del(.password) + {urls: [], username: \"sentinel9user\"}) | .item.content.title = \"Sentinel9 title\"
   | .item.content.extra_fields = []" \
  '[.title, .username, .redacted] == ["", null, ["username", "title"]]'
# A folder name holding the item's password is dropped and named. Only l1 sits in folder f1.
inv_reset
jq -c '.folders[0].folder_name = "Proj Sentinel11FolderPw"' "$root/vault/_items-Alpha.json" > "$root/vault/_items-Alpha.case" &&
  mv "$root/vault/_items-Alpha.case" "$root/vault/_items-Alpha.json"
jq -c '.item.content.content.Login.password = "Sentinel11FolderPw"' "$root/vault/_view-l1.json" > "$root/vault/_view-l1.case" &&
  mv "$root/vault/_view-l1.case" "$root/vault/_view-l1.json"
inv_run; assert_eq "$? $(jq -c 'select(.id == "l1") | [.folder, (.redacted | index("folder") != null)]' "$inv")" "0 [null,true]" \
  "a folder name holding the item's password is dropped and named"
grep -qiF sentinel11 "$inv" "$root/inv.out" "$root/inv.err" && { echo "FAIL: a folder name holding the password reached the output"; fail=1; }
# A TERM during a view, then a second TERM during the logout, still leaves no session or temp file.
inv_reset
FAKE_PASS_KILL_PARENT=1 inv_run; rc=$?
assert_eq "$rc $(ls -A "$inv_dir" 2>/dev/null)" "2 " "a TERM during a view, then another during logout, exits 2 with no file"
assert_eq "$(sessions_left)" "0" "a second TERM during logout leaves no session directory"
inv_reset
inv_run extra; rc=$?
assert_eq "$rc" "2" "inventory refuses an argument with exit 2"
[ -s "$root/secret-tool.log" ] && { echo "FAIL: inventory with an argument read the keyring"; fail=1; }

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
