# proton-pass-cli 2.8.0 to 2.8.1: upgrade survey

Date: 2026-12-15. Host: pavilion. Formula: `proton-pass-cli` in homebrew/core, held with `brew pin`.

This is the `standards:dependency-upgrade` record for one Homebrew bump. It follows the 2.7.1 survey
(`2026-11-17-proton-pass-cli-2.7.1-survey.md`). The 2.7.1 to 2.8.0 bump has no survey in this repo.

## Before and after

| Formula | Before | After | Pinned |
|---|---|---|---|
| `proton-pass-cli` | 2.8.0 | 2.8.1 | yes, before and after |
| `libxml2` | 2.15.4 | 2.15.4 (current) | yes |

`thinkpad-x1` was not upgraded from this session. Its `check-drift` pinned-formula leg reports it there.

## What changed in the range

Upstream released 2.8.1 on 2026-12-04. This reads `CHANGELOG.md` and the `2.8.0...2.8.1` comparison
(<https://github.com/protonpass/pass-cli/compare/2.8.0...2.8.1>, 13 commits, 47 files).

- Personal-access-token sessions can now read items inside a folder.
- The network dependency moves to muon 7, with better support for concurrent sessions. The session store is
  rewritten around a cross-process session lock (`pass/src/auth/muon_store.rs`).
- The SDK gains item pin and unpin. The item model gains a `pinned` field; the JSON item summary does not show it.
- The SSH agent exits and clears its keys when its session expires.

No release in the range is marked as a security fix.

## Against this repo's call sites

`claude-pass` and `ws-pass-key` sign in through the rewritten session store, so the verification below exercises
both. No script here uses folders, item pins, or the SSH agent. The JSON item summary keeps the 2.7.1 keys, so
`pass-count` is unaffected.

## Rulings

| Item | Ruling |
|---|---|
| Concurrent-session support in muon 7 | Noted for backlog #126 (session reuse); nothing taken now. |
| A pin holds security releases as long as any other | Raised by Geoff (2026-12-15). Open: the pin is unchanged, and the pinned-formula leg still checks versions only. |

## Verification on pavilion, on 2.8.1

| Check | Result |
|---|---|
| `brew list --versions --pinned` | `proton-pass-cli 2.8.1`, `libxml2 2.15.4` |
| `ws-pass-key --status` | `path=proton`, exit 0 |
| `check-drift --proton-only` (signs in as both agents and lists their shares) | clean, exit 0 |
| `claude-pass item list --vault-name Infrastructure --output json` | parses; 72 items, keys unchanged |
| `check-drift --pins-only` | `pinned formulae current: libxml2 proton-pass-cli` |
