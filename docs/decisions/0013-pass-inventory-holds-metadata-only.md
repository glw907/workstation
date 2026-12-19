# The Proton Pass inventory holds metadata only

## Status

Accepted

## Context

The Proton Pass cleanup needs every item's vault, folder, title, type, sign-in name, and custom fields, and
`item list` lacks the sign-in name. Each `claude-pass` call is a sign-in, and Proton throttles after about
four. The inventory is also the first bulk read of the four personal vaults, and a list of every account Geoff
holds is a privacy risk.

## Decision

Options: (1) view items one at a time as the review needs them; (2) export the vaults; (3) a metadata
inventory in one session. Option 1 is the plainest but costs a sign-in per item and meets the throttle. Option
2 puts every password in a file. We pick 3, from the approved spec `docs/specs/2026-12-17-proton-pass-cleanup-design.md`.

`claude-pass inventory` signs in once and passes each `item view` through one `jq` allowlist. It writes one
JSON line per active item to `~/.local/state/credential-hygiene/inventory.jsonl`, mode 600 in a folder of mode
700, on the host that runs it. Note text and field values are never written, and a written string that holds
one of the item's own secrets is blanked. Five gaps stay open. A type-specific secret, such as a card number,
is not compared. Text field and note values are not treated as secrets, so a title that repeats one is
written. Each item is compared only against its own secrets, so another item's title, or a folder name its
neighbors share, can still hold one. A fragment under six characters is not matched. pass-cli's error output
stays in the session folder until the command exits. The full JSON
never reaches a file. The file never enters a repo or an artifact. A session that reads it prints no
line whole, only the columns its step needs.

## Consequences

Holding the file costs one private file, deleted after the cleanup. Undoing the decision is `rm`. The fixture
test in `tests/claude-pass.test.sh`, with sentinel values in a password, a TOTP URI, a note, and a hidden
field, shows the allowlist strips them.
