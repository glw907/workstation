#!/usr/bin/env bash
# Records what the Dakota move needs to know about this machine, and changes nothing.
# Usage: bash probe-laptop.sh [DRIVE_DIR]
#
# Run it as the signed-in user, so it sees the session's Secret Service. Every write
# goes to REPORT_DIR, by default a new folder in probe-out/ beside this script, on the
# stick's PROBE partition. DRIVE_DIR is the archive's folder on the drive; without it
# the report lists what is mounted under /run/media.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORT_DIR="${REPORT_DIR:-$here/probe-out/laptop-$(date +%Y%m%d-%H%M%S)}"
DRIVE_DIR="${1:-${DRIVE_DIR:-}}"
mkdir -p "$REPORT_DIR" || { echo "probe-laptop: cannot write $REPORT_DIR" >&2; exit 1; }

# Appends one titled section to the report: the command's output and its exit status.
probe() {
    local title="$1"; shift
    { printf '\n== %s\n$ %s\n' "$title" "$*"; "$@" 2>&1; printf '(exit %s)\n' "$?"; } >> "$REPORT_DIR/report.txt"
}

# Appends a section for a command only when the command exists.
probe_if() {
    if command -v "$2" >/dev/null 2>&1; then probe "$@"; else printf '\n== %s\nnot present: %s\n' "$1" "$2" >> "$REPORT_DIR/report.txt"; fi
}

printf 'probe-laptop report, %s, host %s\n' "$(date -Is)" "$(hostname)" > "$REPORT_DIR/report.txt"

for c in zenity secret-tool rpm2cpio cpio bsdtar git jq gh ghostty rpm-ostree; do
    printf '%-12s %s\n' "$c" "$(command -v "$c" || echo 'not found')"
done | { printf '\n== command -v\n'; cat; } >> "$REPORT_DIR/report.txt"

probe "os-release" cat /etc/os-release
probe "user namespaces" sysctl user.max_user_namespaces
for p in /opt /etc/opt /home; do
    probe "mount of $p" findmnt -T "$p"
    probe "where $p resolves" readlink -f "$p"
done
probe "secret service bus name" gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.GetNameOwner org.freedesktop.secrets
probe_if "secure boot" mokutil --sb-state
probe "network devices" nmcli device
probe "input devices" grep -A4 -i -e touchpad -e trackpad /proc/bus/input/devices
probe_if "default terminal" xdg-terminal-exec --print-id
{ printf '\n== sudo version\n'; sudo --version 2>&1; } >> "$REPORT_DIR/report.txt"
probe "swap" swapon --show
probe_if "selinux" getenforce
probe_if "apparmor" aa-status --enabled
probe "flatpak preinstall" ls -la /usr/share/flatpak/preinstall.d
if [[ -n $DRIVE_DIR ]]; then
    probe "drive mount" findmnt -T "$DRIVE_DIR"
    probe "drive filesystem" df -T "$DRIVE_DIR"
    probe "archive folder" ls -la "$DRIVE_DIR"
else
    probe "mounted media" findmnt -R /run/media
fi

echo "probe-laptop: report in $REPORT_DIR/report.txt" >&2
