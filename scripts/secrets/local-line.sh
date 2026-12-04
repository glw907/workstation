# local-line.sh: the one place that formats a line of ~/.local/secrets. sync.sh and
# secret-set.sh source it, so the two writers can't disagree.
#
# A key in UNEXPORTED_KEYS is written as a plain assignment. A shell that sources the file holds
# it, and a script that sources the file reads it, but no program the shell starts inherits it.
# ANTHROPIC_API_KEY is there because Claude Code bills an exported key ahead of the claude.ai
# login, and `claude -p` uses it with no prompt
# (https://code.claude.com/docs/en/authentication, https://code.claude.com/docs/en/env-vars).
# Geoff, 2026-12-04: never bill the API unless he asks for it. A script that means to call the
# API sources the file and exports the key itself, as cleanroom hands it to a clean room.

UNEXPORTED_KEYS="ANTHROPIC_API_KEY"

# local_secret_line NAME VALUE prints NAME's line. %q makes the value one shell word, byte-exact
# when the file is sourced.
local_secret_line() {
    local key="$1" value="$2" k
    for k in $UNEXPORTED_KEYS; do
        if [[ "$key" == "$k" ]]; then
            printf '%s=%q\n' "$key" "$value"
            return
        fi
    done
    printf 'export %s=%q\n' "$key" "$value"
}

# LOCAL_SECRET_RE matches one assignment line, exported or not; BASH_REMATCH[2] is the name.
LOCAL_SECRET_RE='^(export )?([A-Z][A-Z0-9_]*)='
