#!/usr/bin/env bash
set -euo pipefail

# Set up Google Chrome as the test browser on a host that can't layer it
# Usage: bluefin/chrome-setup.sh [--dry-run]
#
# Makes /opt/google for the user, installs the four policy files from
# bluefin/etc/chromium-policies into Chrome's managed policy folder, runs
# chrome-update once to unpack Chrome, and enables its weekly timer. After
# this, dev-browser runs Chrome. Record 0006 in docs/decisions holds the
# choice. Safe to run again.
#
# --dry-run prints the commands in order and runs none.
#
# It calls `sudo -A` when SUDO_ASKPASS names a helper and `sudo -k -A true`
# succeeds (the claude-askpass flow, so a Claude session can run it), and
# plain `sudo` otherwise, which asks in the terminal. The -k makes the probe
# ask the helper even when sudo holds a cached credential.

BLUEFIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$BLUEFIN_DIR")"
POLICY_DIR=/etc/opt/chrome/policies/managed

dry_run=false
case "${1:-}" in
    --dry-run) dry_run=true ;;
    "") ;;
    *) echo "usage: ${0##*/} [--dry-run]" >&2; exit 2 ;;
esac

sudo_cmd=(sudo)
if [[ -x "${SUDO_ASKPASS:-}" ]] && sudo -k -A true 2>/dev/null; then
    sudo_cmd=(sudo -A)
fi

shopt -s nullglob
policies=("$BLUEFIN_DIR"/etc/chromium-policies/*.json)
shopt -u nullglob
if [[ ${#policies[@]} -eq 0 ]]; then
    echo "${0##*/}: no policy files in $BLUEFIN_DIR/etc/chromium-policies" >&2
    exit 1
fi

# The repo copy runs when chrome-update isn't on PATH yet, as before a stow.
chrome_update=$(command -v chrome-update || echo "$DOTFILES_DIR/bin/.local/bin/chrome-update")

# step DISPLAY COMMAND...: print DISPLAY on a dry run, else run COMMAND.
step() {
    local display=$1
    shift
    if $dry_run; then
        printf '%s\n' "$display"
    else
        echo "+ $display"
        "$@"
    fi
}

s=${sudo_cmd[*]}
step "$s install -d -o \"\$USER\" /opt/google" "${sudo_cmd[@]}" install -d -o "$USER" /opt/google
step "$s install -d $POLICY_DIR" "${sudo_cmd[@]}" install -d "$POLICY_DIR"
for p in "${policies[@]}"; do
    step "$s install -m 0644 $p $POLICY_DIR/" "${sudo_cmd[@]}" install -m 0644 "$p" "$POLICY_DIR/"
done
step "chrome-update" "$chrome_update"
step "systemctl --user enable --now chrome-update.timer" systemctl --user enable --now chrome-update.timer
