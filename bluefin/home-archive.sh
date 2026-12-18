#!/usr/bin/env bash
# home-archive.sh: archive the whole home for a machine move, and restore a named list from it.
#
# Usage:
#   home-archive.sh create              # tar $HOME minus the excludes, plus the /etc capture
#   home-archive.sh upload              # put the chunks in R2 under <host>/<date>/
#   home-archive.sh copy DIR            # copy the chunks and the encrypted manifest to DIR
#   home-archive.sh verify [--host H] [--from DIR]
#   home-archive.sh check-list          # every restore-list entry is in the manifest, counts equal
#   home-archive.sh restore [--host H] [--from DIR]
#
# create writes two archives into ARCHIVE_DIR (default ~/.local/state/home-archive): the home, and a
# second tar, taken through sudo, of the saved networks and the host's /etc drops. Each is
# tar | zstd | age -r AGE_PUBKEY, split into CHUNK_SIZE chunks (default 250MB), so the
# machine that makes it needs no private key. The manifest holds both listings, each plain
# tar's SHA-256, each chunk's SHA-256 and size, and a find count of each restore-list path.
# manifest.txt stays plain in ARCHIVE_DIR and is never sent; manifest.txt.age goes with the
# chunks.
#
# verify and restore read R2 at <host>/<the date <host>/latest names>, or DIR with --from.
# Either fetches the workstation age key through ws-pass-key into /dev/shm and refuses a key
# whose public half isn't AGE_PUBKEY.
#
# Environment: ARCHIVE_DIR, CHUNK_SIZE, AGE_PUBKEY, AGE_KEY_CACHE (the key cache, under
# /dev/shm or $XDG_RUNTIME_DIR), HOME_ARCHIVE_ROOT (the root the /etc capture reads and the networks return to,
# default /), WS_PASS_KEY and SECRETS_SYNC (the helpers' paths), R2_BUCKET.
set -euo pipefail
umask 077

BLUEFIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$BLUEFIN_DIR")"

ARCHIVE_DIR="${ARCHIVE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/home-archive}"
CHUNK_SIZE="${CHUNK_SIZE:-250MB}"
AGE_PUBKEY="${AGE_PUBKEY:-age197mcd2m3z90t49n9t5v3ujjntw7krfkw5y9sjfc545v28qvezugshg7jgk}"
AGE_KEY_CACHE="${AGE_KEY_CACHE:-/dev/shm/.age-key-$(id -u)}"
ROOT="${HOME_ARCHIVE_ROOT:-/}"
WS_PASS_KEY="${WS_PASS_KEY:-$DOTFILES_DIR/bin/.local/bin/ws-pass-key}"
SECRETS_SYNC="${SECRETS_SYNC:-$DOTFILES_DIR/scripts/secrets/sync.sh}"
R2_BUCKET="${R2_BUCKET:-workstation-backup}"
RESTORE_LIST="$BLUEFIN_DIR/home-restore-list.txt"
EXCLUDE_LIST="$BLUEFIN_DIR/home-archive-exclude.txt"
MANIFEST=manifest.txt
NETWORKS=etc/NetworkManager/system-connections

# The /etc capture, relative to ROOT: the saved networks, then where the repo's drops land.
# Only the networks come back; the rest is a record of what this host had.
ETC_PATHS=(
    "$NETWORKS"
    etc/NetworkManager/conf.d
    etc/chromium/policies/managed
    etc/opt/chrome/policies/managed
    etc/udev/rules.d
    etc/gdm/custom.conf
    etc/bluetooth/main.conf
    etc/modprobe.d
    etc/systemd/system
    etc/systemd/logind.conf.d
    etc/systemd/resolved.conf.d
    etc/systemd/user.conf.d
    etc/systemd/zram-generator.conf.d
    etc/sysusers.d
    etc/sudoers.d
    etc/avahi/avahi-daemon.conf
    etc/samba/smb.conf
)

TMP=""
cleanup() { [[ -z "$TMP" ]] || rm -rf "$TMP"; }
trap cleanup EXIT

die() { echo "home-archive: $*" >&2; exit 1; }
say() { echo "== home-archive: $* =="; }

# Makes the run's scratch folder in RAM: it holds a decrypted manifest and nothing under $HOME.
scratch() {
    [[ -n "$TMP" ]] || TMP="$(mktemp -d -p /dev/shm home-archive.XXXXXX)"
}

# Fills SUDO with `sudo -A` when SUDO_ASKPASS names a helper that works, else plain `sudo`.
SUDO=()
pick_sudo() {
    [[ ${#SUDO[@]} -eq 0 ]] || return 0
    if [[ -x "${SUDO_ASKPASS:-}" ]] && sudo -k -A true 2>/dev/null; then
        SUDO=(sudo -A)
    else
        SUDO=(sudo)
    fi
}

# Prints a list file's entries, dropping comment and blank lines.
read_list() { grep -vE '^[[:space:]]*(#|$)' "$1"; }

# The restore list's paths to bring back, and its ! lines without the !.
restore_paths() { read_list "$RESTORE_LIST" | grep -v '^!' || true; }
restore_drops() { read_list "$RESTORE_LIST" | sed -n 's/^!//p'; }

# Turns a list pattern into a whole-path ERE in which * matches within one path part.
glob_to_ere() {
    printf '%s' "$1" | sed -e 's/[][\.^$+?(){}|]/\\&/g' -e 's/\*/[^\/]*/g'
}

sha() { sha256sum "$1" | cut -d' ' -f1; }
size() { stat -c %s "$1"; }
avail() { df --output=avail -B1 "$1" | tail -n1 | tr -d ' '; }

# Manifest readers. A manifest line is tab-separated: a kind, then its fields.
m_field() { awk -F'\t' -v k="$2" '$1 == k { print $2; exit }' "$1"; }
# m_chunks prints every chunk's name, hash, and size, or only archive $2's.
m_chunks() { awk -F'\t' -v a="${2:-}" '$1 == "chunk" && (a == "" || $2 == a) { print $3 "\t" $4 "\t" $5 }' "$1"; }
m_list() { awk -F'\t' -v a="$2" '$1 == "list" && $2 == a { sub(/^list\t[^\t]*\t/, ""); print }' "$1"; }
m_tarsum() { awk -F'\t' -v a="$2" '$1 == "tar" && $2 == a { print $3 }' "$1"; }
m_counts() { awk -F'\t' '$1 == "count" { print $2 "\t" $3 }' "$1"; }
m_total() { awk -F'\t' '$1 == "chunk" { n += $5 } END { printf "%d\n", n }' "$1"; }

# Prints the find expression that prunes the exclude list, one argument per line, each
# test after an -o (home_entries drops the first).
prune_args() {
    local line
    while IFS= read -r line; do
        echo -o
        if [[ $line == ./* ]]; then
            printf '%s\n' -regex "$(glob_to_ere "$line")"
        else
            printf '%s\n' -name "$line"
        fi
    done < <(read_list "$EXCLUDE_LIST")
    # An ARCHIVE_DIR inside $HOME never archives itself.
    case "$ARCHIVE_DIR" in
        "$HOME"/*)
            printf '%s\n' -o
            printf '%s\n' -path "./${ARCHIVE_DIR#"$HOME"/}"
            ;;
    esac
}

# Writes $HOME's entries under the excludes, NUL-separated and relative to $HOME, to $1.
# Sockets are left out, since tar can't hold them.
home_entries() {
    local args=()
    mapfile -t args < <(prune_args)
    (cd "$HOME" && find . -mindepth 1 -regextype posix-extended \
        \( "${args[@]:1}" \) -prune -o ! -type s -printf '%P\0') > "$1"
}

# Prints "path<TAB>count" for each restore-list path, in list order: how many entries of
# the listing on stdin are that path or under it. With -z the entries are NUL-separated.
# One pass, so a 250,000-entry listing is read once for all the paths.
path_counts() {
    local rs='\n'
    [[ ${1:-} != -z ]] || rs='\0'
    awk -v rs="$rs" -v pf=<(restore_paths) '
        BEGIN {
            while ((getline p < pf) > 0) { order[++n] = p; c[p] = 0 }
            RS = rs
        }
        {
            k = split($0, part, "/")
            if (part[k] == "") k--
            s = part[1]
            if (s in c) c[s]++
            for (i = 2; i <= k; i++) {
                s = s "/" part[i]
                if (s in c) c[s]++
            }
        }
        END { for (i = 1; i <= n; i++) print order[i] "\t" c[order[i]] }'
}

# Returns 0 when every argument is 0: the PIPESTATUS of a pipeline that must all succeed.
all_zero() {
    local rc
    for rc; do [[ $rc == 0 ]] || return 1; done
}

# Copies stdin to stdout, and writes to FILE ($1) what the command after it prints of the
# same bytes. It waits for that command, so FILE is whole when the pipeline ends.
side() {
    local out="$1" fifo pid rc=0
    shift
    fifo="$(mktemp -u -p "$TMP" fifo.XXXXXX)"
    mkfifo "$fifo"
    "$@" < "$fifo" > "$out" &
    pid=$!
    tee "$fifo" || rc=1
    wait "$pid" || rc=1
    return "$rc"
}

# Encrypts stdin to AGE_PUBKEY and splits it into ARCHIVE_DIR/<name>.tar.zst.age.NNN.
seal() {
    zstd -q -T0 | age -r "$AGE_PUBKEY" | split -b "$CHUNK_SIZE" -d -a 3 - "$ARCHIVE_DIR/$1.tar.zst.age."
}

refuse_running() {
    local name running=()
    for name in firefox firefox-bin syncthing claude; do
        if pgrep -u "$(id -u)" -x "$name" >/dev/null 2>&1; then
            running+=("$name")
        fi
    done
    if [[ ${#running[@]} -gt 0 ]]; then
        die "close these first, so the home holds still: ${running[*]}"
    fi
}

cmd_create() {
    refuse_running
    [[ -r "$EXCLUDE_LIST" && -r "$RESTORE_LIST" ]] || die "missing a list beside the script"
    mkdir -p "$ARCHIVE_DIR"
    rm -f "$ARCHIVE_DIR"/home.tar.zst.age.* "$ARCHIVE_DIR"/etc.tar.zst.age.* \
        "$ARCHIVE_DIR/$MANIFEST" "$ARCHIVE_DIR/$MANIFEST.age"
    scratch
    local entries="$TMP/entries"

    say "listing \$HOME under the excludes"
    home_entries "$entries"

    say "archiving \$HOME"
    set +e
    tar -C "$HOME" -c -f - -v --index-file="$TMP/home.list" --null --no-recursion -T "$entries" \
        | side "$TMP/home.sha" sha256sum | seal home
    local status=("${PIPESTATUS[@]}")
    set -e
    all_zero "${status[@]}" || die "the home tar failed (exit ${status[*]}); a file changed or vanished under it"

    say "archiving the saved networks and /etc drops"
    local etc=() p
    for p in "${ETC_PATHS[@]}"; do
        [[ -e "$ROOT/$p" ]] && etc+=("$p")
    done
    [[ ${#etc[@]} -gt 0 ]] || die "none of the /etc capture's paths exist under $ROOT"
    pick_sudo
    set +e
    "${SUDO[@]}" tar -C "$ROOT" -c -f - "${etc[@]}" \
        | side "$TMP/etc.sha" sha256sum | side "$TMP/etc.list" tar -t -f - | seal etc
    status=("${PIPESTATUS[@]}")
    set -e
    all_zero "${status[@]}" || die "the /etc tar failed (exit ${status[*]})"

    say "writing the manifest"
    local m="$ARCHIVE_DIR/$MANIFEST" f a
    {
        echo "home-archive manifest 1"
        printf 'date\t%s\n' "$(date +%F)"
        printf 'host\t%s\n' "$(hostname -s)"
        printf 'tar\thome\t%s\n' "$(cut -d' ' -f1 "$TMP/home.sha")"
        printf 'tar\tetc\t%s\n' "$(cut -d' ' -f1 "$TMP/etc.sha")"
        for a in home etc; do
            for f in "$ARCHIVE_DIR/$a".tar.zst.age.*; do
                printf 'chunk\t%s\t%s\t%s\t%s\n' "$a" "$(basename "$f")" "$(sha "$f")" "$(size "$f")"
            done
        done
        path_counts -z < "$entries" | sed 's/^/count\t/'
        sed 's/^/list\thome\t/' "$TMP/home.list"
        sed 's/^/list\tetc\t/' "$TMP/etc.list"
    } > "$m"
    age -r "$AGE_PUBKEY" -o "$m.age" "$m"
    echo "archive: $(m_total "$m") bytes in $(grep -c '^chunk' "$m") chunks under $ARCHIVE_DIR"
    echo "encrypted to $AGE_PUBKEY"
}

need_manifest() { [[ -r "$ARCHIVE_DIR/$MANIFEST" ]] || die "no $ARCHIVE_DIR/$MANIFEST; run create first"; }

# The files that leave the machine: every chunk the manifest names, then the encrypted manifest.
sent_files() {
    m_chunks "$ARCHIVE_DIR/$MANIFEST" | cut -f1
    echo "$MANIFEST.age"
}

# Loads the R2 credentials: the account, and the token from ~/.local/secrets when unset. A
# subshell reads the file, so only the token leaves it, and only wrangler's call names it
# (scripts/secrets/sync.sh does the same).
r2_env() {
    export CLOUDFLARE_ACCOUNT_ID="${CLOUDFLARE_ACCOUNT_ID:-120c269ad6d3dfbe6d63a0bb53758ca0}"
    R2_TOKEN="${CLOUDFLARE_API_TOKEN:-}"
    if [[ -z $R2_TOKEN && -r "$HOME/.local/secrets" ]]; then
        R2_TOKEN="$(
            set +eu
            # shellcheck source=/dev/null
            source "$HOME/.local/secrets" >/dev/null 2>&1
            printf '%s' "${CLOUDFLARE_API_TOKEN:-}"
        )"
    fi
}
# Each takes stdin from /dev/null, since they run inside loops that read a list on stdin.
wrangler() { CLOUDFLARE_API_TOKEN="$R2_TOKEN" npx -y wrangler "$@" < /dev/null; }
r2_put() { wrangler r2 object put --remote "$R2_BUCKET/$1" --file "$2"; }
r2_get() { wrangler r2 object get --remote "$R2_BUCKET/$1" --file "$2"; }

cmd_upload() {
    local host date f
    need_manifest
    host="$(hostname -s)"
    date="$(m_field "$ARCHIVE_DIR/$MANIFEST" date)"
    r2_env
    while IFS= read -r f; do
        say "upload $f"
        r2_put "$host/$date/$f" "$ARCHIVE_DIR/$f"
    done < <(sent_files)
    scratch
    printf '%s\n' "$date" > "$TMP/latest"
    r2_put "$host/latest" "$TMP/latest"
    echo "uploaded to $R2_BUCKET/$host/$date/, and $host/latest names $date"
}

cmd_copy() {
    local dir="${1:?copy needs a folder}" need=0 free f want bad=0 files=()
    need_manifest
    mapfile -t files < <(sent_files)
    mkdir -p "$dir"
    for f in "${files[@]}"; do
        need=$(( need + $(size "$ARCHIVE_DIR/$f") ))
    done
    free="$(avail "$dir")"
    (( free >= need )) || die "$dir has $free bytes free and the archive needs $need"
    for f in "${files[@]}"; do
        cp "$ARCHIVE_DIR/$f" "$dir/$f"
    done
    while IFS=$'\t' read -r f want _; do
        if [[ "$(sha "$dir/$f")" != "$want" ]]; then
            echo "home-archive: hash differs on the copy of $f" >&2
            bad=1
        fi
    done < <(m_chunks "$ARCHIVE_DIR/$MANIFEST"; printf '%s\t%s\n' "$MANIFEST.age" "$(sha "$ARCHIVE_DIR/$MANIFEST.age")")
    [[ $bad == 0 ]] || exit 1
    echo "copied ${#files[@]} files to $dir, each hash checked"
}

# Fills the key cache through ws-pass-key and checks it against AGE_PUBKEY. A key that
# doesn't match is shredded, and nothing is decrypted with it.
fetch_key() {
    AGE_KEY_CACHE="$(realpath -m -- "$AGE_KEY_CACHE")"
    case "$AGE_KEY_CACHE" in
        /dev/shm/*) ;;
        "${XDG_RUNTIME_DIR:-/nonexistent}"/*) ;;
        *) die "AGE_KEY_CACHE must sit under /dev/shm or \$XDG_RUNTIME_DIR, so the key stays off disk" ;;
    esac
    say "the age key, through Proton"
    WS_PASS_CALLER=home-archive.sh CACHE="$AGE_KEY_CACHE" "$WS_PASS_KEY"
    local pub
    pub="$(age-keygen -y "$AGE_KEY_CACHE" 2>/dev/null || true)"
    if [[ "$pub" != "$AGE_PUBKEY" ]]; then
        if [[ -f "$AGE_KEY_CACHE" && -O "$AGE_KEY_CACHE" && ! -L "$AGE_KEY_CACHE" ]]; then
            shred -u "$AGE_KEY_CACHE" 2>/dev/null || rm -f "$AGE_KEY_CACHE"
            die "the cached key's public half is not AGE_PUBKEY; shredded it, and nothing was decrypted"
        fi
        die "the cached key's public half is not AGE_PUBKEY, and nothing was decrypted"
    fi
}

# Sets SRC to the folder that holds the chunks and the encrypted manifest, downloading them
# from R2 into ARCHIVE_DIR when FROM is empty, and leaves the decrypted manifest at $TMP/m.
# Checks every chunk's hash; a chunk that fails stops the run before anything is decrypted.
open_archive() {
    local host="$1" from="$2" date f want got bytes free bad=0
    scratch
    if [[ -n "$from" ]]; then
        [[ -d "$from" ]] || die "no folder $from"
        SRC="$from"
    else
        SRC="$ARCHIVE_DIR"
        mkdir -p "$SRC"
        r2_env
        r2_get "$host/latest" "$TMP/latest" >/dev/null
        date="$(head -n1 "$TMP/latest" | tr -d '[:space:]')"
        [[ $date =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || die "$host/latest holds no date"
        say "reading $R2_BUCKET/$host/$date/"
        r2_get "$host/$date/$MANIFEST.age" "$SRC/$MANIFEST.age" >/dev/null
    fi
    [[ -r "$SRC/$MANIFEST.age" ]] || die "no $MANIFEST.age in $SRC"
    age -d -i "$AGE_KEY_CACHE" -o "$TMP/m" "$SRC/$MANIFEST.age" || die "the manifest doesn't decrypt"
    if [[ -z "$from" ]]; then
        bytes="$(m_total "$TMP/m")"
        free="$(avail "$SRC")"
        (( free >= 2 * bytes )) || die "$SRC has $free bytes free, under twice the archive's $bytes"
    fi
    # One hash per chunk on disk; from R2, a chunk absent or stale is fetched and hashed again.
    while IFS=$'\t' read -r f want _; do
        # A name from the manifest becomes a path, so only a chunk name passes.
        [[ $f =~ ^(home|etc)\.tar\.zst\.age\.[0-9]{3}$ ]] || die "the manifest names a chunk $f"
        got=""
        [[ ! -f "$SRC/$f" ]] || got="$(sha "$SRC/$f")"
        if [[ $got != "$want" && -z $from ]]; then
            say "download $f"
            r2_get "$host/$date/$f" "$SRC/$f" >/dev/null
            got="$(sha "$SRC/$f")"
        fi
        if [[ -z $got ]]; then
            echo "home-archive: missing chunk $f" >&2
            bad=1
        elif [[ $got != "$want" ]]; then
            echo "home-archive: chunk $f fails its hash" >&2
            bad=1
        fi
    done < <(m_chunks "$TMP/m")
    [[ $bad == 0 ]] || die "a chunk is missing or changed; nothing was decrypted"
    echo "every chunk's hash matches the manifest"
}

# Streams archive $1's chunks, decrypted and decompressed, to stdout.
unseal() {
    local f
    while IFS=$'\t' read -r f _; do
        cat "$SRC/$f"
    done < <(m_chunks "$TMP/m" "$1") | age -d -i "$AGE_KEY_CACHE" | zstd -q -d
}

parse_source() {
    HOST_ARG="$(hostname -s)"
    FROM_ARG=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --host) HOST_ARG="${2:?--host needs a name}"; shift 2 ;;
            --from) FROM_ARG="${2:?--from needs a folder}"; shift 2 ;;
            *) die "unknown argument: $1" ;;
        esac
    done
}

cmd_verify() {
    parse_source "$@"
    fetch_key
    open_archive "$HOST_ARG" "$FROM_ARG"
    local a bad=0
    for a in home etc; do
        say "decrypting the $a archive to a listing"
        set +e
        unseal "$a" | side "$TMP/$a.sum" sha256sum | tar -t -f - > "$TMP/$a.got"
        local status=("${PIPESTATUS[@]}")
        set -e
        if ! all_zero "${status[@]}"; then
            echo "home-archive: the $a archive doesn't decrypt or list" >&2
            bad=1
        fi
        if ! cmp -s "$TMP/$a.got" <(m_list "$TMP/m" "$a"); then
            echo "home-archive: the $a listing differs from the manifest" >&2
            bad=1
        fi
        if [[ "$(cut -d' ' -f1 "$TMP/$a.sum")" != "$(m_tarsum "$TMP/m" "$a")" ]]; then
            echo "home-archive: the $a tar's SHA-256 differs from the manifest" >&2
            bad=1
        fi
    done
    [[ $bad == 0 ]] || exit 1
    echo "verify: OK, $HOST_ARG's archive of $(m_field "$TMP/m" date) from ${FROM_ARG:-R2}"
}

cmd_check_list() {
    local m="$ARCHIVE_DIR/$MANIFEST" p n got bad=0
    local -A want=()
    need_manifest
    while IFS=$'\t' read -r p n; do
        want[$p]="$n"
    done < <(m_counts "$m")
    while IFS=$'\t' read -r p got; do
        if [[ $got == 0 ]]; then
            echo "missing from the manifest: $p"
            bad=1
        elif [[ $got != "${want[$p]:-}" ]]; then
            echo "count differs: $p (listing $got, find ${want[$p]:-none})"
            bad=1
        fi
    done < <(m_list "$m" home | path_counts)
    [[ $bad == 0 ]] || exit 1
    echo "check-list: OK, every restore-list entry is in the manifest with its find count"
}

# Refuses a restore that would write through a link: a parent of a listed path under $HOME
# that is a symlink points into some other tree, the repo's stow packages among them.
refuse_linked_parents() {
    local p d
    while IFS= read -r p; do
        d="$p"
        while [[ $d == */* ]]; do
            d="${d%/*}"
            [[ ! -L "$HOME/$d" ]] || die "$HOME/$d is a link; restore before setup, or replace it with a folder"
        done
    done < <(restore_paths)
}

cmd_restore() {
    parse_source "$@"
    local c
    for c in tar zstd age age-keygen sha256sum; do
        command -v "$c" >/dev/null || die "missing $c"
    done
    [[ -n "$FROM_ARG" ]] || command -v npx >/dev/null || die "missing npx, which reading R2 needs; or use --from"
    refuse_linked_parents
    fetch_key
    say "local secrets from the age store"
    CACHE="$AGE_KEY_CACHE" "$SECRETS_SYNC" --local
    open_archive "$HOST_ARG" "$FROM_ARG"

    say "extracting the restore list into \$HOME"
    local paths=() drops=() p n f
    mapfile -t paths < <(restore_paths)
    while IFS= read -r p; do
        drops+=(--exclude="$p")
    done < <(restore_drops)
    set +e
    unseal home | tar -C "$HOME" -x -p -f - --anchored --wildcards --no-wildcards-match-slash \
        "${drops[@]}" -- "${paths[@]}"
    local status=("${PIPESTATUS[@]}")
    set -e

    # A path came back when the archive holds it and it is on disk after the extract.
    local missing=() restored=()
    while IFS=$'\t' read -r p n; do
        if [[ $n -gt 0 && ( -e "$HOME/$p" || -L "$HOME/$p" ) ]]; then
            echo "restored: $p"
            restored+=("$HOME/$p")
        else
            missing+=("$p")
        fi
    done < <(m_list "$TMP/m" home | path_counts)

    # The networks unpack as this user into scratch, and only plain files directly under the
    # folder go into place as root's, mode 0600, so the archive sets no owner or mode in /etc.
    say "the saved networks"
    pick_sudo
    local nets="$TMP/etc-out" net_ok=1
    mkdir -p "$nets"
    set +e
    unseal etc | tar -C "$nets" -x -f - --no-same-owner --no-same-permissions "$NETWORKS"
    local etc_status=("${PIPESTATUS[@]}")
    set -e
    all_zero "${etc_status[@]}" || net_ok=0
    if [[ $net_ok == 1 ]]; then
        "${SUDO[@]}" install -d -m 700 "$ROOT/$NETWORKS" || net_ok=0
        while IFS= read -r -d '' f; do
            [[ $f == "$nets/$NETWORKS/"* && ${f##*/} != .* ]] || continue
            "${SUDO[@]}" install -m 600 "$f" "$ROOT/$NETWORKS/${f##*/}" || net_ok=0
        done < <(find -P "$nets" -mindepth 4 -maxdepth 4 -type f -print0)
    fi
    if [[ $net_ok == 1 ]]; then
        echo "restored: /$NETWORKS"
        restored+=("$ROOT/$NETWORKS")
        if [[ $ROOT == / ]] && command -v nmcli >/dev/null; then
            "${SUDO[@]}" nmcli connection reload || true
        fi
    else
        missing+=("/$NETWORKS")
    fi

    if command -v restorecon >/dev/null && [[ ${#restored[@]} -gt 0 ]]; then
        "${SUDO[@]}" restorecon -R -- "${restored[@]}" || echo "home-archive: restorecon failed" >&2
    fi

    if command -v git >/dev/null; then
        for p in "$HOME"/Projects/*/; do
            [[ -e "$p/.git" ]] && { git -C "$p" worktree prune || echo "home-archive: worktree prune failed in $p" >&2; }
        done
    fi

    local ok=1
    all_zero "${status[@]}" || { echo "home-archive: the home extract exited ${status[*]}" >&2; ok=0; }
    if [[ ${#missing[@]} -gt 0 ]]; then
        printf 'not restored: %s\n' "${missing[@]}" >&2
        ok=0
    fi
    [[ $ok == 1 ]] || exit 1
    echo "restore: OK, every listed path came back"
}

verb="${1:-}"
[[ $# -gt 0 ]] && shift
case "$verb" in
    create) cmd_create ;;
    upload) cmd_upload ;;
    copy) cmd_copy "$@" ;;
    verify) cmd_verify "$@" ;;
    check-list) cmd_check_list ;;
    restore) cmd_restore "$@" ;;
    *)
        echo "Usage: $0 {create|upload|copy DIR|verify|check-list|restore} [--host H] [--from DIR]" >&2
        exit 2
        ;;
esac
