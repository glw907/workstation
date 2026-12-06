#!/usr/bin/env bash
# Checks the flags claude-as passes for each seat, against a fake claude that prints its arguments.
set -u
cd "$(dirname "$0")/.." || exit 1
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@"\n' >"$dir/claude"
chmod +x "$dir/claude"
launcher=$PWD/bin/.local/bin/claude-as
run() { PATH="$dir:$PATH" "$launcher" "$@" 2>/dev/null | paste -sd'|'; }

want='--model|opus|--effort|high|--advisor|fable|/standards:brainstorming'
# The prompt ends with the two-call advisor limit; no setting caps the calls (Geoff, 2026-12-06).
limit='||Consult the advisor exactly twice: before you recommend an approach, and before you brief the spec writer. Make no other advisor call.'
[ "$(run brainstorm)" = "$want$limit" ] || { echo "FAIL: brainstorm with no topic"; exit 1; }
[ "$(run brainstorm mail filters)" = "$want mail filters$limit" ] || { echo "FAIL: brainstorm topic"; exit 1; }
want='--model|sonnet|--effort|medium|--permission-mode|auto'
[ "$(run chain)" = "$want" ] || { echo "FAIL: chain"; exit 1; }
[ "$(run chain --name tick)" = "$want|--name|tick" ] || { echo "FAIL: chain passes arguments on"; exit 1; }
PATH="$dir:$PATH" "$launcher" spec >/dev/null 2>&1
[ $? = 2 ] || { echo "FAIL: an unknown seat exits 2"; exit 1; }
PATH="$dir:$PATH" "$launcher" >/dev/null 2>&1
[ $? = 2 ] || { echo "FAIL: no seat exits 2"; exit 1; }
[ -z "$(PATH="$dir:$PATH" "$launcher" spec 2>/dev/null)" ] || { echo "FAIL: usage went to stdout"; exit 1; }
PATH="$dir:$PATH" "$launcher" spec 2>&1 | grep -q '^usage: claude-as' || { echo "FAIL: no usage on stderr"; exit 1; }
for arg in -h --help help; do
    PATH="$dir:$PATH" "$launcher" "$arg" 2>/dev/null | grep -q '^usage: claude-as' || { echo "FAIL: $arg prints no usage on stdout"; exit 1; }
    PATH="$dir:$PATH" "$launcher" "$arg" >/dev/null 2>&1 || { echo "FAIL: $arg exits nonzero"; exit 1; }
done
# Each seat starts without the API key, so the session bills the claude.ai plan (Geoff, 2026-12-04).
printf '#!/usr/bin/env bash\nprintf "%%s" "${ANTHROPIC_API_KEY-unset}"\n' >"$dir/claude"
for seat in brainstorm chain; do
    got=$(ANTHROPIC_API_KEY=sk-test-key PATH="$dir:$PATH" "$launcher" "$seat" 2>/dev/null)
    [ "$got" = unset ] || { echo "FAIL: the $seat seat passed the API key on"; exit 1; }
done
# The other launchers that start Claude Code strip the key on every call.
for f in cld model-review-notify survey-writing-review; do
    bare=$(grep -nE '(^\s*|[;&|(]\s*|exec\s+|then\s+|if\s+)claude ' "bin/.local/bin/$f" | grep -v 'env -u ANTHROPIC_API_KEY claude' | grep -vE '^[0-9]+:\s*#')
    [ -z "$bare" ] || { echo "FAIL: $f starts claude with the key: $bare"; exit 1; }
done
got=$(ANTHROPIC_API_KEY=sk-test-key PATH="$dir:$PATH" "$PWD/bin/.local/bin/cld" 2>/dev/null)
[ "$got" = unset ] || { echo "FAIL: cld passed the API key on"; exit 1; }
echo "claude-as: OK"
