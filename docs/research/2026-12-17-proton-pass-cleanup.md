# Research: Proton Pass cleanup

Evidence for `docs/specs/2026-12-17-proton-pass-cleanup-design.md`, gathered on thinkpad-x1 on 2026-12-17. No
title, username, address, or note from Proton Pass appears here: counts and key paths only. The probe output sat
in `~/.local/state/credential-hygiene/` (mode 700, created for this work) and was deleted after the counts below
were taken.

## Probes

### `claude-pass item list` on `Test accounts`

`claude-pass item list --vault-name "Test accounts" --output json`, 21:20:58 to 21:21:07, exit 0, about 9 seconds.

Key paths: `folders`, `items.[].create_time`, `items.[].flags`, `items.[].id`, `items.[].item_type`,
`items.[].last_use_time`, `items.[].modify_time`, `items.[].share_id`, `items.[].state`, `items.[].title`,
`items.[].vault_id`.

- The type key is `item_type`. Counts: alias 1, login 4, note 1.
- `state` takes `Active` and `Trashed`, so a listing includes trashed items and the inventory filters on state.
- `folders` is an empty array in this vault. How an item names its folder is not probed (see the spec's
  assumptions).

### `claude-pass item view` on one active login in `Test accounts`

`claude-pass item view --vault-name "Test accounts" --item-id=<id> --output json`, 21:23:46 to 21:23:54, exit 0.

Key paths:

```text
attachments
item.content.content.Login.autofill_urls.[].mode
item.content.content.Login.autofill_urls.[].url
item.content.content.Login.email
item.content.content.Login.passkeys
item.content.content.Login.password
item.content.content.Login.totp_uri
item.content.content.Login.urls.[]
item.content.content.Login.username
item.content.custom_icon
item.content.extra_fields
item.content.item_uuid
item.content.note
item.content.platform_specific
item.content.title
item.create_time
item.flags
item.id
item.last_use_time
item.modify_time
item.pinned
item.share_id
item.state
item.vault_id
```

`passkeys`, `extra_fields`, `attachments`, and `urls` are arrays; `totp_uri` and `note` are strings;
`create_time` is an ISO 8601 string. `extra_fields` was empty on this item, so its element keys are not probed.
The view carries no folder key. Two sign-ins were used of the three the brief allowed; the third was not spent.

### Fastmail JMAP session

`( source ~/.local/secrets && curl -s -H "Authorization: Bearer $FASTMAIL_API_TOKEN" https://api.fastmail.com/jmap/session ) | jq '.capabilities|keys'`
printed five keys: `https://www.fastmail.com/dev/maskedemail`, `urn:ietf:params:jmap:contacts`,
`urn:ietf:params:jmap:core`, `urn:ietf:params:jmap:mail`, `urn:ietf:params:jmap:submission`.
`primaryAccounts` has a `maskedemail` key, and one of the token's two accounts lists the capability. So
`FASTMAIL_API_TOKEN` can read masks. `MaskedEmail/get` was not called.

### `claude-pass inventory` today

`claude-pass inventory` prints `claude-pass: subcommand 'inventory' is not allowed (allowed: find item vault
folder share password totp info user)` and exits 1, before any token is read. `grep -c inventory
bin/.local/bin/claude-pass` prints `0`.

### Shape probe for `inventory` (task 1)

Four sign-ins on 2026-12-18, 16:43 to 16:51, each exit 0 with no stderr line, ran `item list` and `item view
--output json` and kept key paths and counts only. The probe files sat in the private folder and were deleted;
the folder was empty after.

- `Test accounts` lists alias 1, login 4, and note 1. Two logins and the note are `Trashed`. `folders` is empty
  there, and `flags` holds only `AliasDisabled`.
- `Projects` lists 12 items in three folders. Each folder is `{folder_id, folder_name, parent_id}` with no
  nesting, and every item carries a string `folder_id`, so the inventory keeps its folder column. A view carries
  `item.folder_id` when the item sits in a folder.
- An alias view holds its address at `item.alias_email`, and `item.content.content.Alias` is null.
- A note view has `item.content.content.Note` null and its text at `item.content.note`.
- No probed item had a custom field. pass-cli's source (`protonpass/pass-cli`, read with `gh api`) gives each
  element of `item.content.extra_fields` as `{name, content}`, where `content` holds one key: `Text`, `Hidden`,
  `Totp`, or `Timestamp`. The inventory copies `name` and that key, never the value.

## Move probe

Task 1, 2026-12-18. The first live inventory (sign-in 5, 16:56 to 17:11, exit 0) printed nine vault lines and
`total 223 142`. Sign-in 6 at 17:19 ran `claude-pass item move --from-vault-name "Test accounts" --item-id=<id>
--to-vault-name Private` on one active login. pass-cli exited 1 with `Error moving item`, caused by `Could not
perform operation. Reason: NotExists`, Proton's API code 2501, which pass-cli passes through from the server
(`pass-cli/src/commands/item/move.rs`, `pass/src/item/move.rs`, `pass/src/error.rs`). Sign-in 7 at 17:21 tried
the vault's other active login and failed the same way, so the probe step ended there, as the spec's refusal rule
says. Neither login was moved, and no listing of `Private` was taken. Sign-in 8, 17:23 to 17:38, ran the inventory
again: `Test accounts` still holds 3 active and 3 trashed, `Private` 79 and 121, and both logins keep their ids
in `Test accounts`. `Projects` went from 11 active items to 12 between the runs, a change from outside this task.

A retry on 2026-12-18 at 20:08 ruled out the vault-name lookup. `claude-pass share list` showed the agent as
`Editor` on all nine vaults, each a whole-vault share. `claude-pass item move --from-share-id <Test accounts>
--item-id <id> --to-share-id <Private>` failed the same way, with `NotExists`. The agent has moved items only
inside one vault: on 2026-11-07, pass C moved 11 items into `Projects` folders with `--to-folder-id`. The
November moves between vaults ran as scripts under Geoff's own login. So the cleanup's moves stay with
`pass-sitting`, and the before-and-after inventories around Geoff's first apply measure `create_time` and the new
ids in place of this probe.

- id: not measured. The agent's move was refused, so pass-cli printed no new id. Its docs still say a
  cross-vault move gives a new id.
- create_time: not measured, for the same reason. Whether a move keeps `create_time` stays unproven.
- passkey count: not measured. Both active logins in `Test accounts` hold 0 passkeys, so this vault can't show
  a passkey surviving a move even once moves work.

## Vendor docs and source

- pass-cli `settings` (<https://protonpass.github.io/pass-cli/commands/settings/>): `settings set default-vault
  (--vault-name | --share-id)` sets "The default vault used for item operations when not explicitly specified",
  within "persistent preferences for the CLI that apply across all commands", the command-line tool. The page never mentions the apps
  or the extension, so it can't pin the apps' default.
- pass-cli `item move` (<https://protonpass.github.io/pass-cli/commands/item/#move>): "Cross-vault moves create
  the item in the destination vault and remove it from the source vault." "Item IDs are scoped to a vault, so
  the moved item gets a new ID." The page says nothing of history, passkeys, or `create_time`.
- ProtonMail/WebClients, read with `gh api` on 2026-12-17:
  - `packages/pass/store/selectors/vaults.ts:46-55`, `selectMostRecentVaultShareID`: among the writable
    vaults the user owns, the vault of the first item after `.sort(sortOn('createTime'))`, else the default vault.
  - `packages/pass/utils/fp/sort.ts:5-6`: `sortOn(key, order: SortOrder = 'DESC')`, so the newest item wins.
  - `packages/pass/lib/items/item.requests.ts:167-191`: a move to another vault re-encrypts the item keys and
    calls `PUT pass/v1/share/{shareId}/item/share`, then parses the returned revisions under the target share.
  - The extension's `worker/services/vaults.ts` and `components/Item/Containers/ItemNew.tsx` use the same
    selector (code search hits).
- Proton's export and import pages (proton.me/support/pass-export, pass-import) are silent on passkeys,
  attachments, history, duplicates, and shared vaults (from the brief; not re-read).

## Searches

| Search | Hits | Disposition |
| --- | --- | --- |
| `git grep -l -E 'pass://\|item-title\|--item-id\|--vault-name\|Cathy & Geoff\|Test accounts\|Age key\|Proton recovery'` in `~/.dotfiles` | 50 files | 40 under `bin/`, `scripts/`, `bluefin/`, `secrets/`, skills, `tests/`; the rest are docs and history, dismissed |
| same, household-it | 3 files | `scripts/tech-mailbox-setup.sh` and its test (pinned item), `docs/reference/decisions.md` (vault names only) |
| same, initiatives | 18 files | historical plans; the November decisions file is amended by an owner step |
| `grep -c inventory bin/.local/bin/claude-pass` | 0 | the task adds the verb |
| `grep -n 'claude-pass' claude/.claude/settings.json` | 18 allow rules, lines 63 to 80 | none for `find` or `inventory`; task 1 adds both |
| `sed -n 379p claude/.claude/settings.json` | 1 line | names five vaults as the agent's (Infrastructure, Projects, ASC, Test accounts, Age key); the agent reaches nine since 2026-12-16, and task 1 corrects it |
| `grep -c -E '(^\| \|`)inventory' claude/.claude/docs/bluefin-admin/secrets.md` | 0 | the one `inventory` on line 85 is `cloudflare-estate-inventory.md` |
| `git grep -n -E 'find item vault folder\|Verbs: find'` | 2 files | `claude-pass:72` and the skill's verb list; `claude/.claude/docs/bluefin-admin/secrets.md:13-14` lists the verbs in other words, without `find`, and task 1 updates it |

Hits that key on an item, which a rename or move would break:

- `bin/.local/bin/ws-pass-key:30` and `:107`: vault `Age key` and one title. Checklist step 2 keeps it in place.
- `bin/.local/bin/secret-receive`: takes a `pass://` reference from its caller, so nothing is stored.
- `bluefin/DAKOTA-MOVE.md:61`: names one item by vault and title.
- `secrets/registry.md`: items named by title at lines 344, 400, 501, 552, 686, 695, 696, 925 to 943, 955, and
  965. 37 lines match the loose vault-name pattern and 19 the names in backticks.
- household-it `scripts/tech-mailbox-setup.sh:41-42` sets a fixed title in `Private`, and `:129` creates the item
  when the title is missing, so a rename or move makes a rerun create a duplicate.
- household-it docs: `docs/systems/mail.md:161`, `docs/systems/network.md:39`, `docs/systems/bookmarks.md:11`,
  `docs/prompts/router-setup.txt:26`, `docs/systems/workstations.md:17`, `secrets/registry.md:25-27`.

Hits dismissed as keyed on a vault name, which nothing here renames: `check-drift` (line 221 lints titles in the
five technical vaults, so a rename there shows as a finding), `pass-access`, `secrets/proton-grants.tsv`,
`claude-block-pass`, `claude-secret-guard`, `bluefin/bootstrap.sh`, and their tests.

`pass-sitting` keys every item operation on vault plus title, from one listing taken before any change. Zero
matches, or more than one without `all:true`, fails the line with exit 9, and only move and trash honor `all`.
So two items with one title in one vault can't be told apart, and a file that renames and then moves an item
names it by its original vault and title on each line, with the move last.

## Minutes

`task-report --repo workstation`, window 2026-11-18 to 2026-12-18: planned path median 50, actual path median 17,
p90 67, fix rounds median 1. Like tasks, planned over actual minutes: #324 75/15, #329 40/29, #328 45/24, #338
90/37, #339 85/35, #313 (a skill edit) 45/8, #314 34/5. PR #343, which added `claude-pass find`, has no score.

`pass-inventory` takes 80. The script tasks (#328 to #339) give 35. Ten sign-ins spaced 150 seconds, the shape
probe, and two full inventory runs add 45. A second throttle ends the probe step and adds nothing. `vault-checklist`: 8 from #313 plus 12 for two eval sessions, so 20.

## Denials log

`~/.local/state/claude-denials.jsonl` holds 9 entries from 2026-11-17 to 2026-12-17. None names `claude-pass`,
`jq`, `run_evals.py`, or `gitleaks`. Two `[Unauthorized Access]` refusals hit scratchpad probe scripts that read
a browser profile or a probe file (2026-11-20, 2026-11-26), so the move probe runs as plain `claude-pass` calls,
never a written script. The rest are merges, settings edits, a `claude rm`, and a wait loop, none of them a
command these tasks run.

## Backlog

Scoped sweep: the spec closes no milestone. No On touch item names `bin/.local/bin/claude-pass`,
`tests/claude-pass.test.sh`, `tests/fixtures/pass-cli`, or `claude/.claude/skills/proton-pass/**`. #126 (token
design session) names `claude-pass` but is placed on a trigger this spec doesn't fire: keep. #173 (`ws-pass-key`),
#105 and #51 (`claude-block-pass`) name paths the spec doesn't change: keep. `check-backlog --due` printed nothing.

## Screen and records

Choices screened by Zimmermann's seven tests:

- The inventory writes the metadata of every reachable item, the four personal vaults included, to one file on
  disk. Meets test 1 (a list of every account Geoff holds is a privacy risk) and test 6 (the first bulk read of
  the personal vaults). Proposed record below.
- Edit in place through `pass-sitting` over export and re-import: Geoff's pick, using the existing tool. Meets
  none.
- Masks read from Fastmail's API: a one-time read in an owner step, through a token already granted. Meets none.
- The vault checklist: Geoff's rule, recorded in the November decisions file, not a repo decision.

### Proposed record: the Proton Pass inventory holds metadata only

Status: Proposed. Number: the lowest above 0012 (the Dakota spec claims 0009 to 0012) and above every file on
`origin/main` when the task runs, with `inventory` in the file name. The repo's records carry `Accepted` under a
`## Status` heading, so the done item checks `grep -x -c Accepted`.

Context: the cleanup needs every item's vault, title, type, sign-in name, and fields, and `item list` lacks the
sign-in name. Options: view items one at a time as needed (plainest, many sign-ins and a throttle); export the
vaults (the file holds every password); a metadata inventory in one session.

Decision: `claude-pass inventory` writes one JSON line per active item, built by an allowlist of keys, to
`~/.local/state/credential-hygiene/inventory.jsonl` (mode 600, folder mode 700) on the host that runs it. No
password, TOTP secret, note text, or field value is written; the full JSON never reaches a file. The file never
enters a repo, transcript, or artifact.

Consequences: holding it costs one private file to delete after the cleanup. Undoing it is `rm`. The fixture
test with sentinel values shows the strip works.
