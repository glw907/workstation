#!/usr/bin/env bash
# dakota-idiom.test.sh: prove the setup steps the Dakota move adds to bluefin/bootstrap.sh (the
# Claude Code project links, the term-headless box, and Syncthing's hold) and kitty-headless-shot's
# support-end warning. Every command they run is a stub that writes one line to a log, on a PATH
# that holds only the stubs and the core tools. The steps run from a copy of bluefin/ on a fixture
# home, so nothing in the repo or the real home is written.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
fail=0
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT

assert_has() {  # assert_has <output> <fragment> <label>
  case "$1" in *"$2"*) ;; *) echo "FAIL: $3: no '$2' in: $1"; fail=1 ;; esac
}
assert_lacks() {  # assert_lacks <output> <fragment> <label>
  case "$1" in *"$2"*) echo "FAIL: $3: found '$2' in: $1"; fail=1 ;; esac
}
assert_eq() {  # assert_eq <got> <want> <label>
  if [[ "$1" != "$2" ]]; then
    echo "FAIL: $3:"
    diff <(printf '%s\n' "$2") <(printf '%s\n' "$1") | sed 's/^/  /'
    fail=1
  fi
}

# A copy of the repo's bluefin/, with a stub kitty-headless-shot where setup calls it by path.
dot="$root/dot"
mkdir -p "$dot/bin/.local/bin"
cp -R bluefin "$dot/bluefin"
printf '#!/bin/sh\necho "kitty-headless-shot $*" >> "$STUB_LOG"\n' > "$dot/bin/.local/bin/kitty-headless-shot"
chmod +x "$dot/bin/.local/bin/kitty-headless-shot"
BOOT="$dot/bluefin/bootstrap.sh"
SHOT="$PWD/bin/.local/bin/kitty-headless-shot"

core="$root/core"
mkdir -p "$core"
for tool in bash sh env grep sed awk cat mkdir ln rm mv dirname basename find readlink sort tr \
    head tail mktemp date diff chmod wc; do
  ln -s "$(command -v "$tool")" "$core/$tool"
done

# distrobox lists STUB_BOXES, and its `cat /etc/os-release` prints SUPPORT_END only when
# STUB_SUPPORT_END is set. Every other call logs and succeeds.
stubs="$root/stubs"
mkdir -p "$stubs"
printf '#!/bin/sh\necho "brew $*" >> "$STUB_LOG"\n' > "$stubs/brew"
cat > "$stubs/distrobox" <<'STUB'
#!/bin/sh
echo "distrobox $*" >> "$STUB_LOG"
case "$1" in
  list) printf 'ID | NAME | STATUS | IMAGE\n'
        for b in ${STUB_BOXES:-}; do printf 'abc | %s | Up | fedora-toolbox:45\n' "$b"; done ;;
  enter) case "$*" in *"cat /etc/os-release"*)
           printf 'NAME="Fedora Linux"\nVERSION_ID=45\n'
           [ -n "${STUB_SUPPORT_END:-}" ] && printf 'SUPPORT_END=%s\n' "$STUB_SUPPORT_END" ;;
         esac ;;
esac
exit 0
STUB
chmod +x "$stubs"/*
# rpm-ostree on PATH marks a Classic host.
classic="$root/classic"
mkdir -p "$classic"
printf '#!/bin/sh\nexit 0\n' > "$classic/rpm-ostree"
chmod +x "$classic/rpm-ostree"

# step FUNCTION [VAR=value...]: sources the copy of bootstrap.sh and runs one step with the stubs.
# Prints its output and leaves the stub log in $root/log.
step() {
  local fn="$1"; shift
  : > "$root/log"
  env -i HOME="$root/home" USER=u PATH="$stubs:$core" STUB_LOG="$root/log" "$@" \
    bash -c 'source "$1" && "$2"' _ "$BOOT" "$fn" 2>&1
}
log() { cat "$root/log"; }

# The project links. HOME needn't exist: the step reads only CLAUDE_CONFIG_DIR's projects.
projects="$root/claude/projects"
fixture() {
  rm -rf "${root:?}/claude"
  mkdir -p "$projects"/{-var-home-u,-var-home-u-a,-var-home-u2,-home-u,-var-home-v}
}
listing() { (cd "$projects" && find . -mindepth 1 -maxdepth 1 -printf '%f %y %l\n' | sort); }
fixture
out=$(step setup_claude_project_links HOME=/home/u CLAUDE_CONFIG_DIR="$root/claude")
assert_eq "$(readlink -- "$projects/-home-u-a")" "-var-home-u-a" "-home-u-a points at -var-home-u-a"
assert_eq "$(find "$projects/-home-u" -maxdepth 0 -type d)" "$projects/-home-u" "a real -home-u stays a folder"
assert_has "$out" "left in place: -home-u" "the step names the entry it left"
assert_eq "$(listing | grep ' l ')" "-home-u-a l -var-home-u-a" "the one link made is -home-u-a"
before=$(listing)
out=$(step setup_claude_project_links HOME=/home/u CLAUDE_CONFIG_DIR="$root/claude")
assert_eq "$(listing)" "$before" "a second run changes nothing"
assert_lacks "$out" "linked" "a second run links nothing"
fixture
before=$(listing)
step setup_claude_project_links HOME=/var/home/u CLAUDE_CONFIG_DIR="$root/claude" > /dev/null
assert_eq "$(listing)" "$before" "a home under /var/home gets no link"

# The step list: the two Dakota steps come before setup_syncthing, and only without rpm-ostree.
steps() {
  env -i HOME="$root/home" USER=u PATH="$stubs:$core" STUB_LOG="$root/log" "$@" \
    bash "$BOOT" setup --steps
}
dakota_steps=$(steps BOOTSTRAP_NO_RPM_OSTREE=1)
line_of() { grep -n -x "$1" <<< "$dakota_steps" | cut -d: -f1; }
for s in setup_claude_project_links setup_term_headless; do
  n=$(line_of "$s")
  if [[ -z "$n" || "$n" -ge "$(line_of setup_syncthing)" ]]; then
    echo "FAIL: Dakota steps list $s ahead of setup_syncthing: $dakota_steps"
    fail=1
  fi
done
classic_steps=$(steps PATH="$classic:$stubs:$core")
assert_has "$classic_steps" "setup_syncthing" "Classic steps still end on syncthing"
assert_lacks "$classic_steps" "setup_claude_project_links" "Classic steps lack the project links"
assert_lacks "$classic_steps" "setup_term_headless" "Classic steps lack the capture box"

# The capture box is made only when distrobox lists none.
step setup_term_headless > /dev/null
assert_has "$(log)" "kitty-headless-shot setup" "no box: setup makes it"
step setup_term_headless STUB_BOXES="other term-headless" > /dev/null
assert_lacks "$(log)" "kitty-headless-shot" "a box: setup leaves it"

# Syncthing's hold.
out=$(step setup_syncthing BOOTSTRAP_HOLD_SYNCTHING=1)
assert_lacks "$(log)" "services start" "held: brew starts nothing"
assert_has "$out" "BOOTSTRAP_HOLD_SYNCTHING" "held: a note says why"
step setup_syncthing > /dev/null
assert_has "$(log)" "brew services start syncthing" "not held: syncthing starts"

# A capture warns once when the box's Fedora is past SUPPORT_END, and not otherwise.
capture_warnings() {
  : > "$root/log"
  env -i HOME="$root/home" PATH="$stubs:$core" STUB_LOG="$root/log" STUB_BOXES=term-headless "$@" \
    bash "$SHOT" -o "$root/shots" -c 'echo hi' shot:t 2>&1 > /dev/null | grep -c 'warning'
}
assert_eq "$(capture_warnings STUB_SUPPORT_END=2020-01-01)" 1 "a past SUPPORT_END warns once"
assert_eq "$(capture_warnings STUB_SUPPORT_END=2999-01-01)" 0 "a later SUPPORT_END is quiet"
assert_eq "$(capture_warnings)" 0 "no SUPPORT_END line is quiet"
assert_has "$(log)" "distrobox enter term-headless -- bash" "the capture still runs"

if [[ $fail -eq 0 ]]; then
  echo "dakota-idiom: OK"
fi
exit "$fail"
