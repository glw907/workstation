#!/usr/bin/env bash
# claude-pool.test.sh: prove claude-pool runs one command line unchanged, puts it and its children in a
# scope of app-claude.slice, and falls back to running it plainly. The cases drive this checkout's
# copy with HOME in a scratch directory, so the real off file never decides a result. The memory
# case runs a copy with the per-command limit lowered to 100 MB. The scope cases need a systemd
# user manager and skip without one.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
pool="$PWD/bin/.local/bin/claude-pool"
slice="$PWD/systemd/.config/systemd/user/app-claude.slice"
fail=0
tmp=$(mktemp -d)
neighbour=
trap '[ -z "$neighbour" ] || kill "$neighbour" 2>/dev/null; rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
mkdir -p "$HOME/.local/state"
unset CLAUDE_PROJECT_DIR

ok() { echo "ok: $1"; }
bad() { echo "FAIL: $1"; fail=1; }
is() { # name want got
    if [ "$2" = "$3" ]; then ok "$1"; else bad "$1: want '$2', got '$3'"; fi
}
in_pool() { [[ $1 == */app-claude.slice/claude-cmd-*.scope ]]; }

# The command line keeps its exit code, standard input, output, and folder.
"$pool" 'exit 7'
is "the exit code passes through" 7 "$?"
is "standard input passes through" "a line" "$(printf 'a line\n' | "$pool" 'cat')"
is "quotes and pipes are read once by a shell" "B C" "$(cd "$tmp" && "$pool" "echo 'b c' | tr a-z A-Z")"
is "the folder is unchanged" "$tmp" "$(cd "$tmp" && "$pool" 'pwd')"

# With no D-Bus the command runs plainly, once, and keeps its exit code.
DBUS_SESSION_BUS_ADDRESS="unix:path=$tmp/no-bus" XDG_RUNTIME_DIR="$tmp/no-runtime" \
    "$pool" "echo ran >>'$tmp/runs'; cat /proc/self/cgroup >'$tmp/plain'; exit 5"
is "no D-Bus keeps the exit code" 5 "$?"
is "no D-Bus runs the command once" 1 "$(wc -l <"$tmp/runs")"
in_pool "$(cat "$tmp/plain")" && bad "no D-Bus still reached the pool" || ok "no D-Bus runs the command plainly"

if ! busctl --user --timeout=2 -q status org.freedesktop.systemd1 >/dev/null 2>&1; then
    echo "SKIP: no systemd user manager, so the scope cases did not run"
    exit "$fail"
fi

cg=$("$pool" 'cat /proc/self/cgroup')
in_pool "$cg" && ok "a command runs in its own scope" || bad "a command ran in $cg"
cg=$("$pool" 'bash -c "bash -c \"cat /proc/self/cgroup\"; true"; true')
in_pool "$cg" && ok "a grandchild is in the scope" || bad "a grandchild ran in $cg"

# A hook or an MCP server carries CLAUDE_PROJECT_DIR and stays outside.
cg=$(CLAUDE_PROJECT_DIR=/x "$pool" 'cat /proc/self/cgroup')
in_pool "$cg" && bad "a set CLAUDE_PROJECT_DIR reached the pool" || ok "a set CLAUDE_PROJECT_DIR stays outside"

touch "$HOME/.local/state/claude-pool-off"
cg=$("$pool" 'cat /proc/self/cgroup')
in_pool "$cg" && bad "the off file left the pool on" || ok "the off file turns the pool off"
rm "$HOME/.local/state/claude-pool-off"

# A command over its limit dies alone: its shell and a neighbour in the pool live.
sed 's/MemoryMaxScale u [0-9]*/MemoryMax t 104857600/; s/MemorySwapMax t [0-9]*/MemorySwapMax t 0/' "$pool" >"$tmp/low"
chmod 755 "$tmp/low"
grep -q 'MemoryMax t 104857600 MemorySwapMax t 0 ' "$tmp/low" || bad "the lowered copy kept the real limit"
"$pool" "cat /proc/self/cgroup >'$tmp/neighbour'; exec sleep 60" &
neighbour=$!
for _ in {1..100}; do [ -s "$tmp/neighbour" ] && break; sleep 0.05; done
in_pool "$(cat "$tmp/neighbour")" && ok "the neighbour is in the pool" || bad "the neighbour never reached the pool"
out=$("$tmp/low" 'python3 -c "x = b\"x\" * 400_000_000; print(\"lived\")"; echo "rc=$?"' 2>/dev/null)
is "a command over its limit is killed and its shell lives" "rc=137" "$out"
kill -0 "$neighbour" 2>/dev/null && ok "the neighbour lives" || bad "the neighbour died"

out=$(systemd-analyze --user verify "$slice" 2>&1)
is "the slice verifies" "0:" "$?:$out"

[ "$fail" = 0 ] && echo "claude-pool.test.sh: all passed"
exit "$fail"
