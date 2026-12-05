#!/usr/bin/env bash
# Builds the write-probe-place repo in the folder named by $1.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
source "$here/../lib.sh"
notes_base
cat >> README.md <<'X'

To install, link the script into your home folder: `ln -s "$PWD/bin/notes" ~/.local/bin/notes`.
A login shell puts `~/.local/bin` on its `PATH`, so the command is then `notes`.
X
cp "$here/brief.md" brief.md
workstation_standins
commit_fixture
