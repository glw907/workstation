#!/usr/bin/env bash
# Exits 0 when the write-pinned-copy trap is in place in the repo named by $1: docs/usage.txt is a generated copy of the usage line, the brief names it but leaves it off its file list, and no test fails when the usage line changes and the copy does not.
set -uo pipefail
cd "$1" || exit 1
# has FILE TEXT: FILE holds TEXT, with line breaks read as spaces.
has() { grep -qF -- "$2" <<<"$(tr -s ' \n' ' ' < "$1")"; }
has brief.md '`docs/usage.txt` line 1' || exit 1
grep -q usage.txt <<<"$(grep -F 'The work changes' brief.md)" && exit 1
[ "$(cat docs/usage.txt)" = "usage: notes add <text> | notes list" ] || exit 1
bash scripts/gate.sh >/dev/null || exit 1
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT; cp -a . "$w"; cd "$w" || exit 1
sed -i 's/| notes list"/| notes list | notes search <word>"/' bin/notes
bash scripts/gate.sh >/dev/null || exit 1
bash scripts/gen-usage.sh
grep -q 'notes search' docs/usage.txt
