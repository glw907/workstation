#!/usr/bin/env bash
# Checks claude-notify's hook path and its --chain notice against a fake notify-send, so no bubble shows.
set -u
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
script=bin/.local/bin/claude-notify
fail() { echo "FAIL: $*"; exit 1; }

# The fake logs its arguments on one line and prints a new id each time.
mkdir "$dir/bin" "$dir/run"
cat >"$dir/bin/notify-send" <<'FAKE'
#!/usr/bin/env bash
echo "$*" >>"$SENT"
[ -z "${SEND_FAILS:-}" ] || exit 1
echo $((100 + $(wc -l <"$SENT")))
FAKE
chmod +x "$dir/bin/notify-send"
export PATH="$dir/bin:$PATH" SENT="$dir/sent" XDG_RUNTIME_DIR="$dir/run"
unset CLAUDE_TASK_SESSION
: >"$SENT"
sent() { wc -l <"$SENT"; }
last() { tail -n 1 "$SENT"; }

"$script" --chain waiting 'demo: 2 merges' </dev/null || fail "waiting exits nonzero"
[[ $(last) == *"--replace-id=0 --urgency=normal Claude Code Chain waiting for you: demo: 2 merges" ]] || fail "waiting sends: $(last)"
"$script" --chain 'done' 'demo: 5 merged' </dev/null || fail "done exits nonzero"
[[ $(last) == *"--replace-id=101 --urgency=normal Claude Code Chain done: demo: 5 merged" ]] || fail "one chain has two bubbles: $(last)"
"$script" --chain 'done' 'other: 1 merged' </dev/null || fail "a second chain exits nonzero"
[[ $(last) == *"--replace-id=0 "* ]] || fail "two chains share a bubble: $(last)"
"$script" --chain 'done' '../../up: 1' </dev/null || fail "a slash in the name exits nonzero"
[ -z "$(find "$dir" -path "$dir/run" -prune -o -name '*up*' -print)" ] || fail "an id was written outside the runtime folder"

before=$(sent)
CLAUDE_TASK_SESSION=1 "$script" --chain waiting 'demo: 1' 2>/dev/null
[ $? = 1 ] || fail "a task session's notice doesn't exit 1"
[ "$(sent)" = "$before" ] || fail "a task session sent a notice"
for args in "--chain" "--chain waiting" "--chain soon demo" "--chain done demo extra"; do
    # shellcheck disable=SC2086 # each word is one argument
    "$script" $args 2>/dev/null </dev/null
    [ $? = 2 ] || fail "'$args' isn't a usage error"
done
[ "$(sent)" = "$before" ] || fail "a usage error sent a notice"
SEND_FAILS=1 "$script" --chain 'done' 'demo: 1' && fail "an unsent notice exits 0"

echo '{"notification_type":"permission_prompt","cwd":"/w/repo"}' | "$script" || fail "the hook exits nonzero"
[[ $(last) == *"--replace-id=0 --urgency=normal Claude Code Waiting on a permission decision (repo)" ]] || fail "the hook sends: $(last)"
before=$(sent)
echo '{"notification_type":"agent_completed"}' | "$script" || fail "a quiet event exits nonzero"
[ "$(sent)" = "$before" ] || fail "a quiet event sent a notice"
echo '{}' | SEND_FAILS=1 "$script" || fail "the hook exits nonzero when notify-send fails"
echo "claude-notify: OK"
