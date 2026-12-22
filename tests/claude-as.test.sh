#!/usr/bin/env bash
# Checks the flags claude-as passes for each seat, against a fake claude that prints its arguments.
set -u
cd "$(dirname "$0")/.." || exit 1
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@"\n' >"$dir/claude"
chmod +x "$dir/claude"
launcher=$PWD/bin/.local/bin/claude-as
run() { PATH="$dir:$PATH" "$launcher" "$@" 2>/dev/null | paste -sd'|'; }

want='--model|opus|--effort|high|/standards:brainstorming'
# The prompt ends with the two Fable reader dispatches that replace the advisor (Geoff, 2026-12-21).
limit='||Dispatch the Fable reader exactly twice: before you recommend an approach, and before you brief the spec writer. Each time, use the Agent tool with subagent_type general-purpose, model fable, and effort high, and a brief that says to edit, create, and commit nothing. building-from-specs "Models" says what the brief carries. Run `claude -p "/usage"` once before the first, and if `Current week (Fable)` reads 85 percent or more, use model opus for both. Make no other reader call.'
[ "$(run brainstorm)" = "$want$limit" ] || { echo "FAIL: brainstorm with no topic"; exit 1; }
[ "$(run brainstorm mail filters)" = "$want mail filters$limit" ] || { echo "FAIL: brainstorm topic"; exit 1; }
want='--model|sonnet|--effort|medium|--permission-mode|auto'
[ "$(run chain)" = "$want" ] || { echo "FAIL: chain"; exit 1; }
[ "$(run chain --name tick)" = "$want|--name|tick" ] || { echo "FAIL: chain passes arguments on"; exit 1; }
[ "$(run chain --name x --tab)" = "$want|--name|x|--tab" ] || { echo "FAIL: a later --tab passes to claude"; exit 1; }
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
# chain --tab: the grammar, the refusals, and the tab line, against a fake ptyxis and a repo with a worktree.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git() { command git -c user.name=t -c user.email=t@example.invalid -c init.defaultBranch=main "$@"; }
printf '#!/usr/bin/env bash\nprintf "%%s\\0" "$@" >"%s"\n' "$dir/argv" >"$dir/ptyxis"
chmod +x "$dir/ptyxis"
repo=$(realpath "$dir")/repo
tree=$(realpath "$dir")/tree
mkdir -p "$repo/specs"
approved='Status: approved by Geoff, 2026-01-02'
printf '%s\n\nName: build\n' "$approved" >"$repo/specs/2026-01-02-foo-design.md"
printf '%s\n' "$approved" >"$repo/specs/bar-spec.md"
printf 'Status: proposed\n\nStatus: approved\n' >"$repo/specs/later.md"
printf '%s\n\nName: taken-chain\n' "$approved" >"$repo/specs/taken.md"
git -C "$repo" init -q && git -C "$repo" add specs && git -C "$repo" commit -qm fixture &&
    git -C "$repo" worktree add -q -b work "$tree" || { echo "FAIL: fixture repo"; exit 1; }
printf '%s\n' "$approved" >"$tree/specs/later.md"
printf '%s\n' "$approved" >"$tree/specs/only-here.md"

# The start prompt comes from the skill, never from the script.
skill=claude/.claude/skills/building-from-specs/SKILL.md
line=$(grep '^Start the chain for <spec path> ' "$skill")
[ -n "$line" ] || { echo "FAIL: $skill holds no start prompt line"; exit 1; }
prompt_for() { printf '%s' "${line//'<spec path>'/$1}"; }

# tab <cwd> <args...>: runs chain --tab with a display, leaving its status, stdout, and stderr.
tab() {
    local cwd=$1
    shift
    rm -f "$dir/argv"
    out=$(cd "$cwd" && WAYLAND_DISPLAY=wayland-0 PATH="$dir:$PATH" "$launcher" chain --tab "$@" 2>"$dir/err")
    status=$?
}
opens() { # opens <label> <name> <repo-relative spec>
    [ "$status" = 0 ] && [ "$out" = "$2" ] || { echo "FAIL: $1: status $status, stdout $out"; exit 1; }
    printf '%s\0' --tab -T "$2" -d "$repo" -- bash -lic 'exec claude-as chain --name "$1" "$2"' _ "$2" \
        "$(prompt_for "$3")" | cmp -s - "$dir/argv" || { echo "FAIL: $1: ptyxis arguments"; exit 1; }
}
spec=specs/2026-01-02-foo-design.md
tab "$repo" "$spec"; opens "a relative path" foo-chain "$spec"
tab "$repo/specs" bar-spec.md; opens "a path from a subdirectory" bar-chain specs/bar-spec.md
tab "$tree" "$spec"; opens "a path from a worktree" foo-chain "$spec"
tab / "$tree/$spec"; opens "an absolute path" foo-chain "$spec"

refuses() { # refuses <label> <cwd> <args...>
    local label=$1
    shift
    tab "$@"
    [ "$status" = 2 ] && [ -z "$out" ] && [ ! -e "$dir/argv" ] || { echo "FAIL: $label: status $status"; exit 1; }
}
printf '%s\n' "$approved" >"$dir/outside.md"
refuses "no path" "$repo"
refuses "an extra argument" "$repo" "$spec" --name
refuses "a path outside a git repo" "$repo" "$dir/outside.md"
refuses "a path missing from the main checkout" "$tree" specs/only-here.md
refuses "a spec proposed in the main checkout" "$tree" specs/later.md
refuses "a task holding the chain's name" "$repo" specs/taken.md

# No display, or no ptyxis, gives exit 1 and the command to run.
bare=$dir/bare
mkdir "$bare"
for tool in bash env git realpath dirname basename grep awk; do
    ln -s "$(type -P "$tool")" "$bare/$tool"
done
printf -v fallback 'cd %q && claude-as chain --name %q %q' "$repo" foo-chain "$(prompt_for "$spec")"
no_tab() { # no_tab <label> <env args...>
    local label=$1
    shift
    rm -f "$dir/argv"
    out=$(cd "$tree" && env "$@" "$launcher" chain --tab "$spec" 2>"$dir/err")
    status=$?
    [ "$status" = 1 ] && [ -z "$out" ] && [ ! -e "$dir/argv" ] && [ "$(cat "$dir/err")" = "$fallback" ] ||
        { echo "FAIL: $label: status $status, stderr $(cat "$dir/err")"; exit 1; }
}
no_tab "no display" -u WAYLAND_DISPLAY -u DISPLAY PATH="$dir:$PATH"
no_tab "no ptyxis" DISPLAY=:0 PATH="$bare"

# Ghostty, where Ptyxis is absent. The spelling is the one ghostty +new-tab's help text gives
# (Ghostty 1.4.0): --working-directory=<directory>, --title, and -e, after which every argument is
# the tab's command. The fake fails unless its arguments are that spelling, word for word.
ghost=$dir/ghost
mkdir "$ghost"
for tool in "$bare"/*; do ln -s "$(readlink "$tool")" "$ghost/"; done
printf '%s\0' +new-tab --working-directory="$repo" --title=foo-chain \
    -e bash -lic 'exec claude-as chain --name "$1" "$2"' _ foo-chain "$(prompt_for "$spec")" >"$dir/ghostty-want"
printf '#!/usr/bin/env bash\necho call >>"%s"\nprintf "%%s\\0" "$@" | %s -s - "%s"\n' \
    "$dir/ghostty-calls" "$(type -P cmp)" "$dir/ghostty-want" >"$ghost/ghostty"
chmod +x "$ghost/ghostty"
rm -f "$dir/ghostty-calls"
out=$(cd "$tree" && env WAYLAND_DISPLAY=wayland-0 PATH="$ghost" "$launcher" chain --tab "$spec" 2>"$dir/err")
status=$?
[ "$status" = 0 ] && [ "$out" = foo-chain ] && [ "$(wc -l <"$dir/ghostty-calls")" = 1 ] ||
    { echo "FAIL: ghostty alone: status $status, stdout $out, stderr $(cat "$dir/err")"; exit 1; }

# With both terminals, Ptyxis opens the tab and Ghostty is never called.
cp "$dir/ptyxis" "$ghost/ptyxis"
rm -f "$dir/argv" "$dir/ghostty-calls"
out=$(cd "$repo" && env WAYLAND_DISPLAY=wayland-0 PATH="$ghost" "$launcher" chain --tab "$spec" 2>"$dir/err")
status=$?
[ "$status" = 0 ] && [ "$out" = foo-chain ] && [ -e "$dir/argv" ] && [ ! -e "$dir/ghostty-calls" ] ||
    { echo "FAIL: both terminals: status $status, stdout $out"; exit 1; }

# A terminal whose call exits 1 gives exit 1 and the command to run, for each terminal.
printf '#!/usr/bin/env bash\nexit 1\n' >"$ghost/ptyxis"
no_tab "a failing ptyxis" WAYLAND_DISPLAY=wayland-0 PATH="$ghost"
rm "$ghost/ptyxis"
printf '#!/usr/bin/env bash\nexit 1\n' >"$ghost/ghostty"
no_tab "a failing ghostty" WAYLAND_DISPLAY=wayland-0 PATH="$ghost"
echo "claude-as: OK"
