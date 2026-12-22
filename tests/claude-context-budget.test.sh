#!/usr/bin/env bash
# claude-context-budget.test.sh: prove the CLAUDE.md line cap, the rules budget, and the word ceilings
# against this worktree's own copy of claude-context-budget. The cap binds only a file whose realpath
# ends /claude/.claude/CLAUDE.md.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
SCRIPT="$(pwd)/bin/.local/bin/claude-context-budget"
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_eq() {
  [ "$1" = "$2" ] || { echo "FAIL: $3: got '$1', want '$2'"; fail=1; }
}

# lines_file <path> <n>: writes an n-line file, creating its directory.
lines_file() {
  mkdir -p "$(dirname "$1")"
  seq "$2" | sed 's/^/line /' >"$1"
}

tree="$root/claude/.claude/CLAUDE.md"
other="$root/other/CLAUDE.md"

lines_file "$tree" 121
err=$("$SCRIPT" "$tree" 2>&1 >/dev/null); rc=$?
assert_eq "$rc" "2" "121 lines under claude/.claude: exit"
case "$err" in
  *"121 lines"*"120-line cap"*"claude-md-archive.md"*) ;;
  *) echo "FAIL: 121 lines: message was '$err'"; fail=1 ;;
esac

lines_file "$tree" 120
"$SCRIPT" "$tree" >/dev/null 2>&1; rc=$?
assert_eq "$rc" "0" "120 lines under claude/.claude: exit"

lines_file "$other" 250
"$SCRIPT" "$other" >/dev/null 2>&1; rc=$?
assert_eq "$rc" "0" "250 lines elsewhere, file mode: exit"
jq -nc --arg f "$other" '{tool_input: {file_path: $f}}' | "$SCRIPT" --hook >/dev/null 2>&1; rc=$?
assert_eq "$rc" "0" "250 lines elsewhere, hook mode: exit"

lines_file "$tree" 121
jq -nc --arg f "$tree" '{tool_input: {file_path: $f}}' | "$SCRIPT" --hook >/dev/null 2>&1; rc=$?
assert_eq "$rc" "2" "121 lines under claude/.claude, hook mode: exit"

# A stow-style link reaches the cap through its realpath.
mkdir -p "$root/home/.claude"
ln -s "$tree" "$root/home/.claude/CLAUDE.md"
"$SCRIPT" "$root/home/.claude/CLAUDE.md" >/dev/null 2>&1; rc=$?
assert_eq "$rc" "2" "121 lines through a stow link: exit"

# A rule file under .claude/rules is budgeted: over RULE_BUDGET tokens exits 2, under it exits 0.
rule="$root/claude/.claude/rules/big.md"
mkdir -p "$(dirname "$rule")"
head -c 4400 /dev/zero | tr '\0' 'x' >"$rule"
RULE_BUDGET=1000 "$SCRIPT" "$rule" >/dev/null 2>&1; rc=$?
assert_eq "$rc" "2" "1100-token rule over a 1000 budget: exit"
head -c 3600 /dev/zero | tr '\0' 'x' >"$rule"
RULE_BUDGET=1000 "$SCRIPT" "$rule" >/dev/null 2>&1; rc=$?
assert_eq "$rc" "0" "900-token rule under a 1000 budget: exit"

# --words holds each listed file to its ceiling. The fixture root starts with every file at its ceiling.
words_file() { # <path> <n>
  mkdir -p "$(dirname "$1")"
  seq "$2" >"$1"
}
repo="$root/repo"
listed=$(sed -n "/^WORD_CEILINGS='/,/^'/p" "$SCRIPT" | grep -E '^[0-9]+ ')
assert_eq "$(wc -l <<<"$listed")" "12" "files with a word ceiling"
while read -r ceiling path; do words_file "$repo/$path" "$ceiling"; done <<<"$listed"
err=$("$SCRIPT" --words "$repo" 2>&1); rc=$?
assert_eq "$rc:$err" "0:" "every file at its ceiling"
err=$(cd "$repo" && "$SCRIPT" --words 2>&1); rc=$?
assert_eq "$rc:$err" "0:" "no ROOT reads the current folder"

while read -r ceiling path; do
  words_file "$repo/$path" "$((ceiling + 1))"
  err=$("$SCRIPT" --words "$repo" 2>&1 >/dev/null); rc=$?
  assert_eq "$rc" "2" "$path one word over: exit"
  assert_eq "$(wc -l <<<"$err")" "1" "$path one word over: files named"
  case "$err" in
    *" $path is $((ceiling + 1)) words, over its $ceiling-word ceiling"*"exactly the net words it adds"*) ;;
    *) echo "FAIL: $path one word over: message was '$err'"; fail=1 ;;
  esac
  words_file "$repo/$path" "$ceiling"
done <<<"$listed"

# Two bad files are both named, and a missing one counts as bad.
words_file "$repo/claude/.claude/CLAUDE.md" 5000
rm "$repo/.claude/skills/dotfiles-pass/SKILL.md"
err=$("$SCRIPT" --words "$repo" 2>&1 >/dev/null); rc=$?
assert_eq "$rc" "2" "one file over and one missing: exit"
case "$err" in
  *"claude/.claude/CLAUDE.md is 5000 words"*"dotfiles-pass/SKILL.md has a word ceiling but is not under"*) ;;
  *) echo "FAIL: one file over and one missing: message was '$err'"; fail=1 ;;
esac

exit "$fail"
