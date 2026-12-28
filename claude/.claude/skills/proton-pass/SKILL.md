---
name: proton-pass
description: Holds the Proton Pass vault map, the naming rules, and the claude-pass procedures on this workstation. Use for any work on Proton Pass vaults, items, grants, or credentials: which vault an item belongs in, how to name it and write its note, reading or writing an item through claude-pass, a sign-in throttle, the grant map and check-drift's legs, the item-title lint, a new credential or mask, or a bulk vault edit that Geoff runs through pass-sitting, and before saying a credential is missing.
---

# Proton Pass

Proton Pass is the authoritative record of every credential (Geoff, 2026-10-27). Claude reaches it
only through `claude-pass`, never bare `pass-cli` (`claude-block-pass` denies it). The facts on the
agents and tokens are in `~/.claude/docs/bluefin-admin/secrets.md`; this skill holds the vault
map, the naming rules, and the procedures.

## Where a secret starts and where to look

A new long-lived secret originates in the workstation age store (`~/.dotfiles/scripts/secrets/secret-set.sh`),
never a loose file, never only `wrangler secret put`.

Before claiming a credential is missing, or asking Geoff when one is rejected, check its item (`claude-pass`)
and the stores (`~/.local/secrets`, the registry, `wrangler secret list`), by name, never a value.

Full flows, exceptions, and store order: `~/.claude/docs/bluefin-admin/secrets.md`. Test accounts:
`~/.claude/docs/test-accounts.md`.

## The vaults

A vault is the unit Proton grants access on, so each vault holds one set of readers. Projects get
folders, not vaults.

| Vault | Holds | Readers |
|---|---|---|
| `Private` | what no earlier step claims: accounts only Geoff signs in to | Geoff, Claude (editor) |
| `Cathy & Geoff` | accounts Cathy uses, and accounts for money, medical care, the house, taxes, or insurance | Geoff, Cathy, Claude (editor) |
| `Family` | an account a kid uses | Geoff, the kids, Claude (editor) |
| `Parents` | the parents' accounts | Geoff, Cathy, Claude (editor) |
| `Proton recovery` | Proton's recovery material | Geoff; no agent |
| `Infrastructure` | servers, backups, mail, phones, voip.ms, Cloudflare, the registrar | Geoff, the second operator, Claude (editor) |
| `Age key` | the workstation age key alone | Claude (editor); the scripts agents (viewer) |
| `Projects` | cairn, the sites, npm, Anthropic, Resend, Twilio, the technical identity's vendor accounts; one folder per project | Geoff, Claude (editor) |
| `ASC` | the club's credentials and its age key | Geoff, Claude (editor), officers later |
| `Test accounts` | the test GitHub account, the probe mailboxes, test logins | Claude (editor) |

Claude's agents see every vault but `Proton recovery`. The four personal vaults were opened to them
on 2026-12-16 for the Dakota move and vault cleanup, for good (Geoff: "It should keep them for good.").

## Which vault

Take the first step that matches the item.

| Step | The item | Vault |
|---|---|---|
| 1 | Proton's recovery material | `Proton recovery` |
| 2 | The workstation age key | `Age key` |
| 3 | Test logins and probe mailboxes | `Test accounts` |
| 4 | The club's accounts | `ASC` |
| 5 | Anything the household's servers, mail, phones, domains, or backups depend on, so the second operator can keep the house running | `Infrastructure` |
| 6 | A project's accounts, and the technical identity's vendor accounts | `Projects`, in the project's folder |
| 7 | The parents' accounts | `Parents` |
| 8 | An account a kid uses | `Family` |
| 9 | An account Cathy uses, or one for money, medical care, the house, taxes, or insurance | `Cathy & Geoff` |
| 10 | Everything else | `Private` |

Proton's apps and its autosave preselect the vault of Geoff's newest item. An agent that creates an
item says in its report that his default vault moved there.

## Naming and notes

A title is the service's name as people say it, never a domain. A qualifier goes in one trailing
parenthesis, only when one vault holds more than one account at the service, usually the username
or whose it is. A key or secret is named system, then secret, then scope, with the scope in the
trailing parenthesis: `R2 backup secret (orpheus, read-only)`. No generic titles.
A custom field's title is sentence case, as Proton Pass shows its own fields ("Token",
"Recovery codes"), never lowercase or a variable name (Geoff, 2026-11-07).

Technical vaults carry the full note template, each line only where a source supports it: `For`,
`Used by`, `Rotate`, `Recovery`, `Mask`, `Reviewed`. Personal and family vaults carry only the lines
that help, chiefly `Mask` and `Recovery`. A new note goes above an existing one, never over it.
`check-drift --titles` lints the five technical vaults monthly (the model review runs it); it prints a
count and writes titles to a private findings file, so no title reaches a transcript.

## Periodic cleanup

Run this when Geoff asks for a Proton Pass cleanup. Settle everything a record answers, and put only
the rest in front of Geoff (Geoff, 2026-12-19).

1. Rebuild the inventory with `claude-pass inventory`, and work from its private file. Print only
   item id prefixes, vaults, types, hosts, and yes-or-no checks, never a title.
2. Trash the clear cases with `claude-pass item trash`, one change per sign-in:
   - The copy of a duplicate pair that is empty, stale, or signs in with an address on a closed
     domain. Check the live evidence first, such as an app's local config (Steam's
     `loginusers.vdf`), before calling either copy the live one.
   - A mask no login uses and no mail reaches. A mask with no login can still take a newsletter
     or a store's mail, so check the mail filters and household-it's plans for its sender first.
   - A login with no web address, no note, and no mention in household-it's docs or the secrets
     registry (`~/.dotfiles/secrets/registry.md`). A token stored as a login often has no web
     address, and the registry names it.
3. Rename each title that breaks "Naming and notes". Take the service's name from the item's site,
   and title a mask `<Service> (mask)`. Never rename or trash a title that a doc quotes or a script looks up,
   so grep household-it, the dotfiles, and the secrets registry for it first. Rename a mask that shares its login's title
   by id before any sitting file runs.
4. Place each item with "Which vault". A mask goes in the vault of the login that uses it.
5. Settle every remaining question from household-it's docs, its address table, and the initiative
   records. Only what no record answers goes to Geoff, as a short list or a review page that keeps
   titles in his browser.
6. Write the moves and the renames that match by title into a sitting file. Check that each line
   still matches exactly one item after the lines before it run, then give Geoff the two commands.
7. Rebuild the inventory and confirm the counts. Delete the private working files when Geoff says
   he's done.

Keep until a record says otherwise: the workstation age key's backup copy in Private, and every
1Password login until the 1Password account is closed.

## Using claude-pass

- `claude-pass <pass-cli args>` runs one command as `<host>-claude`. Verbs: find, inventory, item (list,
  view, create, update, trash, untrash, move, alias create), vault list, folder (list, create, update, move), share
  list, and password, totp, info, user. Anything else is refused before the token is read.
- A value goes in on stdin (`item create login --vault-name V --from-template -`), never in argv.
  A secret read with `item view` goes to a file or a pipe, never the transcript. A custom field
  with a secret value goes in through the template's `extra_fields` array (`{"kind": "hidden",
  "title": "Token", "value": ...}`), piped to `item create ... --from-template -`, because `item
  update --field` takes its value in argv. To add one to an existing item, create the item again
  from a template carrying every field, check it, then trash the old one. Read the item's
  current fields first (names and types only), so nothing is added twice (pass-cli docs,
  "Custom fields in templates"; Geoff, 2026-11-07).
- To find an item, run `claude-pass find PATTERN` (a regex on the title, case ignored, three
  characters or more). It signs in once, lists every vault the agent can reach, and prints
  `vault<TAB>item id<TAB>title` for the matches only, in about 35 seconds (measured 2026-12-17);
  nine `item list` calls were nine sign-ins and about 13 minutes under the throttle. pass-cli
  itself has no search. Exit 0 is a match, and exit 1 means every vault was listed and none
  matched. Exit 2 means the search is incomplete or was refused (a failed sign-in, the throttle
  included, an unreadable vault, a refused pattern, or more than 25 matches), so never read
  exit 2 as "no such item". Check the vault map above first: when the vault is known, one
  `item list` or `item view --item-title` is enough.
- `claude-pass inventory` takes no arguments. It signs in once, as `find` does, and writes each
  active item's metadata to `inventory.jsonl` in the credential-hygiene folder of the user state
  directory, then prints a count per vault. It writes
  the file only when every vault and item read succeeded. Exit 2 means the run failed. An
  older `inventory.jsonl` may remain, and it is stale. Never read exit 2 as an empty vault.
  It copies no password, TOTP secret, or note text, and blanks a written string that holds one
  of the item's own secrets, but backlog #181 lists the gaps (another item's secret, a fragment
  under six characters), so read the file only through projections that print no title or name.
- Set `CLAUDE_PASS_REASON` to say why; the default names the host and verb.
- Proton throttles an agent's logins after about four quick calls. "Agent login failed" with a
  good token is the throttle: wait 25 minutes, then space calls 150 seconds apart. Run any chain
  longer than a few minutes in the background, and write output to a file.
- Pass an item id as `--item-id=ID`. An id that starts with `-` passed as a separate argument is
  read as a flag, and the call exits 2.
- A value Geoff must supply arrives through `secret-receive NAME` (or `secret-receive --pass` for
  a vault the agent cannot reach), which Claude launches; it is never pasted into chat.
- `pass-cli agent renew` keeps the agent's grants (pass-cli docs, "agent"), so a renewed token
  needs no regrant; update the expiry in the grant map.

## The grant map

`secrets/proton-grants.tsv` records each agent, vault, role, and token expiry. `pass-access` lists
what this host's agents can reach, each through the agent's token. `check-drift` fails when the two
differ, warns when a failed sign-in blocks the comparison, and warns within 30 days of an expiry
and fails once past (`PASS_ACCESS_SKIP=1` skips the sign-ins on a rerun). Change a grant only by
Geoff's hand, then update the map in the same change.

## Bulk edits are Geoff's

Moves, renames, notes, trashes, grants, revokes, and the grant audit run through `pass-sitting`,
under Geoff's login after a dry run. Claude never runs it (`claude-block-pass` refuses every
form). Claude writes the JSON-lines sitting file (the header of `bin/.local/bin/pass-sitting` shows
the shape) and tells Geoff the two commands: `pass-sitting FILE`, then `pass-sitting --apply FILE`,
in a terminal window of his own, never through `!`, since it prompts for his Proton password.

A `revoke` line carries the agent-side `share_id`, read from that agent's `vault list --output
json`. The owner's share id for the same vault is rejected by `agent access revoke`.

## Aliases

Masked and alias addresses use `m.907.life` (backlog #45, Geoff 2026-10-28). household-it's decisions file
(`~/Projects/household-it/docs/reference/decisions.md#rulings-of-2026-10-24`) spells it `me.907.life`; this skill follows the ruling.

Every service Geoff signs in to gets its own mask, so mail from it can be filtered (Geoff, 2026-12-19).
A cleanup lists the logins that share one of his 907.life addresses for him to change at each site,
and leaves these off the list:

- Cloudflare and Hetzner, which use `cloudflare@907.life` and `hetzner@907.life`.
- Protective, the life insurer, which uses `protective@907.life`: its site refuses an address on a
  subdomain, so it can't take an `m.907.life` mask.
- Accounts on the household's own servers and devices.
- Identity accounts: Apple ID, Google, and GitHub (glw907). They keep his real address, since a
  change there can break device sign-in and account recovery.
- Accounts that sign in with someone else's address or an organization's, such as Cathy's, the
  club's, or a work address.
- SportsYou, and MembershipWorks, a club account.
- Logins with no email address.

Claude creates an alias with `claude-pass item alias create`, the one alias verb the wrapper allows (Geoff,
2026-12-18). Run `claude-pass item alias create --help` for its flags before the first use in a session.
