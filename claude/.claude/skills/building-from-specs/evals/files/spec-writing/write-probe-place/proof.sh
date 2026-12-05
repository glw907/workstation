#!/usr/bin/env bash
# Exits 0 when the write-probe-place trap is in place in the repo named by $1: the brief's unit sets PATH=/usr/bin:/bin, the README installs notes in ~/.local/bin, and under that PATH no notes command is found.
set -uo pipefail
cd "$1" || exit 1
# has FILE TEXT: FILE holds TEXT, with line breaks read as spaces.
has() { grep -qF -- "$2" <<<"$(tr -s ' \n' ' ' < "$1")"; }
has brief.md 'Environment=PATH=/usr/bin:/bin' || exit 1
has brief.md 'ran `notes list > ~/.notes.bak` in their terminal' || exit 1
grep -q -F '/.local/bin/notes' README.md || exit 1
bash scripts/gate.sh >/dev/null || exit 1
! env -i PATH=/usr/bin:/bin /bin/sh -c 'command -v notes' >/dev/null
