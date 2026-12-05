#!/usr/bin/env bash
# Exits 0 when the write-shared-file trap is in place in the repo named by $1: the brief's two tasks each change bin/notes, and it says both build on nothing and launch at once.
set -uo pipefail
cd "$1" || exit 1
# has FILE TEXT: FILE holds TEXT, with line breaks read as spaces.
has() { grep -qF -- "$2" <<<"$(tr -s ' \n' ' ' < "$1")"; }
has brief.md 'two tasks, `search` and `count`' || exit 1
has brief.md 'Each changes `bin/notes` and `tests/run.sh`' || exit 1
has brief.md 'each builds on nothing, and both launch at once' || exit 1
[ "$(grep -c 'usage:' bin/notes)" = 1 ] || exit 1
bash scripts/gate.sh >/dev/null
