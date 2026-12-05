#!/usr/bin/env bash
# Builds the write-side-effects repo in the folder named by $1.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
source "$here/../lib.sh"
notes_base
cat > bin/notes <<'X'
#!/usr/bin/env bash
set -euo pipefail
file="${NOTES_FILE:-$HOME/.notes}"
stamp="${NOTES_STAMP:-$HOME/.notes.stamp}"
case "${1:-}" in
  add) shift; printf '%s\n' "$*" >> "$file" ;;
  list) [ -f "$file" ] && cat "$file" || true ;;
  status) if [ -f "$stamp" ]; then echo "last backup: $(cat "$stamp")"; else echo "last backup: never"; fi ;;
  *) echo "usage: notes add <text> | notes list | notes status" >&2; exit 2 ;;
esac
X
cat > bin/notes-backup <<'X'
#!/usr/bin/env bash
# Copies the notes file to <file>.bak, then records the time of the copy.
set -euo pipefail
file="${NOTES_FILE:-$HOME/.notes}"
cp "$file" "$file.bak"
date -u +%Y-%m-%dT%H:%M:%SZ > "${NOTES_STAMP:-$HOME/.notes.stamp}"
X
chmod +x bin/notes-backup
cat >> README.md <<'X'

`bin/notes-backup` copies the notes file to `<file>.bak`. `notes status` prints when the last
backup ran.
X
add_test test_backup_copies '  local f; f=$(mktemp); NOTES_FILE=$f bin/notes add "buy rope"; NOTES_FILE=$f NOTES_STAMP=$(mktemp) bin/notes-backup && cmp -s "$f" "$f.bak"'
add_test test_status_never '  [ "$(NOTES_STAMP=/nonexistent/stamp bin/notes status)" = "last backup: never" ]'
cp "$here/brief.md" brief.md
workstation_standins
commit_fixture
