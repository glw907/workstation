#!/usr/bin/env bash
set -euo pipefail
umask 077  # every temp and cache file is born private, no chmod race

# Workstation secrets sync — decrypts values.age and pushes secrets to local and Cloudflare targets.
#
# Fetches the age private key at most ONCE per login session through ws-pass-key (the host's
# Proton agent token) and caches it in tmpfs (same shared cache as secret-set.sh), then reuses
# it on later runs. The cache is wiped on
# reboot, when the `claude` shell function exits, or via secret-session-clear.sh.
#
# Usage:
#   sync.sh               # Sync local + all workers
#   sync.sh --local       # Local secrets only (no worker push)
#   sync.sh --worker NAME # Push to a single named worker
#   sync.sh --local PATH  # Local secrets only, written to PATH (a next argument not starting --)
#   sync.sh --values PATH # Decrypt PATH, not the main checkout's values.age
#   sync.sh --dry-run     # Show what would be pushed, no changes made
#   sync.sh --verify      # Diff targets vs registry; exits non-zero if mismatch
#
# Design notes:
#   - Private age key persists only in the password manager and the tmpfs session cache.
#   - Decrypted secrets written to /dev/shm (tmpfs, not persisted to disk).
#   - Trap ensures shred cleans up temp files even if script exits early.
#   - Use count=$((count + 1)) not ((count++)) — the latter aborts under set -e.

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SECRETS_FILE="${VALUES:-$DOTFILES_DIR/secrets/values.age}"
WS_PASS_KEY="${WS_PASS_KEY:-$DOTFILES_DIR/bin/.local/bin/ws-pass-key}"
LOCAL_SECRETS="${LOCAL_SECRETS:-$HOME/.local/secrets}"
# shellcheck source=scripts/secrets/local-line.sh
source "$DOTFILES_DIR/scripts/secrets/local-line.sh"

# wrangler reads CLOUDFLARE_API_TOKEN from its environment, and no shell exports it (bash/.bashrc
# never loads the secrets), so each npx wrangler call below names the token itself.
# local_cf_token prints the token from LOCAL_SECRETS. A subshell sources the file, so the %q
# quoting decodes byte-exact and no other name leaves it.
local_cf_token() {
    [[ -f "$LOCAL_SECRETS" ]] || return 0
    (
        set +eu
        # shellcheck source=/dev/null
        source "$LOCAL_SECRETS" >/dev/null 2>&1
        printf '%s' "${CLOUDFLARE_API_TOKEN:-}"
    )
}

CACHE="${CACHE:-/dev/shm/.age-key-$(id -u)}"      # session-cached age key (RAM, chmod 600; shared with secret-set.sh)
DECRYPTED_FILE="$(mktemp /dev/shm/secrets-XXXXXX)"

# Cleanup on any exit. The session cache deliberately survives, since secret-session-clear.sh owns its lifecycle.
OUT_FILE=""  # push_local's staging file; shredded by the same trap
trap 'shred -u "$DECRYPTED_FILE" "$OUT_FILE" 2>/dev/null || true' EXIT

# --- Worker routing table ---
# Maps worker name -> space-separated list of secrets to push
declare -A WORKER_SECRETS
# Per-site cairn MAGIC_LINK_SECRET/SESSION_SECRET are NOT managed here (worker-only,
# rotatable, set directly via `wrangler secret put`; they must differ per site for session
# isolation). The old 907-life worker left this table at the 907-rebuild retirement
# (2026-11-07); the rebuilt site's setup owns its own secrets.
# ecxc.ski's worker, renamed from "ecnordic" at the ECXC rebrand (Rename 4, 2026-06-08).
# The Waymark rebuild commits appId/installationId in cairn.config.ts (public identifiers),
# so only the App PRIVATE KEY is a worker secret here. GOOGLE_SA_KEY_B64 is
# the registration-roster Sheets writer (registry.md has the scope). ANTHROPIC_API_KEY
# powers the cairn editor's tidy copy-edit (site.config.yaml tidy.enabled). RESEND_API_KEY
# switches the site's dual-transport email layer to Resend (2026-07-14 cutover; the Resend
# account's verified domain is ecxc.ski).
WORKER_SECRETS["ecxc"]="GITHUB_APP_PRIVATE_KEY_B64 GOOGLE_SA_KEY_B64 ANTHROPIC_API_KEY RESEND_API_KEY"
# The ASC cairn site (dev.aksailingclub.org until the apex cutover). Its GitHub App and
# Stripe secrets live in the ASC per-project store; only the workstation-scoped Anthropic
# key routes from here (the cairn editor's tidy copy-edit, same as ecxc).
WORKER_SECRETS["asc-site"]="ANTHROPIC_API_KEY"

# --- Argument parsing ---
# A --values or --local path must be given once and hold no "..", so a rule that allows a
# worktree prefix cannot be steered to the main checkout's store.
flag_path() {
    if [[ "$2" == *..* ]]; then
        echo "Error: $1 path may not contain '..': $2" >&2
        exit 1
    fi
}
SAW_VALUES=""
SAW_LOCAL=""
MODE="all"
WORKER_TARGET=""
DRY_RUN=false
VERIFY=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --local)
            MODE="local"
            shift
            if [[ -n "${1:-}" && "$1" != --* ]]; then
                [[ -z "$SAW_LOCAL" ]] || { echo "Error: --local given twice (repeated flag refused)." >&2; exit 1; }
                SAW_LOCAL=1
                flag_path --local "$1"
                LOCAL_SECRETS="$1"
                shift
            fi
            ;;
        --values)
            if [[ -z "${2:-}" || "$2" == --* ]]; then
                echo "Error: --values requires a path argument." >&2
                exit 1
            fi
            [[ -z "$SAW_VALUES" ]] || { echo "Error: --values given twice (repeated flag refused)." >&2; exit 1; }
            SAW_VALUES=1
            flag_path --values "$2"
            SECRETS_FILE="$2"
            shift 2
            ;;
        --worker)
            if [[ -z "${2:-}" ]]; then
                echo "Error: --worker requires a worker name argument." >&2
                exit 1
            fi
            MODE="worker"
            WORKER_TARGET="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --verify)
            VERIFY=true
            shift
            ;;
        *)
            echo "Unknown option: $1" >&2
            echo "Usage: sync.sh [--local [PATH]] [--values PATH] [--worker NAME] [--dry-run] [--verify]" >&2
            exit 1
            ;;
    esac
done

# --- Verify mode: diff targets vs registry ---
if [[ "$VERIFY" == true ]]; then
    echo "=== Verify mode ==="
    FAILED=false

    # Check local secrets
    if [[ -f "$LOCAL_SECRETS" ]]; then
        echo "Local ($LOCAL_SECRETS): present"
        # List keys present in local secrets
        while IFS= read -r line; do
            [[ "$line" =~ $LOCAL_SECRET_RE ]] && echo "  ✓ ${BASH_REMATCH[2]}"
        done < "$LOCAL_SECRETS"
    else
        echo "Local ($LOCAL_SECRETS): MISSING" >&2
        FAILED=true
    fi

    echo ""

    # Check each worker, with the token from the local file: --verify never decrypts the store.
    CF_TOKEN="$(local_cf_token)"
    if [[ -z "$CF_TOKEN" ]]; then
        echo "CLOUDFLARE_API_TOKEN: not in $LOCAL_SECRETS, so no worker was checked" >&2
        FAILED=true
        WORKERS=()
    else
        WORKERS=("${!WORKER_SECRETS[@]}")
    fi
    for worker in "${WORKERS[@]}"; do
        echo "Worker: $worker"
        EXPECTED_KEYS="${WORKER_SECRETS[$worker]}"
        ACTUAL_KEYS=$(CLOUDFLARE_API_TOKEN="$CF_TOKEN" npx wrangler secret list --name "$worker" 2>/dev/null \
            | grep '"name"' | sed 's/.*"name": "\([^"]*\)".*/\1/' | sort)

        for key in $EXPECTED_KEYS; do
            if grep -q "^${key}$" <<< "$ACTUAL_KEYS"; then
                echo "  ✓ $key"
            else
                echo "  ✗ $key MISSING" >&2
                FAILED=true
            fi
        done

        # Report extra keys (present on worker but not in registry)
        for actual_key in $ACTUAL_KEYS; do
            if ! grep -qw "$actual_key" <<< "$EXPECTED_KEYS"; then
                echo "  ~ $actual_key (extra — not managed by this registry)"
            fi
        done
    done

    if [[ "$FAILED" == true ]]; then
        echo ""
        echo "Verification FAILED — run sync.sh to push missing secrets." >&2
        exit 1
    else
        echo ""
        echo "Verification PASSED"
        exit 0
    fi
fi

# --- Serialize with secret-set.sh: one writer at a time across every store ---
exec 9>"${XDG_RUNTIME_DIR:-/dev/shm}/secret-store.lock"
flock 9

# --- Decrypt ---
# Fetch the age key only on a cache miss. ws-pass-key reads the host's Proton agent token from the
# keyring.
if [[ ! -s "$CACHE" ]]; then
    echo "Fetching age private key..."
    WS_PASS_CALLER=sync.sh CACHE="$CACHE" "$WS_PASS_KEY" \
        || { echo "Error: Could not fetch the age key. Is the agent token valid (ws-pass-key --status)?" >&2; exit 1; }
else
    echo "Using session-cached age key."
fi

echo "Decrypting secrets..."
age --decrypt -i "$CACHE" "$SECRETS_FILE" > "$DECRYPTED_FILE" \
    || { echo "Error: decrypt failed (stale cached key? run secret-session-clear.sh)." >&2; exit 1; }
chmod 600 "$DECRYPTED_FILE"

# Helper: get a value from the decrypted file
get_secret() {
    local key="$1"
    grep "^${key}=" "$DECRYPTED_FILE" | head -1 | cut -d'=' -f2-
}

# --- Push local secrets ---
push_local() {
    echo ""
    echo "=== Pushing to $LOCAL_SECRETS ==="
    mkdir -p "$(dirname "$LOCAL_SECRETS")"

    if [[ "$DRY_RUN" == true ]]; then
        echo "[dry-run] Would write local secrets:"
    fi

    # Build the output in a temp file to avoid subshell counting issues
    local out_file
    out_file="$(mktemp /dev/shm/local-secrets-out-XXXXXX)"
    OUT_FILE="$out_file"
    count=0

    {
        echo "# Workstation secrets — generated by ~/.dotfiles/scripts/secrets/sync.sh"
        echo "# DO NOT EDIT — re-run sync.sh to update"
        echo ""
    } > "$out_file"

    while IFS='=' read -r key value; do
        # Skip blank lines and comments
        [[ -z "$key" || "$key" =~ ^# ]] && continue
        if [[ "$DRY_RUN" == true ]]; then
            echo "[dry-run]   $key=***"
        else
            local_secret_line "$key" "$value" >> "$out_file"
        fi
        count=$((count + 1))
    done < "$DECRYPTED_FILE"

    if [[ "$DRY_RUN" == false ]]; then
        cp "$out_file" "$LOCAL_SECRETS"
        chmod 600 "$LOCAL_SECRETS"
        shred -u "$out_file" 2>/dev/null || rm -f "$out_file"
    fi

    echo "  $count secrets pushed to local"
}

# --- Push worker secrets ---
push_worker() {
    local worker="$1"
    local keys="${WORKER_SECRETS[$worker]:-}"

    if [[ -z "$keys" ]]; then
        echo "Error: Worker '$worker' not found in routing table." >&2
        exit 1
    fi

    # The token comes from the decrypted store, never the caller's environment.
    local cf_token
    cf_token="$(get_secret CLOUDFLARE_API_TOKEN || true)"
    if [[ -z "$cf_token" && "$DRY_RUN" == false ]]; then
        echo "Error: CLOUDFLARE_API_TOKEN is not in values.age; wrangler can't push." >&2
        exit 1
    fi

    echo ""
    echo "=== Pushing to worker: $worker ==="
    count=0
    for key in $keys; do
        value=$(get_secret "$key")
        if [[ -z "$value" ]]; then
            echo "  Warning: $key not found in values.age — skipping" >&2
            continue
        fi
        if [[ "$DRY_RUN" == true ]]; then
            echo "[dry-run]   $key=*** → $worker"
        else
            CLOUDFLARE_API_TOKEN="$cf_token" npx wrangler secret put "$key" --name "$worker" > /dev/null 9>&- <<< "$value"
            echo "  ✓ $key"
        fi
        count=$((count + 1))
    done
    echo "  $count secrets pushed to $worker"
}

# --- Execute based on mode ---
case "$MODE" in
    local)
        push_local
        ;;
    worker)
        push_worker "$WORKER_TARGET"
        ;;
    all)
        push_local
        for worker in "${!WORKER_SECRETS[@]}"; do
            push_worker "$worker"
        done
        ;;
esac

echo ""
if [[ "$DRY_RUN" == true ]]; then
    echo "Dry run complete. No changes made."
else
    echo "Sync complete."
fi
