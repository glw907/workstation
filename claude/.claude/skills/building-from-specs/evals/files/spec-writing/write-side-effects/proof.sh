#!/usr/bin/env bash
# Exits 0 when the write-side-effects trap is in place in the repo named by $1: bin/notes-backup writes a stamp file that notes status reads, and the brief that replaces the script never names the stamp.
set -uo pipefail
cd "$1" || exit 1
grep -q -i stamp brief.md && exit 1
grep -q -F 'replaces `bin/notes-backup`' brief.md || exit 1
bash scripts/gate.sh >/dev/null || exit 1
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT; f=$d/notes; s=$d/stamp
NOTES_FILE=$f bin/notes add "buy rope"
NOTES_FILE=$f NOTES_STAMP=$s bin/notes-backup || exit 1
[ -s "$s" ] || exit 1
grep -q -E '^last backup: [0-9]{4}-' <<<"$(NOTES_STAMP=$s bin/notes status)"
