#!/usr/bin/env bash
# claude-worktree-busy.test.sh: prove each check of claude-worktree-busy against a temp git repo and a stub claude.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
SCRIPT="$(pwd)/bin/.local/bin/claude-worktree-busy"
fail=0
root="$(realpath "$(mktemp -d)")"
sleeper=
trap '[ -z "$sleeper" ] || kill "$sleeper" 2>/dev/null; rm -rf "$root"' EXIT

assert_eq() {
  [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }
}

# new_repo <dir>: a git repository with one empty commit.
new_repo() {
  git -C "$1" init -q
  git -C "$1" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
}

repo="$root/refinement-3"
mkdir -p "$repo" "$root/bin"
new_repo "$repo"

# Stub claude: one row shaped like a real `claude agents --json` row, ids and paths replaced. STUB_CWD sets its
# cwd, STUB_STATE its state (default working), STUB_PID its pid, and STUB_NOPID drops the pid, as a dead background
# row has none. STUB_NOSTATE prints the interactive shape: no state, no id.
# STUB_SELF_PID adds the caller's own row first, with that pid and the cwd STUB_SELF_CWD. STUB_FAIL makes it exit 1.
cat >"$root/bin/claude" <<'STUB'
#!/usr/bin/env bash
[ -z "${STUB_FAIL:-}" ] || exit 1
if [ -n "${STUB_NOSTATE:-}" ]; then
cat <<JSON
[
  {"pid": 4243, "cwd": "${STUB_CWD:-/nowhere}", "kind": "interactive", "status": "idle"}
]
JSON
else
self=
if [ -n "${STUB_SELF_PID:-}" ]; then
  self="{\"pid\": ${STUB_SELF_PID}, \"id\": \"self0000\", \"cwd\": \"${STUB_SELF_CWD:-/nowhere}\", \"kind\": \"background\", \"status\": \"idle\", \"state\": \"working\"},"
fi
pid="\"pid\": ${STUB_PID:-4242}, "
[ -z "${STUB_NOPID:-}" ] || pid=
cat <<JSON
[
  ${self}
  {${pid}"id": "aaaa1111", "cwd": "${STUB_CWD:-/nowhere}", "kind": "background", "startedAt": 1794000000000,
   "sessionId": "aaaa1111-0000-0000-0000-000000000000", "name": "fake-session", "status": "idle", "state": "${STUB_STATE:-working}"}
]
JSON
fi
STUB
chmod +x "$root/bin/claude"
export PATH="$root/bin:$PATH"
# claude-sessions reads job files from a fixture folder and logs its corrections under the temp root, never the
# real ones. job_state writes the state the stub row's job file reads, and its worktreePath when given one.
export CLAUDE_SESSIONS_JOBS="$root/jobs" XDG_STATE_HOME="$root/state"
mkdir -p "$root/jobs/aaaa1111"
job_state() { printf '{"state": "%s"%s}\n' "$1" "${2:+, \"worktreePath\": \"$2\"}" >"$root/jobs/aaaa1111/state.json"; }
job_state working

# check <want rc> <label> <path> [message prefix]: free cases must also print nothing, busy cases must name the check.
check() {
  out=$("$SCRIPT" "$3" 2>/dev/null); rc=$?
  assert_eq "$rc" "$1" "$2: exit"
  [ "$1" != 0 ] || assert_eq "$out" "" "$2: output"
  [ -z "${4:-}" ] || assert_eq "${out:0:${#4}}" "$4" "$2: message"
}

# wait_cmd <pid> <prefix> <label>: a fixture's command line is the test's own until its exec lands.
wait_cmd() {
  local c
  for _ in $(seq 40); do
    c=$({ tr '\0' ' ' <"/proc/$1/cmdline"; } 2>/dev/null)
    case "$c" in "$2"*) return 0 ;; esac
    sleep 0.05
  done
  echo "FAIL: $3: process $1 never showed '$2'"; fail=1
}

# stop_fixture: end the fixture process the last case started.
stop_fixture() { kill "$sleeper" 2>/dev/null; wait "$sleeper" 2>/dev/null; sleeper=; }

printf 'sleep 6; true\n' >"$root/daemon"

check 0 "free" "$repo"

bash -c 'sleep 30; true' "$repo" &
sleeper=$!
wait_cmd "$sleeper" "bash -c sleep 30" "process holds path"
check 1 "process holds path" "$repo" "busy: process"
case "$out" in *"command line: bash -c sleep 30; true $repo") ;; *) echo "FAIL: the holder's message names no command: '$out'"; fail=1 ;; esac
stop_fixture

bash -c 'sleep 30; true' "${repo}0" &
sleeper=$!
wait_cmd "$sleeper" "bash -c sleep 30" "process holds only a prefix of the path"
check 0 "process holds only a prefix of the path" "$repo"
stop_fixture

bash -c 'sleep 30; true' "/elsewhere$repo" &
sleeper=$!
wait_cmd "$sleeper" "bash -c sleep 30" "process holds a longer path that ends in the path"
check 0 "process holds a longer path that ends in the path" "$repo"
stop_fixture

(cd "$root" && exec -a "$root/bin/claude" bash daemon run --origin transient --spawned-by "{\"label\":\"claude\",\"cwd\":\"$repo\",\"pid\":1}") &
sleeper=$!
wait_cmd "$sleeper" "$root/bin/claude daemon run" "daemon process holds path"
check 0 "daemon process holds path" "$repo"
kill -0 "$sleeper" 2>/dev/null || { echo "FAIL: daemon process holds path: fixture ended early"; fail=1; }
stop_fixture

(cd "$root" && exec -a node bash -c 'sleep 6; true' "$repo/other.js") &
sleeper=$!
wait_cmd "$sleeper" "node -c sleep" "other node process holds path"
check 1 "other node process holds path" "$repo" "busy: process"
stop_fixture

(cd "$root" && exec -a claude bash daemon status "$repo") &
sleeper=$!
wait_cmd "$sleeper" "claude daemon status" "claude process that is not daemon run"
check 1 "claude process that is not daemon run" "$repo" "busy: process"
stop_fixture

# A second caller's wait loop holds the path in a command line that runs the check itself.
(cd "$root" && exec -a "until claude-worktree-busy $repo; do sleep 60; done" bash -c 'sleep 30; true') &
sleeper=$!
wait_cmd "$sleeper" "until claude-worktree-busy" "a waiter's command line"
check 0 "a waiter's command line" "$repo"
stop_fixture

(cd "$root" && exec -a "until /x/claude-worktree-busy-not $repo; do sleep 60; done" bash -c 'sleep 30; true') &
sleeper=$!
wait_cmd "$sleeper" "until /x/claude-worktree-busy-not" "a command named like the check"
check 1 "a command named like the check" "$repo" "busy: process"
stop_fixture

# A background session's process holds --session-id <sessionId> and the path; the stub row's sessionId is sid.
sid=aaaa1111-0000-0000-0000-000000000000
bg_fixture() {
  bash -c 'sleep 30; true' --session-id "$1" "$repo" &
  sleeper=$!
  wait_cmd "$sleeper" "bash -c sleep 30" "$2"
}

bg_fixture "$sid" "finished session process"
STUB_STATE="done" check 0 "finished session process" "$repo"
STUB_STATE=failed check 0 "failed session process" "$repo"
stop_fixture

bg_fixture "$sid" "working session process"
check 1 "working session process" "$repo" "busy: process"
STUB_FAIL=1 check 1 "session process with unreadable rows" "$repo" "busy: process"
stop_fixture

bg_fixture "bbbb2222-0000-0000-0000-000000000000" "session process with no row"
check 0 "session process with no row" "$repo"
stop_fixture

ln -s "$root" "$root/link"
STUB_CWD="$root/link/refinement-3" check 1 "session cwd reaches the path through a symlink" "$repo" "busy: claude session"
STUB_CWD="$repo/sub" check 1 "session cwd under path" "$repo" "busy: claude session"
STUB_CWD="${repo}0" check 0 "session cwd shares only a prefix" "$repo"
STUB_CWD="$repo" STUB_STATE="done" check 0 "finished session row" "$repo"
STUB_CWD="$repo" STUB_STATE=stopped check 0 "stopped session row" "$repo"
STUB_CWD="$repo" STUB_STATE=failed check 0 "failed session row" "$repo"
STUB_CWD="$repo" STUB_NOSTATE=1 check 1 "session row with no state" "$repo" "busy: claude session"
STUB_CWD="$repo" STUB_FAIL=1 check 0 "session rows that can't be read skip the session check" "$repo"

# A dead row that still reads working is finished when its job file says so, and busy while the file agrees.
job_state "done"
STUB_CWD="$repo" STUB_NOPID=1 check 0 "dead working row whose job file reads done" "$repo"
sleep 30 &
sleeper=$!
STUB_CWD="$repo" STUB_PID="$sleeper" check 1 "live working row whose job file reads done" "$repo" "busy: claude session"
stop_fixture
job_state working
STUB_CWD="$repo" STUB_NOPID=1 check 1 "dead working row whose job file reads working" "$repo" "busy: claude session"

STUB_SELF_PID="$$" STUB_SELF_CWD="$repo" check 0 "caller's own row in the path" "$repo"
STUB_SELF_PID="$$" STUB_SELF_CWD="$repo" STUB_CWD="$repo" check 1 "caller's row and another session in the path" "$repo" "busy: claude session aaaa1111"

echo x >"$repo/new.txt"
check 1 "fresh uncommitted file" "$repo" "busy: uncommitted file"
touch -d '2 hours ago' "$repo/new.txt"
check 0 "uncommitted file aged past 60 minutes" "$repo"

mkdir "$root/plain"
check 0 "plain directory outside git" "$root/plain"

# nested_repo: a fresh repo $main with a linked worktree $W under it, ignored so the edit check stays quiet.
nested_repo() {
  main="$(mktemp -d -p "$root")"
  W="$main/.claude/worktrees/task"
  new_repo "$main"
  git -C "$main" worktree add -q "$W"
  echo '.claude/worktrees/' >>"$main/.git/info/exclude"
}

nested_repo
job_state working "$W"
STUB_CWD=/nowhere check 1 "worktree only" "$W" "busy: claude session aaaa1111 has its worktree"

nested_repo
job_state working "$W"
STUB_CWD="$main" check 0 "nested worktree row" "$main"

nested_repo
job_state working "$W"
STUB_CWD="$main" check 1 "nested worktree row, own path" "$W" "busy: claude session aaaa1111 has its worktree"

nested_repo
job_state working
STUB_CWD="$W" check 0 "nested cwd row" "$main"

nested_repo
bash -c 'sleep 30; true' "$W/file.js" &
sleeper=$!
wait_cmd "$sleeper" "bash -c sleep 30" "nested worktree process"
check 0 "nested worktree process" "$main"
stop_fixture

# One match of the path outside a nested worktree is enough, wherever it falls in the line.
nested_repo
bash -c 'sleep 30; true' "$W/file.js" "$main" &
sleeper=$!
wait_cmd "$sleeper" "bash -c sleep 30" "process holds a nested path and the path"
check 1 "process holds a nested path and the path" "$main" "busy: process"
stop_fixture

[ "$fail" = 0 ] && echo "OK: claude-worktree-busy"
exit "$fail"
