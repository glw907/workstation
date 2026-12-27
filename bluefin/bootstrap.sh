#!/usr/bin/env bash
set -euo pipefail

# Bluefin DX (stable) bootstrap for thinkpad-x1, and for the second
# workstation this same directory provisions later. It also runs on Bluefin
# Dakota, the image with bootc and no rpm-ostree: there `devmode` and `layer`
# have nothing to do, and `setup` takes the Dakota branch of each step that
# differs (has_rpm_ostree).
#
# Decisions and facts referenced here come from docs/MIGRATION-BRIEF.md, in this
# same directory. Read it before changing this script.
#
# Usage:
#   bootstrap.sh devmode   # run once, right after first boot; reboot after
#   bootstrap.sh layer     # run once, after the reboot from `devmode`
#   bootstrap.sh setup     # run once, right after the reboot from `layer`
#   bootstrap.sh setup --steps   # print setup's steps in order, run none
#
# Bringing a home across from another machine is home-archive.sh's job, before
# `setup` and after `ws-pass-key --store` (bluefin/README.md, step 8).
#
# Two reboots, and they are not optional. `devmode` rebases the image to
# bluefin-dx (a staged bootc switch that only takes effect on boot), and
# `layer` adds the layered RPMs to whatever image is actually booted. Running
# `layer` before the DX reboot would layer onto the non-DX deployment and
# strand the packages when the rebase lands.
#
# Every root command goes through run_sudo, which uses the `sudo -A` /
# claude-askpass flow when it works and plain `sudo` otherwise. On a fresh
# install before the `bin` package is stowed, that means plain `sudo`, so run
# the script interactively and sudo asks for the password in the terminal.

BLUEFIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$BLUEFIN_DIR")"

# Reads a list file, dropping comment and blank lines.
read_list() {
    grep -vE '^[[:space:]]*(#|$)' "$1"
}

# True on an image that layers packages with rpm-ostree (Bluefin Classic).
# Bluefin Dakota has bootc and no rpm-ostree, so a Dakota-only branch checks
# this and never the host name. BOOTSTRAP_NO_RPM_OSTREE=1 takes the Dakota
# branch on any host, which is how the tests reach it.
has_rpm_ostree() {
    [[ "${BOOTSTRAP_NO_RPM_OSTREE:-}" != 1 ]] && command -v rpm-ostree > /dev/null 2>&1
}

# run_sudo COMMAND...: runs COMMAND as root. It uses `sudo -A` when
# SUDO_ASKPASS names a helper and `sudo -k -A true` succeeds (claude-askpass,
# so a Claude session can run setup unattended), and plain `sudo` otherwise.
# The -k makes the probe ask the helper even when sudo holds a cached
# credential, so a helper that cannot answer is never chosen. The probe runs
# once, at the first root command, so a phase with none probes nothing.
SUDO_CMD=()
run_sudo() {
    if [[ ${#SUDO_CMD[@]} -eq 0 ]]; then
        SUDO_CMD=(sudo)
        if [[ -x "${SUDO_ASKPASS:-}" ]] && sudo -k -A true 2> /dev/null; then
            SUDO_CMD=(sudo -A)
        fi
    fi
    "${SUDO_CMD[@]}" "$@"
}

# The gsettings that writes to dconf; GSETTINGS points the tests at a stub.
GSETTINGS="${GSETTINGS:-/usr/bin/gsettings}"

# setup_stow pre-creates these dirs (to keep stow from folding them) and then
# runs the stow.
# Single-sourced from stow-packages.txt so check-drift cannot drift from
# what this script actually stows.
STOW_PACKAGES=()
mapfile -t STOW_PACKAGES < <(read_list "$BLUEFIN_DIR/stow-packages.txt")
# systemd skips a symlinked drop-in directory, so each one the systemd package carries is listed.
STOW_SHARED_DIRS=("$HOME/.local/bin" "$HOME/.claude" "$HOME/.config/systemd/user"
    "$HOME/.config/systemd/user/app-flatpak-co.hyprlab.Hylki-.scope.d")

# Where stow_clear_conflicts parks files it moves out of the way.
STOW_CONFLICT_BACKUP="$HOME/.dotfiles-preexisting"

# stow refuses to replace a real file at a target path, and a single conflict
# fails the whole package. On a fresh install that is easy to hit: `gh auth
# login` writes ~/.gitconfig, and anything launched before setup can leave a
# config file behind the same way.
#
# Only files the packages actually provide are considered, so unrelated
# neighbours in a shared target dir (the uv-installed shims in ~/.local/bin,
# say) are never touched. Conflicts are moved rather than deleted: the
# tracked copy supersedes them, but a backup costs nothing and keeps a
# surprise recoverable. Existing symlinks are left alone — they are either
# already ours or something stow should report on its own.
stow_clear_conflicts() {
    local pkg src rel target moved=0
    for pkg in "${STOW_PACKAGES[@]}"; do
        [[ -d "$DOTFILES_DIR/$pkg" ]] || continue
        while IFS= read -r -d '' src; do
            rel="${src#"$DOTFILES_DIR/$pkg/"}"
            target="$HOME/$rel"
            # A target reached through a stow-folded parent symlink resolves
            # to the tracked file inside the repo itself. That is not a
            # conflict, and moving it would gut the repo.
            if [[ -f "$target" && ! -L "$target" ]] \
                && [[ "$(realpath -m "$target")" != "$DOTFILES_DIR"/* ]]; then
                mkdir -p "$(dirname "$STOW_CONFLICT_BACKUP/$rel")"
                mv "$target" "$STOW_CONFLICT_BACKUP/$rel"
                echo "moved aside $target"
                moved=$((moved + 1))
            fi
        done < <(find "$DOTFILES_DIR/$pkg" -type f -print0)
    done
    if [[ $moved -gt 0 ]]; then
        echo "$moved pre-existing file(s) backed up under $STOW_CONFLICT_BACKUP"
    fi
}

# The running image's name, e.g. "bluefin" or "bluefin-dx". Bluefin writes
# this at build time; `ujust devmode` reads the same file to decide which way
# to toggle.
IMAGE_INFO_FILE="${IMAGE_INFO_FILE:-/usr/share/ublue-os/image-info.json}"

current_image_name() {
    jq -rc '."image-name"' "$IMAGE_INFO_FILE" 2> /dev/null || echo unknown
}

# True when the booted deployment is a -dx image, including the Nvidia
# variants (bluefin-dx-nvidia-open on pavilion). Both `layer` and `setup`
# gate on this: the whole point of the devmode phase is that everything after
# it assumes DX, and silently proceeding on the base image produces a machine
# that looks set up but has no docker, no dx-group, and no DX flatpaks.
on_dx_image() {
    local name
    name="$(current_image_name)"
    [[ "$name" == *-dx || "$name" == *-dx-nvidia* ]]
}

require_dx_image() {
    if on_dx_image; then
        return 0
    fi
    cat >&2 <<EOF
HARD STOP: this is not a Developer Experience image.
  booted image: $(current_image_name)

Run the devmode phase first, then reboot:
  $0 devmode
  sudo systemctl reboot
EOF
    return 1
}

# `ujust devmode` runs `bootc switch --enforce-container-sigpolicy` to the
# matching -dx image tag. It is the project-supported mechanism and is
# preferred over calling bootc directly, so that the image reference stays
# whatever Bluefin says it should be rather than one hardcoded here.
phase_devmode() {
    echo "== devmode: rebase to the Developer Experience image =="
    if ! has_rpm_ostree; then
        echo "this image has no rpm-ostree (Bluefin Dakota) and needs no devmode rebase, nothing to do"
        return 0
    fi
    if on_dx_image; then
        echo "already on $(current_image_name), nothing to do"
        return
    fi

    cat <<'EOF'
`ujust devmode` will prompt three times. Answer:

  "Would you like to enable developer mode?"                 -> yes
  "Do you want to also install the default development
   flatpaks?"                                               -> no
  "Do you want to install extra monospace fonts?"            -> no

The two "no" answers are deliberate. Flatpaks come from flatpaks.txt in this
directory, tracked so the second workstation gets the same set; letting ujust
install its own would put untracked apps on the machine. The fonts are simply
not needed: the base image already ships JetBrains Mono and Symbols Nerd Font
Mono, which is all kitty.conf asks for, and Ptyxis uses the system monospace.

EOF
    ujust devmode

    echo
    echo "Rebase staged. Reboot, then run:"
    echo "  $0 layer"
}

phase_layer() {
    if ! has_rpm_ostree; then
        echo "== layer: this image has no rpm-ostree (Bluefin Dakota) and layers nothing, nothing to do =="
        return 0
    fi
    require_dx_image

    echo "== layer: rpm-ostree install =="
    local list="$BLUEFIN_DIR/layered-packages.txt"
    if [[ ! -f "$list" ]]; then
        echo "layered-packages.txt not found in $BLUEFIN_DIR, nothing to layer" >&2
        exit 1
    fi
    local pkgs=()
    mapfile -t pkgs < <(read_list "$list")
    if [[ ${#pkgs[@]} -eq 0 ]]; then
        echo "layered-packages.txt is empty, nothing to layer" >&2
        exit 1
    fi
    run_sudo rpm-ostree install --idempotent "${pkgs[@]}"

    echo
    echo "Layering staged. Reboot, then run:"
    echo "  $0 setup"
}

# Every multi-command setup step ends its commands with `|| return 1`.
# phase_setup calls steps inside `if ! "$step"`, and bash suppresses errexit
# for the whole dynamic extent of a condition, so without the explicit
# returns a step reports only its LAST command's status and mid-step
# failures vanish (caught by the 2026-08-30 verification pass).
setup_etc_drops() {
    echo "== setup: /etc drops =="

    # Layered Chromium's policies, on Classic. On Dakota the chrome-setup step
    # installs the same files into Chrome's folder.
    if has_rpm_ostree; then
        run_sudo mkdir -p /etc/chromium/policies/managed || return 1
        shopt -s nullglob
        local policies=("$BLUEFIN_DIR"/etc/chromium-policies/*.json)
        shopt -u nullglob
        if [[ ${#policies[@]} -eq 0 ]]; then
            echo "no chromium policy files found in $BLUEFIN_DIR/etc/chromium-policies, skipping" >&2
        else
            run_sudo install -m 0644 "${policies[@]}" /etc/chromium/policies/managed/ || return 1
        fi
    fi

    run_sudo install -m 0644 "$BLUEFIN_DIR/etc/udev/51-android.rules" \
        /etc/udev/rules.d/51-android.rules || return 1
    run_sudo udevadm control --reload-rules || return 1
    run_sudo udevadm trigger || return 1
    # The rule grants uaccess via udev TAG+="uaccess" for known Android
    # vendor IDs; no group membership or relogin needed.

    # The GDM drop check-drift pairs for this host. Only thinkpad-x1, which
    # unlocks its disk with a passphrase, gets auto-login. Every other answer,
    # pavilion (a TPM unlock) or an unset name included, gets the drop without
    # it. Classic hosts got it by hand; a Dakota install gets it here.
    if ! has_rpm_ostree; then
        local gdm="$BLUEFIN_DIR/etc/gdm/custom.conf.pavilion"
        if [[ "$(hostname 2> /dev/null)" == thinkpad-x1 ]]; then
            gdm="$BLUEFIN_DIR/etc/gdm/custom.conf"
        fi
        run_sudo install -D -m 0644 "$gdm" /etc/gdm/custom.conf || return 1
    fi

    # Steam's window scale for the 4K monitor, pavilion only.
    if [[ "$(hostname 2> /dev/null)" == pavilion ]]; then
        run_sudo install -D -m 0644 "$BLUEFIN_DIR/etc/environment.d/60-steam-scale.conf" \
            /etc/environment.d/60-steam-scale.conf || return 1
    fi
}

setup_dx_group() {
    echo "== setup: ujust dx-group =="
    require_dx_image || return 1
    ujust dx-group
}

# Removes Flatpaks another app replaced: Proton Pass replaced 1Password, and
# Hylki replaced Thunderbird. This sticks. The system Flatpak set is installed
# by `ujust install-system-flatpaks`, which is a manual "for rebasers" recipe,
# not something an image update re-runs.
setup_remove_conflicting_flatpaks() {
    echo "== setup: remove superseded Flatpaks (Hylki is the mail client) =="
    local app=com.onepassword.OnePassword
    if flatpak info "$app" > /dev/null 2>&1; then
        echo "removing $app"
        flatpak uninstall --system -y --delete-data "$app" || return 1
    else
        echo "$app not installed, skipping"
    fi

    # Bluefin's stock set still names Thunderbird. Thunderbird is retired
    # (Geoff, 2026-10-18; Hylki is the mail client, in flatpaks.txt), so drop
    # every build the stock set brings.
    for app in org.mozilla.Thunderbird org.mozilla.thunderbird_esr org.mozilla.thunderbird; do
        if flatpak info "$app" > /dev/null 2>&1; then
            echo "removing $app (retired)"
            flatpak uninstall --system -y --delete-data "$app" || return 1
        fi
    done

    # Firefox is the default browser on both hosts, and setup_firefox sets it. On
    # Classic the layered Chromium RPM is the test and development browser,
    # so this only checks that it is present. Dakota layers nothing, and its
    # chrome-setup step installs Chrome.
    if ! has_rpm_ostree; then
        return 0
    fi
    if [[ -f /usr/share/applications/chromium-browser.desktop ]]; then
        echo "chromium-browser.desktop present (layered RPM, test and dev browser)"
    else
        echo "WARNING: /usr/share/applications/chromium-browser.desktop not found;" >&2
        echo "         is the chromium RPM layered? (bootstrap.sh layer)" >&2
    fi
}

setup_flatpaks() {
    echo "== setup: flatpak install =="
    local apps=() rest=() app url rc=0
    local -A refs=()
    mapfile -t apps < <(read_list "$BLUEFIN_DIR/flatpaks.txt")
    # An app named in flatpakrefs.txt comes from its vendor's own remote, which its
    # .flatpakref file adds. Adding a remote takes root, so that install runs through sudo.
    # Every other app comes from Flathub, and one failure doesn't stop the others.
    while read -r app url; do
        refs[$app]="$url"
    done < <(read_list "$BLUEFIN_DIR/flatpakrefs.txt")
    for app in "${apps[@]}"; do
        # A gaming image ships Steam itself, and a second copy would split the library.
        if [[ "$app" == com.valvesoftware.Steam && -x "${STEAM_BIN:-/usr/bin/steam}" ]]; then
            echo "$app: the image ships Steam, skipping"
        elif [[ -n "${refs[$app]:-}" ]]; then
            flatpak info "$app" > /dev/null 2>&1 ||
                run_sudo flatpak install -y --system --from "${refs[$app]}" || rc=1
        else
            rest+=("$app")
        fi
    done
    flatpak install --or-update -y flathub "${rest[@]}" || rc=1
    return "$rc"
}

setup_brew() {
    echo "== setup: brew bundle =="
    if ! command -v brew > /dev/null 2>&1; then
        # Bluefin DX ships Homebrew preinstalled; this is a fallback in case
        # that isn't true for this image build. Verify on first boot.
        echo "brew not on PATH, installing Homebrew..."
        NONINTERACTIVE=1 /bin/bash -c \
            "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || return 1
        # The installer does not put brew on PATH; eval by absolute path so
        # the bundle step below works in this same process.
        eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)" || return 1
    fi
    eval "$(brew shellenv)" || return 1
    # Homebrew refuses a third-party formula until it is trusted, one host at a time. Only pavilion
    # installs this one, and the hostname is not set yet when a new host reaches this step.
    brew tap stalwartlabs/tap || return 1
    brew trust --formula stalwartlabs/tap/vandelay || return 1
    brew bundle --file="$BLUEFIN_DIR/Brewfile"
}

setup_mise_uv() {
    echo "== setup: mise + uv tool installs =="
    eval "$(mise activate bash)" || return 1
    mise use --global node@lts || return 1

    # Python CLI tools ride uv rather than Homebrew. uv-tools.txt is the
    # source of truth; check-drift reconciles `uv tool list` against it.
    # A line is an install spec plus optional extra arguments (a --python
    # pin, say). read -a splits it without glob-expanding the extras brackets.
    local line args
    while IFS= read -r line; do
        read -r -a args <<< "$line"
        uv tool install "${args[@]}" || return 1
    done < <(read_list "$BLUEFIN_DIR/uv-tools.txt")
}

setup_stow() {
    echo "== setup: stow dotfiles packages =="
    # Pre-create the target dirs that other things also write into, so stow
    # symlinks their direct children instead of folding each dir into one
    # repo symlink. Only the dirs listed here are unfolded; a package's own
    # subdirs (for example ~/.claude/skills) still fold, so anything writing
    # inside one of those lands in ~/.dotfiles.
    mkdir -p "${STOW_SHARED_DIRS[@]}" || return 1
    stow_clear_conflicts || return 1
    (cd "$DOTFILES_DIR" && stow -R "${STOW_PACKAGES[@]}")
}

setup_projects_repos() {
    echo "== setup: initiatives clone =="
    if [[ ! -d "$HOME/Projects/initiatives/.git" ]]; then
        # A Dakota move signs gh in before setup; when it hasn't, the clone
        # waits for the next run instead of failing the step.
        if ! has_rpm_ostree && ! gh auth status > /dev/null 2>&1; then
            echo "note: gh is not signed in, so ~/Projects/initiatives is not cloned;"
            echo "      run gh auth login, then bootstrap.sh setup again"
            return 0
        fi
        mkdir -p "$HOME/Projects" || return 1
        gh repo clone glw907/initiatives "$HOME/Projects/initiatives" || return 1
    fi
}

setup_git_hooks() {
    echo "== setup: repo git hooks =="
    # The pre-commit hook runs gitleaks over staged content; this repo is
    # public, so the hook is the last local line of defense for secrets.
    (cd "$DOTFILES_DIR" && git config core.hooksPath scripts/githooks)
}

setup_vale_styles() {
    echo "== setup: vale style packages =="
    # The Google and Microsoft style trees are deliberately not committed
    # (vale/.gitignore); `vale sync` fetches them into the stowed config.
    # Without this step every Vale run, including the vale-hook Claude hook,
    # errors on an empty StylesPath.
    (cd "$HOME/.config/vale" && vale sync)
}

setup_upkeep_timer() {
    echo "== setup: upkeep timers (weekly drift, monthly model review) =="
    # check-drift.timer arrives via the upkeep stow package; it notifies
    # only when the repo and the live machine disagree.
    systemctl --user daemon-reload || return 1
    systemctl --user enable --now check-drift.timer
    systemctl --user enable --now workstation-sync.timer
    systemctl --user enable --now model-review.timer
    # Fedora's chromium ships without Widevine; the weekly updater installs and refreshes it.
    systemctl --user enable --now widevine-update.timer
    # Rufin takes no sleep inhibitor itself; rufin-awake holds one while it plays.
    systemctl --user enable --now rufin-awake.service
    # Lingering keeps the user manager up with no login session, so user
    # timers fire after a logout or a reboot (Geoff, 2026-10-14).
    loginctl enable-linger "$USER" || run_sudo loginctl enable-linger "$USER"
    # The alerts subscriber needs the monitor read token, which reaches ~/.local/secrets only after
    # a secrets sync, so it stays off until then (monitor-subscribe exits 1 without it).
    if grep -q '^export MONITOR_READ_TOKEN=' "$HOME/.local/secrets" 2>/dev/null; then
        systemctl --user enable --now monitor-subscribe.service
    fi
}

# kitty is not the daily terminal on Bluefin -- Ptyxis is, and it ships with
# the image. kitty is installed only as the gate platform for the
# `standards:tui-visual-verify` skill, whose kitty-shot harness drives a real kitty
# window through kitty's remote control and photographs it. Ptyxis has no
# remote-control equivalent, so nothing else can stand in.
setup_kitty() {
    echo "== setup: kitty upstream installer (TUI verification gate) =="
    local kitty_bin="$HOME/.local/kitty.app/bin/kitty"
    if [[ -x "$kitty_bin" ]]; then
        echo "kitty already installed, skipping"
        return
    fi
    # launch=n keeps the installer from opening a kitty window, which would
    # block a non-interactive run (same fix update-kitty carries).
    curl -fsSL https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin launch=n || return 1
    if [[ ! -x "$kitty_bin" ]]; then
        echo "kitty install failed: $kitty_bin not found" >&2
        return 1
    fi
    # The installer populates ~/.local/kitty.app only; kitty reaches PATH
    # through these links (the kitty-shot harness invokes bare `kitty`).
    ln -sf "$HOME/.local/kitty.app/bin/kitty" "$HOME/.local/bin/kitty" || return 1
    ln -sf "$HOME/.local/kitty.app/bin/kitten" "$HOME/.local/bin/kitten"
}

# Firefox is Geoff's daily browser on both hosts (Geoff, 2026-12-17), and
# Chrome or Chromium is the test and development browser. Firefox is the
# Flathub Flatpak that flatpaks.txt installs, with Bluefin's own look. Its
# policies (bluefin/firefox/policies.json) install Proton Pass and set search
# and privacy. A Flatpak Firefox reads them from the
# org.mozilla.firefox.systemconfig extension folder, which the sandbox mounts
# at /app/etc/firefox (Mozilla's admin guide, "Configuring policies"). The
# file is copied, not linked, because a link into the home doesn't resolve
# inside the sandbox.
FIREFOX_SYSTEMCONFIG=/var/lib/flatpak/extension/org.mozilla.firefox.systemconfig/x86_64/stable
# Dakota's image owns that folder: /usr/lib/tmpfiles.d/firefox-flatpak-systemconfig.conf
# links it into read-only /usr at every boot, to deliver the image's own prefs. Firefox
# stays stock there (Geoff, 2026-12-17): no policies are installed, and Firefox Sync and
# the owner's own settings carry the add-ons, search, and privacy choices.
FIREFOX_IMAGE_TMPFILES="${FIREFOX_IMAGE_TMPFILES:-/usr/lib/tmpfiles.d/firefox-flatpak-systemconfig.conf}"
# Without policies, the settings setup still owns go in user.js, the per-profile file Firefox
# applies at every start (bluefin/firefox/user.js: the built-in password manager off). A
# profile exists only after Firefox's first run, so a later setup run covers a new one. A
# user.js that isn't this repo's is left alone and named.
FIREFOX_PROFILES="${FIREFOX_PROFILES:-$HOME/.var/app/org.mozilla.firefox/config/mozilla/firefox}"
setup_firefox_user_js() {
    local prefs profile found=0
    for prefs in "$FIREFOX_PROFILES"/*/prefs.js; do
        [[ -f "$prefs" ]] || continue
        profile="$(dirname "$prefs")"
        found=1
        if [[ -f "$profile/user.js" ]] && ! grep -q 'bootstrap.sh setup_firefox' "$profile/user.js"; then
            echo "left in place: $profile/user.js is not this repo's"
            continue
        fi
        cp -- "$BLUEFIN_DIR/firefox/user.js" "$profile/user.js" || return 1
        echo "user.js installed in $(basename "$profile")"
    done
    [[ $found == 1 ]] || echo "note: no Firefox profile yet; run setup again after Firefox's first start"
}
setup_firefox() {
    echo "== setup: Firefox Flatpak (daily browser) =="
    flatpak info org.mozilla.firefox > /dev/null 2>&1 || {
        echo "Firefox Flatpak not installed; setup_flatpaks installs it" >&2
        return 1
    }
    if [[ -f "$FIREFOX_IMAGE_TMPFILES" ]]; then
        echo "note: the image owns Firefox's system config, so Firefox stays stock: no policies"
        setup_firefox_user_js || return 1
    else
        run_sudo install -D -m 0644 "$BLUEFIN_DIR/firefox/policies.json" \
            "$FIREFOX_SYSTEMCONFIG/policies/policies.json" || return 1
    fi
    xdg-settings set default-web-browser org.mozilla.firefox.desktop || return 1
    echo "default browser set to org.mozilla.firefox.desktop"
    setup_remove_zen
}

# Zen was the daily browser until 2026-12-17, and Geoff asked for it gone from
# both hosts, profile included. Firefox starts from a fresh profile. Each path
# is Zen's alone, so a second run finds nothing to remove.
setup_remove_zen() {
    local path removed=0
    for path in "$HOME/.local/zen" "$HOME/.local/bin/zen" \
        "$HOME/.local/share/zen-gnome-theme" "$HOME/.local/share/applications/zen.desktop" \
        "$HOME/.config/zen" "$HOME/.zen" "$HOME/.cache/zen"; do
        if [[ -e "$path" || -L "$path" ]]; then
            rm -rf -- "$path" || return 1
            echo "removed $path"
            removed=$((removed + 1))
        fi
    done
    [[ $removed -gt 0 ]] || echo "no Zen files left to remove"
}

# Prints a --schemadir option for a schema that ships inside a GNOME Shell
# extension (dash-to-dock, say), which the global schema cache doesn't
# include. Prints nothing for any other schema. Same function as check-drift's;
# duplicated so each script stays standalone.
schema_dir_opt() {
    [[ "$1" == org.gnome.shell.extensions.* ]] || return 0
    local d
    for d in /usr/share/gnome-shell/extensions/*/schemas \
             "$HOME"/.local/share/gnome-shell/extensions/*/schemas; do
        if grep -qs "id=\"$1\"" "$d"/*.gschema.xml; then
            echo "--schemadir $d"
            return 0
        fi
    done
}

# Always /usr/bin/gsettings outside the tests: Homebrew's glib puts its own gsettings first on
# PATH, and that build has no dconf module, so it silently falls back to a
# keyfile (~/.config/glib-2.0/settings/keyfile) the desktop never reads.
setup_gnome_settings() {
    echo "== setup: GNOME settings (gnome-settings.txt) =="
    # Manifest values are the serialized form `gsettings get` prints, which
    # `gsettings set` parses back for every key type, so no per-type quoting
    # is needed here.
    local schema key value
    while read -r schema key value; do
        # shellcheck disable=SC2046 # the option is two words on purpose
        "$GSETTINGS" $(schema_dir_opt "$schema") set "$schema" "$key" "$value" || return 1
    done < <(gnome_settings_list)
}

# Prints the GNOME settings lines for this image: gnome-settings.txt, and
# without rpm-ostree, gnome-settings-dakota.txt read after it. A Dakota line
# replaces the shared line with the same schema and key, in its place; one
# with no shared line comes at the end. Same function as check-drift's;
# duplicated so each script stays standalone.
gnome_settings_list() {
    if has_rpm_ostree; then
        read_list "$BLUEFIN_DIR/gnome-settings.txt"
        return
    fi
    awk 'NR == FNR { k = $1 " " $2; over[k] = $0; order[++n] = k; next }
        { k = $1 " " $2; if (k in over) { print over[k]; used[k] = 1 } else print }
        END { for (i = 1; i <= n; i++) if (!(order[i] in used)) print over[order[i]] }' \
        <(read_list "$BLUEFIN_DIR/gnome-settings-dakota.txt") \
        <(read_list "$BLUEFIN_DIR/gnome-settings.txt")
}

# Claude Code comes from the Homebrew cask in the Brewfile, installed by
# setup_brew like every other CLI tool. The brief originally called for the
# native installer into ~/.local/bin; the cask is the idiomatic tier for a
# CLI tool here and rides `ujust update` with everything else, so there is no
# separate self-update path to keep track of. Bluefin also ships the cask
# preinstalled, and a native install would shadow it on PATH.
setup_verify_claude_code() {
    echo "== setup: verify Claude Code =="
    if ! command -v claude > /dev/null 2>&1; then
        echo "claude not on PATH after brew bundle" >&2
        return 1
    fi
    echo "claude: $(command -v claude)"
    if [[ -x "$HOME/.local/bin/claude" ]]; then
        echo "WARNING: a native-installer Claude Code at ~/.local/bin/claude" >&2
        echo "         shadows the Homebrew cask. Remove it to keep one" >&2
        echo "         install and one update path." >&2
    fi
}

setup_claude_settings() {
    echo "== setup: generate ~/.claude/settings.json =="
    "$DOTFILES_DIR/bin/.local/bin/claude-tooling-sync" apply
}

# Dakota spells the home /home/$USER, so Claude Code keys each project by a
# folder named -home-$USER-... where Classic used -var-home-$USER-...: without a
# link, the move's projects lose their history. Each -var-home-$USER entry gets
# a link beside it named without the leading -var. An existing entry of that
# name is left alone and named. A home under /var/home needs no link.
setup_claude_project_links() {
    echo "== setup: Claude Code project links =="
    if [[ "$HOME" == /var/home* ]]; then
        echo "home is $HOME; no link needed"
        return 0
    fi
    local projects="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects"
    [[ -d "$projects" ]] || return 0
    local entry name link
    for entry in "$projects/-var-home-$USER" "$projects/-var-home-$USER"-*; do
        [[ -e "$entry" ]] || continue
        name=$(basename -- "$entry")
        link="$projects/${name#-var}"
        if [[ -L "$link" && "$(readlink -- "$link")" == "$name" ]]; then
            continue
        fi
        if [[ -e "$link" || -L "$link" ]]; then
            echo "left in place: ${name#-var}"
            continue
        fi
        ln -s -- "$name" "$link"
        echo "linked ${name#-var} -> $name"
    done
}

# kitty-headless-shot's capture box. Creating it pulls an image and installs
# packages, so a box that exists is left as it is.
setup_term_headless() {
    echo "== setup: term-headless capture box =="
    if grep -qw term-headless < <(distrobox list 2> /dev/null); then
        echo "term-headless exists"
        return 0
    fi
    "$DOTFILES_DIR/bin/.local/bin/kitty-headless-shot" setup
}

# BOOTSTRAP_HOLD_SYNCTHING=1 holds syncthing back, for a restored home whose
# folders don't yet match the other host's (the Dakota move, key path step 13).
setup_syncthing() {
    echo "== setup: syncthing user service =="
    if [[ "${BOOTSTRAP_HOLD_SYNCTHING:-}" == 1 ]]; then
        echo "note: BOOTSTRAP_HOLD_SYNCTHING=1, so syncthing is not started;"
        echo "      start it later with \`brew services start syncthing\`"
        return 0
    fi
    brew services start syncthing
}

# The browser lines name the browser dev-browser runs: Chrome where its binary
# exists (DEV_BROWSER_CHROME, as dev-browser reads it), Chromium elsewhere.
print_checklist() {
    local browser=Chromium browser_source="the layered Chromium"
    if [[ -x "${DEV_BROWSER_CHROME:-/opt/google/chrome/chrome}" ]]; then
        browser=Chrome
        browser_source="Chrome from /opt/google/chrome"
    fi

    cat <<'EOF'

== Post-setup verification checklist ==

Proton Pass (the age key's only scripted path):
  - `pass-cli --version` works (Brewfile).
  - `ws-pass-key --status` prints path=proton once the host's agent token is
    stored (`ws-pass-key --store`); see ~/.claude/docs/bluefin-admin/secrets.md.

EOF
    # Only an image with SELinux labels has restorecon; Dakota has none.
    if command -v restorecon > /dev/null 2>&1; then
        cat <<EOF
SELinux (brief: skipping this is a documented cause of broken logins):
  - After restoring anything into /var/home, run:
      sudo restorecon -R -v $HOME

EOF
    fi
    printf '%s\n' \
        "Browsers:" \
        "  - chrome://policy in $browser shows the managed policies applied (Kagi" \
        "    search and homepage, no Google telemetry, built-in password manager off," \
        "    no default-browser prompt)." \
        "  - $browser has one profile, \`Default\`, for development work. It carries" \
        "    only the Claude extension, installed by hand: policy is browser-wide and" \
        "    would reach every test browser too. Proton Pass is in Firefox." \
        "  - $browser_source is the test browser, and the Firefox Flatpak is the" \
        "    daily one."
    cat <<'EOF'
  - `xdg-settings get default-web-browser` prints org.mozilla.firefox.desktop.
  - about:policies in Firefox lists the policies from
    bluefin/firefox/policies.json as active, and Proton Pass appears in
    about:addons. Sign in to Firefox Sync for bookmarks and history.

Hylki (desktop mail client) and GNOME Online Accounts:
  - `flatpak list | grep -i thunderbird` returns nothing.
  - Add the ward account (Calendar and Contacts on mail.907.life) in
    Settings > Online Accounts; GNOME Contacts and GNOME Calendar read it,
    and Hylki uses those address books and calendars.
  - Launch Hylki once and sign in over JMAP at https://mail.907.life.

Android:
  - `adb devices` sees a plugged-in device (uaccess tagging applies
    immediately on replug, no login required).

Homebrew / mise / uv:
  - `brew doctor`
  - `mise doctor`
  - `uv tool list` matches bluefin/uv-tools.txt (check-drift verifies)
  - `vale sync` already ran; `vale --version` works and ~/.config/vale/styles
    is populated

Dotfiles:
  - `stow -n $(grep -vE '^[[:space:]]*(#|$)' bluefin/stow-packages.txt)`
    reports no conflicts (already stowed by this script; -n dry-runs to confirm).

Terminal:
EOF
    echo "  - Ghostty is the daily terminal; the ghostty stow package holds its config,"
    echo "    today's palette as two themes, light and dark, and the default-terminal list."
    if has_rpm_ostree; then
        echo "    On Classic it is layered from the COPR in bluefin/etc/yum.repos.d."
    fi
    cat <<'EOF'

TUI verification gate (standards:tui-visual-verify / kitty-shot):
  - `kitty --version` and `xdotool --version` both work.
  - Launch kitty, then confirm `xdotool search --name kitty` finds it. If it
    finds nothing, the `linux_display_server x11` line in kitty.conf did not
    take and kitty is running on native Wayland, where xdotool and
    ImageMagick's `import` are both blind. The harness depends on this.
  - Glyphs render rather than tofu (JetBrains Mono + Symbols Nerd Font Mono,
    both already in the base image; nothing is installed for them).

Claude Code, syncthing:
  - `claude --version`, and `command -v claude` points into
    /home/linuxbrew/.linuxbrew/bin, not ~/.local/bin
  - syncthing web UI reachable at http://127.0.0.1:8384

Image:
EOF
    if has_rpm_ostree; then
        cat <<'EOF'
  - `rpm-ostree status` shows a bluefin-dx image, and lists chromium as its
    layered package.
  - `docker --version` works (DX ships it; its absence means the devmode
    rebase never landed).
EOF
    else
        cat <<'EOF'
  - `sudo bootc status` shows the booted Bluefin Dakota image and its digest.
EOF
    fi
    cat <<'EOF'

Next: create this host's Proton Pass agent token (viewer on the Age key
vault) and store it with `ws-pass-key --store`.

A home moved from another machine came across before this run, through
home-archive.sh restore (bluefin/README.md, step 8). A workstation with no
home to bring across is DONE at this point; its home directory content
arrives by other means (git clones, syncthing).
EOF
}

# Prints setup's steps in run order. Dakota has no DX rebase and no dx group,
# and installs Chrome (chrome-setup) after the upkeep timers, once the stowed
# chrome-update.timer exists. It adds the project links and the capture box
# before syncthing, which starts last.
setup_steps() {
    echo setup_etc_drops
    if has_rpm_ostree; then
        echo setup_dx_group
    fi
    printf '%s\n' setup_remove_conflicting_flatpaks setup_flatpaks setup_brew \
        setup_mise_uv setup_stow setup_projects_repos setup_git_hooks \
        setup_vale_styles setup_upkeep_timer
    if ! has_rpm_ostree; then
        echo chrome-setup
    fi
    printf '%s\n' setup_kitty setup_firefox setup_gnome_settings \
        setup_verify_claude_code setup_claude_settings
    if ! has_rpm_ostree; then
        printf '%s\n' setup_claude_project_links setup_term_headless
    fi
    echo setup_syncthing
}

# Runs one step by its name from setup_steps.
run_step() {
    case "$1" in
        chrome-setup) "$BLUEFIN_DIR/chrome-setup.sh" ;;
        *) "$1" ;;
    esac
}

phase_setup() {
    local steps=()
    mapfile -t steps < <(setup_steps)
    case "${1:-}" in
        --steps)
            printf '%s\n' "${steps[@]}"
            return 0
            ;;
        "") ;;
        *)
            echo "setup: unknown argument: $1" >&2
            return 2
            ;;
    esac

    if has_rpm_ostree; then
        # Bare call, outside any condition, so errexit is live and a non-DX
        # image hard-stops the whole phase (the README promises this).
        require_dx_image
    fi

    local failed=()
    local step
    for step in "${steps[@]}"; do
        if ! run_step "$step"; then
            echo "FAILED: $step" >&2
            failed+=("$step")
        fi
    done

    print_checklist

    if [[ ${#failed[@]} -gt 0 ]]; then
        echo >&2
        echo "phase_setup: ${#failed[@]} step(s) failed: ${failed[*]}" >&2
        exit 1
    fi
}

# Sourced, as tests/dakota-idiom.test.sh does to run one step, the script
# defines its functions and runs nothing.
if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
    return 0
fi

case "${1:-}" in
    devmode)
        phase_devmode
        ;;
    layer)
        phase_layer
        ;;
    setup)
        phase_setup "${2:-}"
        ;;
    *)
        echo "Usage: $0 {devmode|layer|setup [--steps]}" >&2
        exit 1
        ;;
esac
