# Brief: Proton Pass cleanup spec

From the brainstorm on thinkpad-x1, 2026-12-17. Every point below is settled unless marked open.

## Geoff's words

The request: "I'd like to clean up and organize my Proton Pass passwords. That means putting each password in
the correct vault, with clear notes and naming. In addition, I'd like to change the default vault for new items
to Personal and make a list of masked email items that need changed from fastmail."

Why: "The proton pass search during the laptop setup was extremely slow."

Approach: he picked option 1, edit in place, over export, alter, and re-import ("1"). On whether more work can
ride one sign-in: yes, the inventory signs in once. On the vault checklist below: "yes, put that checklist in
the spec". On the design playback: "Nope. Go ahead and write the spec."

## Settled design

1. A read-only inventory mode for `claude-pass` (`~/.dotfiles/bin/.local/bin/claude-pass`). It signs in once,
   as `claude-pass find` does (lines 101 to 142), lists each vault the agent reaches, views each item in that
   session, and writes one row per item to a private file. A row holds vault, folder, item id, title, type,
   username or email, URLs, alias address, create and modify time, whether a note exists, whether a TOTP
   exists, passkey count, attachment count, and each custom field's title and type. It never writes a
   password, a TOTP secret, a note's text, or a hidden field's value; the strip happens in the pipe, and the
   full JSON never reaches a file. It prints counts only. It spaces its requests and stops cleanly on a
   refusal, since Proton's docs say nothing about a per-session rate limit.
2. The rules stay as the November decisions set them (`~/Projects/initiatives/credential-hygiene/specs/2026-11-03-decisions.md`),
   with the vault checklist below in place of the tiebreaker. A new note line goes above an existing note, so
   nothing reads old note text.
3. A review table for Geoff: every item in the nine vaults Claude reaches (`Proton recovery` is out), with its
   current vault and title, the proposed vault, title, and note lines, and a reason. Duplicates and logins for
   dead services are flagged to trash. A row whose move adds a reader (Cathy, the kids, the second operator,
   ASC officers) is marked, because a later move can't take that exposure back. Alias items get no trash row
   until a probe shows what trashing an alias item does to the alias.
4. The apply: the approved rows become a `pass-sitting` file (header of `bin/.local/bin/pass-sitting`), and
   Geoff runs its dry run, then `--apply`, in a Ptyxis terminal. Claude never runs `pass-sitting`.
5. The mask list: every item whose username or email is a live Fastmail masked address, with its vault and a
   proposed destination (the technical identity `glw@907.life` for technical accounts, a Proton alias on
   `m.907.life`, or closing the account), per the November decisions. Geoff changes each address at its site
   (initiative non-goal).
6. Speed: a done item checks that, for a sample of services, the vault checklist names the right vault and
   `claude-pass find` matches the item by the service's name alone.
7. The default vault: see "Open" below.

## The vault checklist (Geoff approved; first match wins)

1. Proton's recovery material: `Proton recovery`.
2. The workstation age key: `Age key`.
3. Test logins and probe mailboxes: `Test accounts`.
4. The club's accounts: `ASC`.
5. Anything the household's servers, mail, phones, domains, or backups depend on: `Infrastructure`, so the
   second operator can keep the house running.
6. A project's accounts, and the technical identity's vendor accounts: `Projects`, in the project's folder.
7. The parents' accounts: `Parents`.
8. An account a kid uses: `Family`.
9. An account Cathy uses, or one for money, medical care, the house, taxes, or insurance: `Cathy & Geoff`.
10. Everything else: `Private`.

It replaces the tiebreaker in the `proton-pass` skill (`~/.dotfiles/claude/.claude/skills/proton-pass/SKILL.md`
or wherever `readlink -f ~/.claude/skills/proton-pass` points) and is recorded against the November decisions.
The skill edit goes through `claude-infra`. Steps 5 and 8 are Claude's changes that Geoff accepted: step 5
sends a technical account only Geoff signs in to into `Infrastructure` when the house depends on it, and step 8
drops "or would need" from `Family`, since Emergency Access already opens the whole account to the kids.

## Facts found (cite in the research file)

- Vaults the agent sees today (`claude-pass vault list`, 2026-12-17): Infrastructure, Projects, ASC, Test
  accounts, Age key, Private, Cathy & Geoff, Family, Parents. `Private` held 79 items not trashed.
- `item list --output json` carries only id, title, type, state, flags, times, share and vault ids, and a
  top-level `folders` key: no username or URL. `item view --output json` carries `item.content` (title, note,
  `extra_fields`, `content.<Type>`), `item.alias_email`, `attachments`, and times. Probed on one alias item in
  Test accounts; a login's `content.Login` paths are unprobed, so the first task probes them.
- `claude-pass find` signs in once and lists every vault in about 35 seconds (skill, measured 2026-12-17).
  Proton throttles an agent after about four quick sign-ins.
- Default vault, read from Proton's client source (ProtonMail/WebClients, unchecked in the app):
  `components/Item/Containers/ItemNew.tsx` picks the vault selected in the sidebar, else
  `selectMostRecentVaultShareID`. That selector (`store/selectors/vaults.ts`) returns the vault of the newest
  item, by `createTime` descending (`utils/fp/sort.ts`, `sortOn` defaults to DESC), among vaults Geoff owns.
  The extension's autosave picker uses the same selector (`applications/pass-extension/.../AutosaveVaultPicker.tsx`
  via `worker/services/vaults.ts`). The server's `DefaultShareID` (`lib/user/user.requests.ts`) is written by
  alias sync and sets where synced aliases land, not new items. Geoff owns every vault, so an item Claude's
  agent creates in `Projects` or `Infrastructure` likely becomes the next autosave default. `pass-cli` has a
  `settings` verb that `claude-pass` refuses; read Proton's pass-cli docs for what it sets.
- Export and re-import: Proton's pages (proton.me/support/pass-export, pass-import) are silent on passkeys,
  attachments, history, duplicates, and shared vaults. Not used.
- Mask source: Fastmail's JMAP Masked Email capability (fastmail.com/dev/maskedemail) lists every mask with
  its state and domain. `FASTMAIL_API_TOKEN` is in `~/.local/secrets` (registry line 632: "Full Fastmail JMAP
  access"); whether the session object lists the masked-email capability is unprobed, so probe it read-only.
  The 2026-11-03 catalog of 168 masks sits only on pavilion (`~/.local/state/credential-hygiene/mask-catalog.md`),
  which refused ssh today and faces the Dakota wipe; use it only as a cross-check if reachable.
- Scripts that look items up by vault or title: `ws-pass-key` (vault `Age key`, title `Age key (workstation)`),
  `check-drift` line 221 (title lint over the five technical vaults), `secrets/registry.md` (36 lines name a
  vault). Search further for anything keyed on a title or id that a rename or move would break, and list every
  hit.
- Whether a move between vaults keeps the item id, history, and passkeys is unverified. Make it a probe in
  `Test accounts` (or between it and another vault) that compares id and `create_time` before and after.

## Privacy

Titles, usernames, addresses, and the review table stay in `~/.local/state/credential-hygiene/` on thinkpad-x1,
mode 700. None reaches the spec, the research file, a commit, a pull request, an artifact, or the scratchpad.
The spec and research file cite counts and key paths only.

## Shape the spec should take

- Geoff's review falls between tasks, never inside one: no goal waits on him. The tooling task ends in a pull
  request; the review table, the sitting file, and the mask list are owner steps after it merges, run in the
  session Geoff talks to.
- The `claude-pass` change is a sign-in and data path: Ask tier, built on Opus, read by
  `standards:web-auth-security-reviewer` as well as `standards:diff-reviewer`.
- The repo is `~/.dotfiles` (GitHub `glw907/workstation`). Read the `dotfiles-pass` skill for its gate and
  checks. Three untracked Dakota files sit in the main checkout and belong to another piece of work; leave them.
- Model: Opus at high writes it (no architecture decision is settled here).

## Open, for Geoff

- The default vault. As read from source there is no setting to pin `Private`; new items follow the sidebar
  selection, else the vault of his newest item. Draft the spec on this default: record the finding, check it
  in the app as an owner step, and put a line in the skill telling Claude's agents that creating an item in an
  owned vault moves Geoff's autosave default there. Ask Geoff in the spec's questions whether that is enough.

## Claude's calls

- "Personal" read as `Private` (no vault is named Personal).
- Edit in place through `pass-sitting`, not export and re-import (Geoff picked it from three options).
- Masks come from Fastmail's API, not the November catalog.
- The inventory strips values in the pipe and writes metadata only.
