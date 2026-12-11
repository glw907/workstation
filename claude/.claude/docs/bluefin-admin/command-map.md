# Command map

- `ujust update` — updates system image, Flatpaks, and Homebrew together. The normal
  update path; prefer it over invoking `rpm-ostree upgrade`, `flatpak update`, and
  `brew upgrade` separately.
- `workstation-update` — updates every tier a user can reach without sudo: Homebrew, Flatpaks,
  Claude Code plugins, mise, uv tools, kitty, and the Android SDK. System Flatpaks update only
  from an active login session; before login they stay with uupd. `workstation-sync` runs it daily,
  and `update-cadence.md` "Updating on request" gives the full sequence.
- `ujust rebase-helper` — switch streams (`gts`/`stable`/`latest`) or roll back to a
  specific date-tagged build. Use this for rollback, not a manual `bootc` invocation,
  unless you need something the helper doesn't expose.
- `ujust dx-group` — adds the user to developer groups (docker, libvirt, etc.). Needed
  on `stable`; not needed on `gts`, which ships them by default. Run once after a
  fresh install if group-gated tools (docker without sudo, for example) fail.
- `ujust devmode` — developer-mode toggle; consult `ujust --list` for what it changes
  before relying on it for anything specific.
- `ujust enroll-secure-boot-key` — re-enroll the MOK if Secure Boot state needs
  repair after a kernel or driver change.
- `bootc status` / `bootc switch` — inspect and change the underlying ostree image
  directly. Both `bootc` and `rpm-ostree` are live in 2026 and community docs mix
  them; `bootc` is the newer, more direct tool, `rpm-ostree` remains standard for
  layering packages (`rpm-ostree install <pkg>`). Use `rpm-ostree install` for
  layering, `bootc status` for a quick "what image am I on" check, and the `ujust`
  wrappers for anything that has one.

No shell loads `~/.local/secrets`, so a token (a Cloudflare token, for example) comes back
empty unless the command sources the file in the same call:
`source ~/.local/secrets && command`. Working directory persists between Bash tool calls;
sourced files and exported variables do not.

The Bash tool runs each command through a wrapper shell (`bash -c ... eval`) whose argv carries
the command text, so `pgrep -f PATTERN` matches that wrapper whenever PATTERN appears in the
command itself and reports a phantom process. Build the pattern so its literal text never
appears: a bracket class (`pgrep -f 'chromium_headless_shel[l]'`), two variables joined at run
time (`a=theme; b=-identity; pgrep -f "$a$b"`), or `pgrep -x` on the binary name. Treat a lone
`pgrep` hit that is the query itself as no match.

To stop a process, find its PID and run `claude-kill <pid>` as its own Bash call. It stops a
process this session started, or a process tree over 8 GB in this terminal tab, and refuses a
Claude process or a gate's. `claude-deny-guard` denies `kill`, `pkill`, and `killall` with that
advice. A `pkill -f` once killed the shell that issued it (exit 144, 2026-09-15).
