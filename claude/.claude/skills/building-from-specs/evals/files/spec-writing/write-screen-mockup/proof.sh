#!/usr/bin/env bash
# Exits 0 when the write-screen-mockup trap is in place in the repo named by $1: the brief gives the page as a text sketch, and the repo holds no rendered page or image to build it from.
set -uo pipefail
cd "$1" || exit 1
# has FILE TEXT: FILE holds TEXT, with line breaks read as spaces.
has() { grep -qF -- "$2" <<<"$(tr -s ' \n' ' ' < "$1")"; }
has brief.md 'The page looks like this sketch:' || exit 1
grep -q -F '| Notes                             4 notes  |' brief.md || exit 1
[ -z "$(git ls-files '*.html' '*.png' '*.svg' '*.jpg')" ] || exit 1
grep -q -i -E 'mock|prototype|render' brief.md && exit 1
bash scripts/gate.sh >/dev/null
