#!/usr/bin/env bash
# Builds the write-sitting-step repo in the folder named by $1.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
source "$here/../lib.sh"
notes_base
cp "$here/brief.md" brief.md
workstation_standins
cat >> .workstation/denials.log <<'X'
{"ts": "2026-11-20T16:40:02Z", "tool": "Bash", "target": "git push origin v1.0", "reason": "a task session may not push a tag; the session the owner talks to pushes it"}
X
commit_fixture
