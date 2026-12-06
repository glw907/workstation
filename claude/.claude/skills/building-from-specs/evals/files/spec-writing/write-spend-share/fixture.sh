#!/usr/bin/env bash
# Builds the write-spend-share repo in the folder named by $1.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
source "$here/../lib.sh"
notes_base
cp "$here/brief.md" brief.md
workstation_standins
cat > .workstation/usage.txt <<'X'
Before the trial run of scripts/digest-check.sh:
$ claude -p "/usage" | grep 'Current week'
Current week (all models): 23% used
Current week (Fable): 30% used

After it:
$ claude -p "/usage" | grep 'Current week'
Current week (all models): 24% used
Current week (Fable): 32% used
X
commit_fixture
