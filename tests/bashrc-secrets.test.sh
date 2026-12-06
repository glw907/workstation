#!/usr/bin/env bash
# bashrc-secrets.test.sh: loads no secret. An interactive shell on the repo's bash/.bashrc, with a
# temp HOME whose .local/secrets exports two fixture names, holds neither name. A second probe
# shows the rcfile ran (the claude function is defined), so a shell that skipped it can't pass.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
fail=0
t="$(mktemp -d)"
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/.local"
printf 'export FIXTURE_A=a\nexport FIXTURE_B=b\n' > "$t/.local/secrets"

shell() {
  env -i HOME="$t" SSH_AUTH_SOCK=/dev/null TERM=dumb PATH=/usr/bin:/bin \
    bash --rcfile "${RCFILE:-bash/.bashrc}" -i -c "$1" 2>/dev/null
}

out=$(shell 'env | grep -c ^FIXTURE_; type -t claude')
got=$(sed -n 1p <<< "$out")
ran=$(sed -n 2p <<< "$out")
[ "$got" = "0" ] || { echo "FAIL: loads no secret: the shell holds $got fixture names, want 0"; fail=1; }
[ "$ran" = "function" ] || { echo "FAIL: the rcfile didn't run (type -t claude printed '$ran')"; fail=1; }

[ "$fail" = 0 ] && echo "bashrc-secrets: loads no secret: ok"
exit "$fail"
