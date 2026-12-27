#!/usr/bin/env bash
# cairn-run-gate.test.sh: prove the vanish handling (AW-17), the old-script state directory
# compatibility, and the receipts (2026-10-08), against this worktree's own copy of the script, never the live
# ~/.local/bin/cairn-run-gate. Each case isolates TMPDIR to a fresh fixture root and drives the
# script's own key derivation (sha256sum of PWD + gate string) so a case can pre-stage the exact
# state directory the script will read. CAIRN_GATE_POLL_INTERVAL and CAIRN_GATE_GRACE are set
# short throughout, so a dead-pid case resolves in about a second instead of the 5s/15s default.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
REPO_ROOT="$(pwd)"
SCRIPT="$REPO_ROOT/bin/.local/bin/cairn-run-gate"
fail=0

fixture_root="$(mktemp -d)"
work_dir="$(mktemp -d)"
slices=()
cleanup() {
  if [ "${#slices[@]}" -gt 0 ]; then
    systemctl --user revert "${slices[@]}" >/dev/null 2>&1
    systemctl --user stop "${slices[@]}" 2>/dev/null
  fi
  rm -rf "$fixture_root" "$work_dir"
}
trap cleanup EXIT

# Defines the named functions of the script in this shell.
load_fns() {
  local fn
  for fn in "$@"; do eval "$(sed -n "/^$fn()/,/^}/p" "$SCRIPT")"; done
}
# poll_until <tries> <command...>: runs the command every 0.1s until it succeeds.
poll_until() {
  local i tries="$1"
  shift
  for i in $(seq 1 "$tries"); do
    "$@" && return 0
    command sleep 0.1
  done
  return 1
}

# The gatedir the script computes as "${TMPDIR:-/tmp}/cairn-gate-$(id -u)". Point TMPDIR at the
# fixture root so no case touches a real gate's state.
export TMPDIR="$fixture_root"
# Receipts go to the fixture root too, never the real ~/.local/state store.
export CAIRN_GATE_RECEIPT_DIR="$fixture_root/receipts"
# A caller that exports a lane would change every fingerprint and the lane cases below.
unset CAIRN_GATE_LANE
# The gate runs this suite inside a detached run that exports the foreground marker; each case
# that needs it sets it per call.
unset CAIRN_RUN_GATE_ACTIVE
gatedir="$TMPDIR/cairn-gate-$(id -u)"
# Run records go to the fixture root too, never ~/.local/state; a case that reads them points the
# variable at a directory of its own.
export CAIRN_GATE_RECORDS_DIR="$fixture_root/records"

key_for() {
  # Mirror the script's own key: sha256sum of "$PWD\n$gate", first 16 hex chars.
  printf '%s\n%s' "$1" "$2" | sha256sum | cut -c1-16
}

dead_pid() {
  ( exit 0 ) &
  local p=$!
  wait "$p" 2>/dev/null
  echo "$p"
}

assert_contains() {
  local haystack="$1" needle="$2" label="$3"
  if ! grep -qF -- "$needle" <<<"$haystack"; then
    echo "FAIL: $label: expected output to contain: $needle"
    fail=1
  fi
}

assert_not_contains() {
  local haystack="$1" needle="$2" label="$3"
  if grep -qF -- "$needle" <<<"$haystack"; then
    echo "FAIL: $label: expected output NOT to contain: $needle"
    fail=1
  fi
}

assert_eq() {
  local got="$1" want="$2" label="$3"
  if [ "$got" != "$want" ]; then
    echo "FAIL: $label: got '$got', want '$want'"
    fail=1
  fi
}

# --- AW-17: a staged state directory with a dead pid and no status file exits 75 with the
# vanish line, and prints no "gate exit:" (that marker is reserved for a terminal result).
gate1="echo case1 $$"
key1=$(key_for "$work_dir" "$gate1")
state1="$gatedir/$key1"
mkdir -p "$state1"
dead_pid > "$state1/pid"
: > "$state1/gate.log"
out=$(cd "$work_dir" && CAIRN_GATE_POLL_INTERVAL=1 CAIRN_GATE_GRACE=1 "$SCRIPT" "$gate1")
rc=$?
assert_eq "$rc" "75" "vanish (first): exit code"
assert_contains "$out" "gate vanished; re-issue starts a fresh run" "vanish (first): vanish line"
assert_not_contains "$out" "gate exit:" "vanish (first): no terminal gate exit line"
assert_eq "$(cat "$state1/vanished" 2>/dev/null)" "1" "vanish (first): counter at 1"
[ ! -e "$state1/pid" ] || { echo "FAIL: vanish (first): pidfile not cleared"; fail=1; }

# --- three consecutive vanishes: the third prints the terminal "gate exit: 1 (vanished 3
# times)" and exits 1. Each call restages a fresh dead pid (a re-issued cairn-run-gate would
# start a real gate run once the first call clears the pidfile; staging models three separate
# stuck runs under the same gate key).
gate2="echo case2 $$"
key2=$(key_for "$work_dir" "$gate2")
state2="$gatedir/$key2"
for i in 1 2 3; do
  mkdir -p "$state2"
  dead_pid > "$state2/pid"
  : > "$state2/gate.log"
  out=$(cd "$work_dir" && CAIRN_GATE_POLL_INTERVAL=1 CAIRN_GATE_GRACE=1 "$SCRIPT" "$gate2")
  rc=$?
  if [ "$i" -lt 3 ]; then
    assert_eq "$rc" "75" "vanish (call $i of 3): exit code"
    assert_contains "$out" "gate vanished; re-issue starts a fresh run" "vanish (call $i of 3): vanish line"
    assert_eq "$(cat "$state2/vanished" 2>/dev/null)" "$i" "vanish (call $i of 3): counter"
  else
    assert_eq "$rc" "1" "vanish (call 3 of 3): exit code"
    assert_contains "$out" "gate exit: 1 (vanished 3 times)" "vanish (call 3 of 3): terminal line"
    [ ! -e "$state2/vanished" ] || { echo "FAIL: vanish (call 3 of 3): counter not reset"; fail=1; }
  fi
done

# --- a gate that itself exits 75 is distinguishable by its own "gate exit:" line: a real
# completed run always prints that marker, whatever the gate's exit status.
gate3="exit 75"
out=$(cd "$work_dir" && CAIRN_GATE_WAIT=5 CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" "$gate3")
rc=$?
assert_eq "$rc" "75" "real gate exit 75: wrapper exit code matches the gate's own"
assert_contains "$out" "gate exit: 75" "real gate exit 75: terminal line present"

# --- old-script state directory, live pid: the script waits and reports "still running," never
# treating a live pid as vanished.
gate4="echo case4 $$"
key4=$(key_for "$work_dir" "$gate4")
state4="$gatedir/$key4"
mkdir -p "$state4"
( sleep 30 ) &
live_pid=$!
echo "$live_pid" > "$state4/pid"
: > "$state4/gate.log"
out=$(cd "$work_dir" && CAIRN_GATE_WAIT=2 CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" "$gate4")
rc=$?
kill "$live_pid" 2>/dev/null
wait "$live_pid" 2>/dev/null
assert_eq "$rc" "75" "old-format live pid: exit code"
assert_contains "$out" "still running" "old-format live pid: still-running line"
assert_not_contains "$out" "vanished" "old-format live pid: not treated as vanished"

# --- old-script state directory, a finished run (statusfile already present, no vanish
# counter): resolves immediately from the existing status, no new run started.
gate5="echo case5 $$"
key5=$(key_for "$work_dir" "$gate5")
state5="$gatedir/$key5"
mkdir -p "$state5"
echo 999999 > "$state5/pid"
echo 0 > "$state5/status"
echo "finished-run-marker" > "$state5/gate.log"
out=$(cd "$work_dir" && "$SCRIPT" "$gate5")
rc=$?
assert_eq "$rc" "0" "old-format finished run: exit code from the existing status"
assert_contains "$out" "gate exit: 0" "old-format finished run: terminal line"
assert_contains "$out" "$state5/gate.log" "old-format finished run: the terminal line names the existing log"

# --- receipts: a finished run writes a receipt that --receipt finds for the exact gate string on
# the same tree; an untracked file, another lane, or another gate string misses; a failing run's
# receipt records its exit code and never counts as a pass; a tree changed mid-run gets none.
rrepo="$work_dir/receipt-repo"
mkdir -p "$rrepo"
git -C "$rrepo" init -q
echo a >"$rrepo/a.txt"
git -C "$rrepo" add a.txt
git -C "$rrepo" -c user.email=t@t -c user.name=t commit -qm init
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'true')
assert_contains "$out" "gate exit: 0" "receipt: the run itself is unchanged"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'true')
rc=$?
assert_eq "$rc" "0" "receipt: lookup on the same tree exits 0"
assert_contains "$out" "receipt: exit 0 (log: " "receipt: lookup prints the record"
out=$(cd "$rrepo" && "$SCRIPT" --receipt 'true')
assert_eq "$?" "1" "receipt: another lane misses"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'true ')
assert_eq "$?" "1" "receipt: another gate string misses"
touch "$rrepo/untracked.txt"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'true')
assert_eq "$?" "1" "receipt: an untracked file misses"
assert_contains "$out" "receipt: none" "receipt: miss line"
rm -f "$rrepo/untracked.txt"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'false')
assert_eq "$?" "1" "receipt: a failing run keeps its exit code"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'false')
assert_eq "$?" "1" "receipt: a failing receipt never counts as a pass"
assert_contains "$out" "exited 1" "receipt: the miss names the recorded exit"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'sleep 1; echo x >>a.txt')
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'sleep 1; echo x >>a.txt')
assert_eq "$?" "1" "receipt: a tree changed during the run gets no receipt"
git -C "$rrepo" checkout -q a.txt

# --- receipts survive a commit: a gate passed on a dirty tree matches after that exact content is
# committed, and one changed byte misses.
echo dirty >>"$rrepo/a.txt"
echo new >"$rrepo/b.txt"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'true')
git -C "$rrepo" add a.txt b.txt
git -C "$rrepo" -c user.email=t@t -c user.name=t commit -qm dirty
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'true')
assert_eq "$?" "0" "receipt: committing the gated content keeps the match"
echo x >>"$rrepo/b.txt"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'true')
assert_eq "$?" "1" "receipt: one changed byte misses"
git -C "$rrepo" checkout -q b.txt

# --- a start fingerprint left by another run (an old-script launch finished by this one) never
# yields a receipt: it is keyed by the pid that wrote it.
gate6="true # case6"
key6=$(key_for "$rrepo" "$gate6")
state6="$gatedir/$key6"
mkdir -p "$state6"
echo 999999 >"$state6/pid"
echo 0 >"$state6/status"
: >"$state6/gate.log"
printf '%s %s\n' 12345 "$(cd "$rrepo" && load_fns gate_tree gate_fingerprint && CAIRN_GATE_LANE=light gate="$gate6" gate_fingerprint)" >"$state6/fingerprint"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" "$gate6")
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt "$gate6")
assert_eq "$?" "1" "receipt: a stale start fingerprint from another run writes none"
out=$(cd "$rrepo" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'sleep 1; echo x >>a.txt')
assert_eq "$?" "1" "receipt: nor does the reverted start tree match it"

# --- run records: one gate line per run, written by the detached run, so an abandoned caller still
# leaves one and a reattaching caller adds none.
rec_lines() { [ -f "$1/runs.jsonl" ] && wc -l <"$1/runs.jsonl" || echo 0; }
has_lines() { [ "$(rec_lines "$1")" -ge "$2" ]; }
wait_for_lines() { poll_until 100 has_lines "$@"; }

rec1="$fixture_root/rec-reattach"
gate7="sleep 3; echo rec7"
out=$(cd "$rrepo" && CAIRN_GATE_RECORDS_DIR="$rec1" CAIRN_GATE_LANE=light CAIRN_GATE_WAIT=1 CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" "$gate7")
assert_eq "$?" "75" "records: the first call of a slow gate exits 75"
wait_for_lines "$rec1" 1 || { echo "FAIL: records: an abandoned caller left no record"; fail=1; }
for i in 1 2 3 4 5 6; do
  out=$(cd "$rrepo" && CAIRN_GATE_RECORDS_DIR="$rec1" CAIRN_GATE_LANE=light CAIRN_GATE_WAIT=2 CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" "$gate7")
  [ "$?" -ne 75 ] && break
done
assert_contains "$out" "gate exit: 0" "records: the reattached call completes"
assert_eq "$(rec_lines "$rec1")" "1" "records: a re-issued gate leaves exactly one line"
assert_eq "$(jq -r '.kind + " " + .outcome + " " + (.exit|tostring) + " " + .gate' "$rec1/runs.jsonl")" "gate exit 0 $gate7" "records: the gate line names kind, outcome, exit, gate"
assert_eq "$(jq -r '.lane + " " + .toplevel' "$rec1/runs.jsonl")" "light $rrepo" "records: lane and toplevel"
assert_eq "$(jq -r '[.head, .tree, .branch, .start, .end] | map(length > 0) | all' "$rec1/runs.jsonl")" "true" "records: head, tree, branch, start, end present"

rec2="$fixture_root/rec-vanish"
gate8="echo case8 $$"
key8=$(key_for "$work_dir" "$gate8")
mkdir -p "$gatedir/$key8"
dead_pid >"$gatedir/$key8/pid"
: >"$gatedir/$key8/gate.log"
out=$(cd "$work_dir" && CAIRN_GATE_RECORDS_DIR="$rec2" CAIRN_GATE_POLL_INTERVAL=1 CAIRN_GATE_GRACE=1 "$SCRIPT" "$gate8")
assert_eq "$?" "75" "records: a vanished run still exits 75"
assert_eq "$(rec_lines "$rec2")" "1" "records: a vanished run leaves one line"
assert_eq "$(jq -r '.kind + " " + .outcome' "$rec2/runs.jsonl")" "gate vanished" "records: the line is outcome vanished"

rec3="$fixture_root/rec-receipt"
out=$(cd "$rrepo" && CAIRN_GATE_RECORDS_DIR="$rec3" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec9')
out=$(cd "$rrepo" && CAIRN_GATE_RECORDS_DIR="$rec3" CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'echo rec9')
assert_eq "$?" "0" "records: the receipt lookup still hits"
assert_eq "$(rec_lines "$rec3")" "2" "records: a run and a receipt hit leave two lines"
assert_eq "$(jq -r '.outcome' "$rec3/runs.jsonl" | paste -sd, -)" "exit,receipt" "records: the second line is outcome receipt"

# A second run queued behind a held machine lock records the wait.
rec4="$fixture_root/rec-wait"
mkdir -p "$gatedir"
flock "$gatedir/machine-light.lock" sleep 3 &
holder=$!
sleep 0.5
out=$(cd "$rrepo" && CAIRN_GATE_RECORDS_DIR="$rec4" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec10')
wait "$holder" 2>/dev/null
assert_eq "$(jq -r '.lockWaitSeconds > 0' "$rec4/runs.jsonl")" "true" "records: a run queued behind a held lock records a wait above zero"
rec5="$fixture_root/rec-nowait"
out=$(cd "$rrepo" && CAIRN_GATE_RECORDS_DIR="$rec5" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec11')
# Stamps are whole seconds, so an unqueued run can straddle one second boundary.
assert_eq "$(jq -r '.lockWaitSeconds <= 1' "$rec5/runs.jsonl")" "true" "records: an unqueued run records no real wait"

# The summary sums only the matching lines and counts the malformed one.
rec6="$fixture_root/rec-summary"
mkdir -p "$rec6"
{
  jq -nc '{kind:"gate",gate:"g",toplevel:"/t",branch:"b",start:"2026-10-10T10:00:00Z",end:"2026-10-10T10:10:00Z",lockWaitSeconds:60,exit:0,outcome:"exit"}'
  jq -nc '{kind:"gate",gate:"g",toplevel:"/t",branch:"b",start:"2026-10-10T11:00:00Z",end:"2026-10-10T11:05:00Z",lockWaitSeconds:0,exit:1,outcome:"exit"}'
  jq -nc '{kind:"ci",sha:"s",pr:1,task:null,toplevel:"/t",branch:"b",start:"2026-10-10T12:00:00Z",end:"2026-10-10T12:20:00Z",queueSeconds:30,outcome:"green",retried:[]}'
  jq -nc '{kind:"gate",gate:"g",toplevel:"/t",branch:"other",start:"2026-10-10T10:00:00Z",end:"2026-10-10T20:00:00Z",lockWaitSeconds:999,exit:0,outcome:"exit"}'
  jq -nc '{kind:"ci",sha:"s",pr:1,task:null,toplevel:"/other",branch:"b",start:"2026-10-10T12:00:00Z",end:"2026-10-10T18:00:00Z",queueSeconds:1,outcome:"green",retried:[]}'
  echo '{"kind":"gate","broken'
} >"$rec6/runs.jsonl"
out=$(CAIRN_GATE_RECORDS_DIR="$rec6" "$SCRIPT" --records /t b)
assert_eq "$?" "0" "records: the summary exits 0"
assert_eq "$out" "gate 840s (2 runs), lock wait 60s, ci wait 1200s (1 waits), malformed 1" "records: the summary sums only the matching lines"
out=$(CAIRN_GATE_RECORDS_DIR="$fixture_root/rec-absent" "$SCRIPT" --records /t b)
assert_eq "$?" "0" "records: an absent file exits 0"
assert_eq "$out" "gate 0s (0 runs), lock wait 0s, ci wait 0s (0 waits), malformed 0" "records: an absent file prints zero sums"

# A record failure never changes the gate's printed exit or its receipt, and warns once.
count_warn() { grep -c "cairn-run-gate: record" <<<"$1"; }
rrepo2="$work_dir/record-fail-repo"
mkdir -p "$rrepo2"
git -C "$rrepo2" init -q
echo a >"$rrepo2/a.txt"
git -C "$rrepo2" add a.txt
git -C "$rrepo2" -c user.email=t@t -c user.name=t commit -qm init
good=$(cd "$rrepo2" && CAIRN_GATE_RECORDS_DIR="$fixture_root/rec-ok" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec12' 2>&1)
good_rc=$?
good_exit=$(grep -o '^gate exit: [0-9]*' <<<"$good")
assert_eq "$(count_warn "$good")" "0" "records: no warning with records on"
(cd "$rrepo2" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'echo rec12' >/dev/null)
assert_eq "$?" "0" "records: the receipt exists with records on"

echo file >"$fixture_root/afile"
bad=$(cd "$rrepo2" && CAIRN_GATE_RECORDS_DIR="$fixture_root/afile/sub" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec13' 2>&1)
assert_eq "$?" "$good_rc" "records: an unwritable directory leaves the exit unchanged"
assert_eq "$(grep -o '^gate exit: [0-9]*' <<<"$bad")" "$good_exit" "records: an unwritable directory leaves the printed exit unchanged"
assert_eq "$(count_warn "$bad")" "1" "records: an unwritable directory warns once"
(cd "$rrepo2" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'echo rec13' >/dev/null)
assert_eq "$?" "0" "records: an unwritable directory leaves the receipt"

# A PATH holding the tools the script needs and no jq (jq lives under Homebrew in the live
# environment, which a detached run need not inherit).
nojq_bin="$fixture_root/nojq-bin"
mkdir -p "$nojq_bin"
for tool in bash env git sha256sum cut sed grep date cat mkdir rm mv cp sleep flock tail wc find mktemp \
  realpath id kill tr head sort dirname touch ln; do
  ln -sf "$(command -v "$tool")" "$nojq_bin/$tool"
done
safe_path="$nojq_bin"
if PATH="$safe_path" command -v jq >/dev/null; then
  echo "FAIL: records: jq is on the stripped PATH, the case proves nothing"; fail=1
fi
nojq=$(cd "$rrepo2" && PATH="$safe_path" CAIRN_GATE_RECORDS_DIR="$fixture_root/rec-nojq" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec14' 2>&1)
assert_eq "$?" "$good_rc" "records: jq off PATH leaves the exit unchanged"
assert_eq "$(grep -o '^gate exit: [0-9]*' <<<"$nojq")" "$good_exit" "records: jq off PATH leaves the printed exit unchanged"
assert_eq "$(count_warn "$nojq")" "1" "records: jq off PATH warns once"
(cd "$rrepo2" && CAIRN_GATE_LANE=light "$SCRIPT" --receipt 'echo rec14' >/dev/null)
assert_eq "$?" "0" "records: jq off PATH leaves the receipt"
assert_eq "$(rec_lines "$fixture_root/rec-nojq")" "0" "records: jq off PATH writes no line"

# A lock that stays held past the wait is a warning, not a failure.
rec7="$fixture_root/rec-locked"
mkdir -p "$rec7"
flock "$rec7/runs.lock" sleep 4 &
holder=$!
sleep 0.3
locked=$(cd "$rrepo2" && CAIRN_GATE_RECORDS_DIR="$rec7" CAIRN_GATE_RECORDS_LOCK_WAIT=1 CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" 'echo rec15' 2>&1)
assert_eq "$?" "$good_rc" "records: a lock timeout leaves the exit unchanged"
assert_eq "$(count_warn "$locked")" "1" "records: a lock timeout warns once"
wait "$holder" 2>/dev/null

# --- lean cutover (spec Execution item 7): a finished result persists for repeat calls and
# concurrent waiters while the tree matches, a changed tree or --fresh reruns, the deadline holds
# under a slow poll, an unknown flag exits 2, and RUN_GATE_IF_BUSY=defer leaves a busy heavy leg.
lrepo="$work_dir/lean-repo"
mkdir -p "$lrepo"
git -C "$lrepo" init -q
echo a >"$lrepo/a.txt"
git -C "$lrepo" add a.txt
git -C "$lrepo" -c user.email=t@t -c user.name=t commit -qm init
recL="$fixture_root/rec-lean"
lean() { (cd "$lrepo" && CAIRN_GATE_RECORDS_DIR="$recL" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" "$@"); }

# Two concurrent waiters both print the result; the run happens once.
gateL1="sleep 2; echo lean1"
lean "$gateL1" >"$fixture_root/waiter1.out" 2>&1 &
w1=$!
sleep 1
lean "$gateL1" >"$fixture_root/waiter2.out" 2>&1 &
w2=$!
wait "$w1" "$w2"
assert_contains "$(cat "$fixture_root/waiter1.out")" "gate exit: 0" "persist: the first waiter prints gate exit"
assert_contains "$(cat "$fixture_root/waiter2.out")" "gate exit: 0" "persist: the second waiter prints gate exit"
assert_not_contains "$(cat "$fixture_root/waiter2.out")" "vanished" "persist: no false vanish"
assert_eq "$(rec_lines "$recL")" "1" "persist: two waiters leave one run record"

# A repeat call on an unchanged tree reprints without a new run.
out=$(lean "$gateL1")
assert_eq "$?" "0" "persist: a repeat call exits with the stored status"
assert_contains "$out" "gate exit: 0" "persist: a repeat call reprints gate exit"
assert_not_contains "$out" "gate started" "persist: a repeat call starts no run"
assert_contains "$out" "re-issue with --fresh" "persist: a repeat call says it was reprinted"
assert_eq "$(rec_lines "$recL")" "1" "persist: a repeat call adds no exit line"

# A changed tree starts a new run.
echo b >>"$lrepo/a.txt"
out=$(lean "$gateL1")
assert_contains "$out" "gate started" "persist: a changed tree starts a new run"
wait_for_lines "$recL" 2 || { echo "FAIL: persist: the changed-tree run left no record"; fail=1; }
assert_eq "$(rec_lines "$recL")" "2" "persist: a changed tree adds one run"

# --fresh reruns the same tree.
out=$(lean --fresh "$gateL1")
assert_contains "$out" "gate started" "fresh: --fresh starts a new run on the same tree"
assert_contains "$out" "gate exit: 0" "fresh: the rerun finishes"
assert_eq "$(rec_lines "$recL")" "3" "fresh: --fresh adds one run"
git -C "$lrepo" checkout -q a.txt

# A poll that sleeps twice its argument still returns inside the wait budget plus one interval.
shim="$fixture_root/slow-sleep-bin"
mkdir -p "$shim"
real_sleep="$(command -v sleep)"
printf '#!/usr/bin/env bash\nexec %s "$(awk -v n="$1" "BEGIN{print n*2}")"\n' "$real_sleep" >"$shim/sleep"
chmod +x "$shim/sleep"
gateL2="$real_sleep 12; echo lean2"
t0=$(date +%s)
(cd "$lrepo" && PATH="$shim:$PATH" CAIRN_GATE_RECORDS_DIR="$recL" CAIRN_GATE_LANE=light CAIRN_GATE_WAIT=4 CAIRN_GATE_POLL_INTERVAL=1 "$SCRIPT" "$gateL2") >"$fixture_root/slow.out" 2>&1
rc=$?
t1=$(date +%s)
out=$(cat "$fixture_root/slow.out")
assert_eq "$rc" "75" "deadline: the slow-poll call exits 75"
[ $((t1 - t0)) -le 6 ] || { echo "FAIL: deadline: slow-poll call took $((t1 - t0))s, want 6s or less"; fail=1; }
assert_contains "$out" "timeout: 600000" "exit 75 text names the Bash timeout"
for i in 1 2 3 4 5 6; do
  out=$(lean "$gateL2")
  [ "$?" -ne 75 ] && break
done
assert_contains "$out" "gate exit: 0" "deadline: the run finishes after the slow-poll call"

# An unknown flag exits 2 and starts nothing.
before=$(ls "$gatedir" | wc -l)
out=$(lean --bogus 'echo bogus' 2>&1)
assert_eq "$?" "2" "flags: an unknown flag exits 2"
assert_contains "$out" "usage: cairn-run-gate" "flags: the usage line prints"
assert_eq "$(ls "$gatedir" | wc -l)" "$before" "flags: an unknown flag creates no state"
assert_eq "$(rec_lines "$recL")" "4" "flags: an unknown flag starts no run"

# RUN_GATE_IF_BUSY=defer: a busy heavy lock exits 76 and starts nothing.
recD="$fixture_root/rec-defer"
heavy() { (cd "$lrepo" && CAIRN_GATE_RECORDS_DIR="$recD" CAIRN_GATE_POLL_INTERVAL=1 "$@"); }
flock "$gatedir/machine.lock" "$real_sleep" 4 &
holder=$!
sleep 0.5
out=$(heavy env RUN_GATE_IF_BUSY=defer "$SCRIPT" 'echo defer1' 2>&1)
assert_eq "$?" "76" "defer: a held machine lock exits 76"
assert_contains "$out" "push's CI" "defer: the line leaves the leg to CI"
assert_not_contains "$out" "gate started" "defer: nothing starts"
assert_eq "$(rec_lines "$recD")" "0" "defer: nothing is recorded"
# The light lane ignores the variable.
out=$(heavy env RUN_GATE_IF_BUSY=defer CAIRN_GATE_LANE=light "$SCRIPT" 'echo defer2' 2>&1)
assert_eq "$?" "0" "defer: the light lane ignores the variable"
wait "$holder" 2>/dev/null
# A call that reattaches to its own in-flight heavy run never defers.
gateL3="$real_sleep 7; echo lean3"
# (Output goes to a file: the detached run holds a command substitution's pipe open until it ends.)
heavy env CAIRN_GATE_WAIT=1 "$SCRIPT" "$gateL3" >"$fixture_root/own1.out" 2>&1
assert_eq "$?" "75" "defer: the own run starts and is still running"
heavy env RUN_GATE_IF_BUSY=defer CAIRN_GATE_WAIT=1 "$SCRIPT" "$gateL3" >"$fixture_root/own2.out" 2>&1
assert_eq "$?" "75" "defer: a re-issue reattaches to its own run and never exits 76"
for i in 1 2 3 4 5 6; do
  out=$(heavy env RUN_GATE_IF_BUSY=defer CAIRN_GATE_WAIT=8 "$SCRIPT" "$gateL3" 2>&1)
  [ "$?" -ne 75 ] && break
done
assert_contains "$out" "gate exit: 0" "defer: the own run finishes"

# --- the foreground marker: a call whose CAIRN_RUN_GATE_ACTIVE names an ancestor runs in the
# foreground with no lock; a dead pid queues as before.
recM="$fixture_root/rec-marker"
marker() { (cd "$lrepo" && CAIRN_GATE_RECORDS_DIR="$recM" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=1 "$@"); }
flock "$gatedir/machine-light.lock" "$real_sleep" 8 &
holder=$!
sleep 0.5
SECONDS=0
out=$(marker env CAIRN_RUN_GATE_ACTIVE=$$ CAIRN_GATE_WAIT=5 "$SCRIPT" 'echo ok' 2>&1)
assert_eq "$?" "0" "marker: an ancestor marker runs past a held lock"
assert_contains "$out" "ok" "marker: the gate's output prints"
[ "$SECONDS" -lt 5 ] || { echo "FAIL: marker: took ${SECONDS}s"; fail=1; }
assert_not_contains "$out" "gate started" "marker: no run is queued"
out=$(marker env CAIRN_RUN_GATE_ACTIVE="$(dead_pid)" CAIRN_GATE_WAIT=2 "$SCRIPT" 'echo ok2' 2>&1)
assert_eq "$?" "75" "marker: a dead pid queues behind the lock"
wait "$holder" 2>/dev/null

# --- lock contention: a run whose log holds the golangci-lint lock message keeps no state and
# no receipt, and a re-issue reruns it.
cnt="$fixture_root/lint-count"
gateLint="echo x >>$cnt; echo 'parallel golangci-lint is running'; exit 1"
out=$(lean "$gateLint" 2>&1)
assert_eq "$?" "1" "lint: the run exits with the gate's status"
assert_contains "$out" "re-issue" "lint: the one line says a re-issue reruns it"
out=$(lean "$gateLint" 2>&1)
assert_eq "$(wc -l <"$cnt")" "2" "lint: a re-issue runs the gate again"
assert_eq "$(grep -rl "golangci-lint is running" "$CAIRN_GATE_RECEIPT_DIR" 2>/dev/null | wc -l)" "0" "lint: no receipt is written"
assert_eq "$(grep -c "golangci-lint is running" "$recL/runs.jsonl")" "2" "lint: both runs recorded an exit"

# --- a web/package.json with no web/node_modules exits 2 before anything queues.
nrepo="$work_dir/node-repo"
mkdir -p "$nrepo/web"
git -C "$nrepo" init -q
echo '{}' >"$nrepo/web/package.json"
before=$(ls "$gatedir" | wc -l)
out=$(cd "$nrepo" && CAIRN_GATE_LANE=light "$SCRIPT" 'echo node1' 2>&1)
assert_eq "$?" "2" "node_modules: a missing install exits 2"
assert_contains "$out" "cairn-run-gate: web/node_modules is missing; run npm ci --prefix web, then re-issue" "node_modules: the line prints"
assert_eq "$(ls "$gatedir" | wc -l)" "$before" "node_modules: no state is created"

# --- the finish prints no tail on exit 0 and at most 40 lines otherwise.
out=$(lean 'seq 1 100' 2>&1)
assert_not_contains "$out" "--- last" "tail: an exit-0 run prints no tail"
out=$(lean 'seq 1 100; exit 1' 2>&1)
assert_eq "$(grep -c '^[0-9]*$' <<<"$out")" "40" "tail: an exit-1 run prints 40 log lines"

# --- the pool and the kill verdict. Each case joins a slice of its own with a low ceiling, so
# nothing here can reach the real pool's. They need a systemd user manager and skip without one.
pslice="claudegatetest$$.slice"
if systemctl --user set-property --runtime "$pslice" MemoryMax=150M MemorySwapMax=0 2>/dev/null; then
  slices+=("$pslice")
  recP="$fixture_root/rec-pool"
  pool() { (cd "$lrepo" && CAIRN_GATE_SLICE="$pslice" CAIRN_GATE_SWAP_MAX=0 CAIRN_GATE_RECORDS_DIR="$recP" CAIRN_GATE_LANE=light CAIRN_GATE_POLL_INTERVAL=0.2 "$@"); }
  last_record() { tail -n 1 "$recP/runs.jsonl"; }
  eat='python3 -c "x = b\"x\" * 400_000_000"'

  # The pool's ceiling is under the gate's cap: no result, no receipt, and a re-issue reruns it.
  gatePool="echo x >>$fixture_root/pool-count; $eat"
  out=$(pool "$SCRIPT" "$gatePool" 2>&1)
  assert_eq "$?" "137" "pool kill: the call exits with the gate's status"
  assert_contains "$out" "no result: memory ran out outside this gate's own cap" "pool kill: the line says no result"
  assert_not_contains "$out" "gate exit:" "pool kill: no terminal line"
  assert_eq "$(last_record | jq -c '[.exit, .oom, .oomKill, .peakBytes > 0]')" "[137,0,1,true]" "pool kill: the record has the counts and the peak"
  assert_eq "$(grep -rlF "pool-count" "$CAIRN_GATE_RECEIPT_DIR" 2>/dev/null | wc -l)" "0" "pool kill: no receipt is written"
  pool "$SCRIPT" "$gatePool" >/dev/null 2>&1
  assert_eq "$(wc -l <"$fixture_root/pool-count")" "2" "pool kill: a re-issue runs the gate again"

  # The gate's cap is under the pool's ceiling: a failure that names the cap, kept for a repeat call.
  capped() { pool env CAIRN_GATE_MEMORY_HIGH=infinity CAIRN_GATE_MEMORY_MAX=100M "$SCRIPT" "$@" 2>&1; }
  out=$(capped "$eat")
  assert_eq "$?" "137" "own cap: the call exits with the gate's status"
  assert_contains "$out" "gate exit: 137" "own cap: it stays a failure"
  assert_contains "$out" "its own memory cap of 100M" "own cap: the output names the cap"
  assert_eq "$(last_record | jq -c '[.exit, .oom > 0, .oomKill]')" "[137,true,1]" "own cap: the record has the counts"
  out=$(capped "$eat")
  assert_contains "$out" "reprinted from a finished run" "own cap: a repeat call reprints"
  assert_contains "$out" "its own memory cap of 100M" "own cap: the reprint names the cap"

  # A kill the gate survives leaves a pass, with a receipt and the count in its record.
  out=$(pool "$SCRIPT" "$eat; true" 2>&1)
  assert_eq "$?" "0" "survived kill: the gate passes"
  assert_contains "$out" "gate exit: 0" "survived kill: the terminal line prints"
  assert_eq "$(last_record | jq -c '[.exit, .oomKill]')" "[0,1]" "survived kill: the record has the count"
  pool "$SCRIPT" --receipt "$eat; true" >/dev/null
  assert_eq "$?" "0" "survived kill: the receipt stands"
  assert_eq "$(last_record | jq -c '[.outcome, .peakBytes, .oom, .oomKill]')" '["receipt",null,null,null]' "survived kill: a receipt line claims no counters"

  # The scope is in the slice. A Claude command outside it says so, and nobody else does.
  out=$(pool env CLAUDECODE=1 HOME="$fixture_root" "$SCRIPT" "grep -q '/$pslice/run-.*scope' /proc/self/cgroup" 2>&1)
  assert_eq "$?" "0" "slice: the gate's scope is in it"
  assert_contains "$out" "NOTE: this Claude command runs outside $pslice" "slice: a Claude caller outside it gets the note"
  out=$(pool env -u CLAUDECODE "$SCRIPT" 'echo slice2' 2>&1)
  assert_not_contains "$out" "runs outside" "slice: a caller that isn't Claude gets no note"
  mkdir -p "$fixture_root/.local/state"
  touch "$fixture_root/.local/state/claude-pool-off"
  out=$(pool env CLAUDECODE=1 HOME="$fixture_root" "$SCRIPT" 'echo slice3' 2>&1)
  assert_not_contains "$out" "runs outside" "slice: the off file quiets the note"

  # A slice with no ceiling, as on a machine that lacks the unit: the gate runs under its own caps.
  assert_eq "$(systemctl --user show "claudegatenone$$.slice" -p MemoryMax --value)" "infinity" "missing slice: the fixture has no ceiling"
  out=$(pool env CLAUDECODE=1 CAIRN_GATE_SLICE="claudegatenone$$.slice" "$SCRIPT" 'cat /proc/self/cgroup; exit 3' 2>&1)
  assert_eq "$?" "3" "missing slice: the gate runs"
  assert_contains "$out" "run-" "missing slice: it still has a scope of its own"
  assert_not_contains "$out" "claudegatenone" "missing slice: the scope doesn't join it"
  assert_not_contains "$out" "runs outside" "missing slice: no note"
  assert_eq "$(last_record | jq -c '[.exit, .oomKill, .peakBytes > 0]')" "[3,0,true]" "missing slice: the record still has the counters"
else
  echo "SKIP: no systemd user manager, so the pool cases did not run"
fi

# --- the heavy lane's slots. Each gate writes its start and end to one file, so a case reads the
# order gates ran in rather than a clock. A gate that takes "hold" runs until release names it.
recS="$fixture_root/rec-slots"
mkdir -p "$recS"
events="$fixture_root/slot-events"
sslice="claudegateslot$$.slice"
slot() { (cd "$lrepo" && CAIRN_GATE_SLICE="$sslice" CAIRN_GATE_RECORDS_DIR="$recS" CAIRN_GATE_POLL_INTERVAL=0.2 CAIRN_GATE_WAIT=60 "$@"); }
# slot_gate <name> <seconds or hold> [exit code]
slot_gate() {
  local body="$real_sleep $2"
  [ "$2" = hold ] && body="until [ -e $events.$1 ]; do $real_sleep 0.1; done"
  echo "echo +$1 >>$events; $body; echo -$1 >>$events; exit ${3:-0}"
}
release() { : >"$events.$1"; }
# settle: gives a refused gate time for a few more tries.
settle() { "$real_sleep" 0.8; }
# record <gate> <peak> [toplevel, for a record without the repo field] [exit code] [lane]
record() {
  jq -nc --arg gate "$1" --argjson peak "$2" --arg repo "$lrepo" --arg top "${3:-}" --argjson exit "${4:-0}" --arg lane "${5:-heavy}" \
    '{kind: "gate", gate: $gate, lane: $lane, outcome: "exit", exit: $exit, peakBytes: $peak}
      + if $top == "" then {repo: $repo} else {toplevel: $top} end' >>"$recS/runs.jsonl"
}
# seed: gives a gate string three such runs.
seed() { record "$@"; record "$@"; record "$@"; }
# start <output name> <command...>: runs a call in the background and keeps its output.
start() { local name="$1"; shift; slot "$@" >"$fixture_root/slot-$name.out" 2>&1 & }
has_event() { grep -qxF -- "$1" "$events" 2>/dev/null; }
wait_event() { poll_until 200 has_event "$1" || { echo "FAIL: slots: $1 never happened"; fail=1; }; }
# in_line <n>: waits until n runs wait on the queue lock or hold it.
has_queue() { [ "$(grep -cE ":$(stat -c %i "$gatedir/queue.lock") +0 +EOF" /proc/locks)" -ge "$1" ]; }
in_line() { poll_until 100 has_queue "$1" || { echo "FAIL: slots: $1 runs never queued"; fail=1; }; }
order() { paste -sd' ' "$events"; }
overlapped() { jq -Rr --arg gate "$1" 'fromjson? | select(.gate == $gate and has("overlapped")) | .overlapped' "$recS/runs.jsonl" | tail -n 1; }
MB=1000000 TB=1000000000000

# take_turns <label> <first's peak> <second's peak>: the second gate must wait for the first.
take_turns() {
  local one two
  : >"$events"
  one=$(slot_gate "$1-one" hold) two=$(slot_gate "$1-two" 0)
  [ -n "$2" ] && seed "$one" "$2"
  [ -n "$3" ] && seed "$two" "$3"
  start one "$SCRIPT" "$one"; wait_event "+$1-one"
  start two "$SCRIPT" "$two"; in_line 1; settle
  release "$1-one"
  wait
  assert_eq "$(order)" "+$1-one -$1-one +$1-two -$1-two" "turns: $1"
  assert_eq "$(overlapped "$one") $(overlapped "$two")" "false false" "turns: $1: neither record says it overlapped"
}
take_turns no-history "" ""

# An old copy holds machine.lock exclusively, and waits for it the same way.
: >"$events"
flock "$gatedir/machine.lock" bash -c "echo +old >>$events; $real_sleep 2; echo -old >>$events" &
wait_event +old
start c "$SCRIPT" "$(slot_gate c hold)"; wait_event +c
flock "$gatedir/machine.lock" bash -c "echo +old2 >>$events" &
settle
release c
wait
assert_eq "$(order)" "+old -old +c -c +old2" "slots: an old copy and a new one never run side by side"

# A gate leaves the locks its caller holds alone, whatever descriptors they are on.
for how in CAIRN_GATE_PARALLEL=1 CAIRN_GATE_LANE=light; do
  for fd in 5 6 7 9; do
    eval "exec $fd>\"$fixture_root/caller.lock\""
    flock "$fd"
    slot env "$how" "$SCRIPT" --fresh true >/dev/null 2>&1
    flock -n "$fixture_root/caller.lock" true
    assert_eq "$?" "1" "slots: a $how gate keeps its caller's lock on fd $fd"
    eval "exec $fd>&-"
  done
done

# A run that vanishes for the third time beside another gate names it.
: >"$events"
lost="true # lost beside a neighbor"
lstate="$gatedir/$(key_for "$lrepo" "$lost")"
mkdir -p "$lstate"
echo "$(dead_pid)" >"$lstate/pid"; echo 2 >"$lstate/vanished"; echo true >"$lstate/overlapped"; : >"$lstate/gate.log"
out=$(slot env CAIRN_GATE_GRACE=1 "$SCRIPT" "$lost" 2>&1)
assert_contains "$out" "vanished 3 times" "slots: the third vanish fails"
assert_contains "$out" "another heavy gate ran beside this one" "slots: and names its neighbor"

# Defer while a gate holds a slot.
: >"$events"
start d "$SCRIPT" "$(slot_gate d hold)"; wait_event +d
out=$(slot env RUN_GATE_IF_BUSY=defer "$SCRIPT" 'echo deferred' 2>&1)
assert_eq "$?" "76" "slots: defer exits 76 while a gate holds a slot"
assert_not_contains "$out" "gate started" "slots: a deferred call starts nothing"
release d
wait

# A killed holder frees its slot, and the next gate starts.
: >"$events"
killme=$(slot_gate k 300)
start k env CAIRN_GATE_WAIT=1 "$SCRIPT" "$killme"; wait_event +k
start after "$SCRIPT" "$(slot_gate after 0)"; in_line 1
assert_eq "$(order)" "+k" "slots: the next gate waits for a live holder"
kstate="$gatedir/$(key_for "$lrepo" "$killme")"
kill_tree() { local c; for c in $(pgrep -P "$1"); do kill_tree "$c"; done; kill -KILL "$1" 2>/dev/null; }
kill_tree "$(cat "$kstate/pid")"
wait_event -after
wait
assert_eq "$(order)" "+k +after -after" "slots: a killed holder frees its slot"

if systemctl --user set-property --runtime "$sslice" MemoryMax=2G 2>/dev/null; then
  slices+=("$sslice")
  ceiling() { systemctl --user set-property --runtime "$sslice" MemoryMax="$1"; }

  # Two gates that fit run together. Each ends only after the other started.
  : >"$events"
  one=$(slot_gate fit-one hold) two=$(slot_gate fit-two hold)
  seed "$one" $((50 * MB)); seed "$two" $((50 * MB))
  start one "$SCRIPT" "$one"; wait_event +fit-one
  start two "$SCRIPT" "$two"; wait_event +fit-two
  release fit-one; wait_event -fit-one
  release fit-two
  wait
  assert_eq "$(order)" "+fit-one +fit-two -fit-one -fit-two" "pair: two gates that fit run together"
  assert_eq "$(overlapped "$one") $(overlapped "$two")" "true true" "pair: both records say they overlapped"

  take_turns over-the-ceiling $((1500 * MB)) $((1500 * MB))
  take_turns holder-has-no-history "" $((50 * MB))
  take_turns newcomer-has-no-history $((50 * MB)) ""
  ceiling 100T
  take_turns over-the-machine $((10 * TB)) $((10 * TB))
  ceiling infinity
  take_turns no-ceiling $((50 * MB)) $((50 * MB))
  ceiling 2G

  # History: the commit hash in a gate string and the worktree it ran in don't matter. A failed run
  # or a light one doesn't count, and the peak is the second-highest of the last ten.
  peak() { (cd "$lrepo" && load_fns gate_repo expected_peak && records_dir="$recS" gate="$1" expected_peak); }
  old=26a498d19 new=50360337d6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1
  seed "hist $old..HEAD" 5 "$lrepo/.claude/worktrees/gone"
  assert_eq "$(peak "hist $new..HEAD")" "5" "history: another commit and another worktree count"
  seed "field $old" 5
  assert_eq "$(peak "field $new")" "5" "history: the repo field counts"
  assert_eq "$(peak "hist $new..main")" "" "history: another command doesn't"
  seed "elsewhere" 5 /some/other/repo
  assert_eq "$(peak elsewhere)" "" "history: another repo doesn't"
  seed "red" 5 "" 1
  assert_eq "$(peak red)" "" "history: failed runs don't"
  seed "small" 5 "" 0 light
  assert_eq "$(peak small)" "" "history: light runs don't"
  seed "ten" 900
  for i in 11 12 13 14 15 16 17 18 40 50; do record "ten" "$i"; done
  jq -nc '{torn: true}' >>"$recS/runs.jsonl"; echo '{"kind":"gate","torn' >>"$recS/runs.jsonl"
  assert_eq "$(peak ten)" "40" "history: the second-highest of the last ten"

  # A third gate waits for a slot. The one behind it fits and still doesn't pass it.
  : >"$events"
  g1=$(slot_gate g1 hold) g2=$(slot_gate g2 hold) big=$(slot_gate big 0) tiny=$(slot_gate tiny 0)
  seed "$g1" $MB; seed "$g2" $MB; seed "$big" $((10 * TB)); seed "$tiny" $MB
  start g1 "$SCRIPT" "$g1"; wait_event +g1
  start g2 "$SCRIPT" "$g2"; wait_event +g2
  start big "$SCRIPT" "$big"; in_line 1
  start tiny "$SCRIPT" "$tiny"; in_line 2
  release g1; wait_event -g1; settle
  release g2
  wait
  # The last two may overlap once the big one is through, so only their starts have an order.
  assert_eq "$(grep -vx -- '-big\|-tiny' "$events" | paste -sd' ' -)" "+g1 +g2 -g1 -g2 +big +tiny" "third: it waits, and the queue keeps its order"

  # RUN_GATE_ALONE waits for the running gate, then keeps a gate that would fit out.
  : >"$events"
  p1=$(slot_gate p1 hold) solo=$(slot_gate solo hold) p2=$(slot_gate p2 0)
  seed "$p1" $MB; seed "$solo" $MB; seed "$p2" $MB
  start p1 "$SCRIPT" "$p1"; wait_event +p1
  start solo env RUN_GATE_ALONE=1 "$SCRIPT" "$solo"; in_line 1
  start p2 "$SCRIPT" "$p2"; in_line 2; settle
  release p1; wait_event +solo; settle
  release solo
  wait
  assert_eq "$(order)" "+p1 -p1 +solo -solo +p2 -p2" "alone: RUN_GATE_ALONE runs with no neighbor"
  assert_eq "$(overlapped "$solo")" "false" "alone: its record says so"

  # A failure that overlapped says so, and prints the command to rerun only for a timeout or a lost
  # browser.
  : >"$events"
  n1=$(slot_gate n1 hold) plain=$(slot_gate plain 0 1) slow="echo +slow; echo 'Test timed out in 5000ms'; exit 1"
  seed "$n1" $MB; seed "$plain" $MB; seed "$slow" $MB
  start n1 "$SCRIPT" "$n1"; wait_event +n1
  out=$(slot "$SCRIPT" "$plain" 2>&1)
  assert_contains "$out" "NOTE: another heavy gate ran beside this one" "overlap: a failure says so"
  assert_not_contains "$out" "RUN_GATE_ALONE" "overlap: a plain failure prints no command"
  out=$(slot "$SCRIPT" "$slow" 2>&1)
  assert_contains "$out" "RUN_GATE_ALONE=1 cairn-run-gate --fresh 'echo +slow" "overlap: a timeout prints the command"
  assert_contains "$out" "echo '\''Test timed out in 5000ms'\''" "overlap: the command quotes the gate string"
  release n1
  wait
  assert_not_contains "$(cat "$fixture_root/slot-n1.out")" "beside" "overlap: a pass says nothing"
  out=$(slot "$SCRIPT" --fresh "$slow" 2>&1)
  assert_not_contains "$out" "beside" "overlap: a failure that ran alone says nothing"
else
  echo "SKIP: no systemd user manager, so the pair cases did not run"
fi

# --- gate.sh passes --fresh and refuses anything else.
out=$(bash "$REPO_ROOT/scripts/gate.sh" --bogus 2>&1)
assert_eq "$?" "2" "gate.sh: an unknown argument exits 2"
assert_contains "$out" "usage:" "gate.sh: the usage line prints"

# --- no implementer file carries a vanished clause: the protocol lives only in
# cairn-run-gate's own output now.
hits=$(grep -rniI "vanish" \
  "$REPO_ROOT/claude/.claude/agents/site-implementer.md" || true)
[ -z "$hits" ] || { echo "FAIL: a vanished clause remains: $hits"; fail=1; }

[ "$fail" -eq 0 ] && echo "cairn-run-gate: OK" || echo "cairn-run-gate: FAILED"
exit "$fail"
