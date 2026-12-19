# Proton Pass gets an inventory, a vault checklist, and a cleanup Geoff applies

Status: approved 2026-12-18 (Geoff: "approved.", with the two drafted answers)

Evidence: `../research/2026-12-17-proton-pass-cleanup.md`. Brief: `../plans/2026-12-17-proton-pass-cleanup-spec-brief.md`.

Two tasks prepare the cleanup. The first adds `claude-pass inventory`, which signs in once and writes each item's
metadata, never a secret, to a private file. The second puts the vault checklist in the `proton-pass` skill.
After they merge, Geoff's session drafts a review table from the inventory. Geoff approves it and runs the moves,
renames, and notes himself through `pass-sitting`. His session then lists the Fastmail masks he must change. No
title, address, or note from Proton Pass reaches this repo. Both tasks wait on the Dakota spec's `hp-fix`, which
mends this laptop's gate.

## Questions for Geoff

Two, each drafted on a default, so approval takes them as written.

1. The default vault. Proton has no setting that pins `Private`. Its apps and extension preselect the vault
   picked in the sidebar, or else the vault of your newest item among the vaults you own. Drafted: after the cleanup
   you check the app (owner step 7), and if another vault shows, you save one item in `Private`, which makes it
   the default. The skill tells Claude's agents that creating an item moves your default. Is that enough?
2. Duplicates with one title in one vault. `pass-sitting` finds items by vault and title, so it can't trash one
   of two. Drafted: you trash those in the app before the dry run, from the review table. The other option is
   an item-id field in `pass-sitting`, a third change to a secrets script.

## Intent

Geoff, 2026-12-17: "I'd like to clean up and organize my Proton Pass passwords. That means putting each password
in the correct vault, with clear notes and naming. In addition, I'd like to change the default vault for new
items to Personal and make a list of masked email items that need changed from fastmail." Why: "The proton pass
search during the laptop setup was extremely slow."

Goals: every item in the nine vaults Claude reaches sits where the checklist puts it, under a title the naming
rules allow, with the note lines that help; `Private` is the default for new items; and Geoff holds a list of
live masks to change. Out: `Proton recovery`, changing an address at a site (Geoff's), export and re-import, and
the token work of backlog #126. The work has failed if a password, TOTP secret, note text, or hidden value
reaches a file or a transcript, if a title reaches the repo, if a move adds a reader Geoff didn't approve, or if
a script that looks an item up stops finding it.

## The vault checklist

Geoff approved it; the first match wins. It replaces the skill's tiebreaker.

| Step | The item | Vault |
| --- | --- | --- |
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

## Approaches considered

1. Claude views items one at a time as the review needs them. Plainest, but each `claude-pass` call is a sign-in,
   and Proton throttles after about four.
2. Export, edit, re-import. Geoff passed it over, and Proton's pages are silent on passkeys, attachments, and
   history.
3. Picked: a metadata inventory in one sign-in, then an edit in place through `pass-sitting`, Geoff's pick.

One record is proposed in the evidence file, and task 1 writes it: the inventory holds metadata only, in one
private file.

## When it goes wrong

| Limit | Value |
| --- | --- |
| Sign-ins | `pass-inventory`: 10, hard, spaced 150 seconds. `vault-checklist`: none |
| Inventory pace | One `item view` at a time, 1 second apart |
| Owner steps | 7, after both merges |
| Spend | Unread: `claude -p "/usage"` was not run. Two build sessions, three reviewer reads, and three Sonnet eval sessions; none needs Fable |

| Failure | What happens |
| --- | --- |
| A refusal or throttle mid-inventory | Exit 2, the temp file is removed, and no `inventory.jsonl` is written |
| A refused or throttled sign-in in task 1 | The builder waits 25 minutes once. A second refusal ends the probe step, which the PR lists unmet; the budget of 10 is never exceeded |
| The probe's move back is refused | The login stays in `Private`. The PR names it by vault only, and Geoff's session moves it back at the next sitting |
| The default isn't `Private` after the cleanup | A move that renews `create_time`, or an item an agent creates, set it elsewhere. At step 7 Geoff saves one item in `Private`, which becomes the newest |
| An item type the inventory doesn't know | Its line carries the common keys only, counted under its type |
| A line of the sitting file matches no item or two | `pass-sitting` fails it with exit 9 in the dry run, before `--apply` |
| A move adds a reader | No later move takes it back, so the table marks the row for Geoff |

## Mechanisms

| Mechanism | Label | Rests on |
| --- | --- | --- |
| One sign-in for every vault | Read from source | `claude-pass` lines 101 to 137, the `find` verb, measured at 35 seconds |
| The allowlist projection of `item view` | Probe | The login's key paths in the evidence file; the alias and note wait on task 1's shape probe |
| Listings include trashed items | Probe | `state` takes `Active` and `Trashed` |
| A move gives the item a new id | Documented | pass-cli `item move`: "the moved item gets a new ID" |
| A move keeps `create_time` and passkeys | Unproven | The move probe in task 1 |
| The apps' default vault | Read from source | WebClients `selectMostRecentVaultShareID`, with `sortOn` descending. Unchecked in the app until owner step 7 |
| pass-cli's `default-vault` setting is the command-line tool's alone | Documented | pass-cli `settings` page |
| Masks read through JMAP | Probe and documented | The session lists `https://www.fastmail.com/dev/maskedemail` for `FASTMAIL_API_TOKEN` |
| `pass-sitting` keys on vault and title, and puts a note above the old one | Read from source | `bin/.local/bin/pass-sitting` |
| A skill eval case on Sonnet | Read from source | `run_evals.py --help`, 2026-12-17 |

## Assumptions

Least proven first.

| Assumption | Settled by | Waits on it |
| --- | --- | --- |
| A move keeps `create_time` and passkeys | Task 1's move probe | Which rows warn of a lost passkey |
| An item's folder can be read from a listing | Task 1's `Projects` listing, key paths only | The table's folder column |
| `extra_fields` elements carry a title and a type | Task 1's fixture and live run | The table's field column |
| One session views every item without a refusal | Task 1's live run | Owner steps 1 to 3 |

## Files and searches

`git grep -l -E 'pass://|item-title|--item-id|--vault-name|Cathy & Geoff|Test accounts|Age key|Proton recovery'`,
2026-12-17. The evidence file lists every hit.

| Repo | Files | Keyed on an item |
| --- | --- | --- |
| `~/.dotfiles` | 50 | `ws-pass-key:30,107`, `bluefin/DAKOTA-MOVE.md:61`, and the `secrets/registry.md` lines the evidence file lists |
| household-it | 3 | `scripts/tech-mailbox-setup.sh:41-42,129`, which recreates a missing item |
| initiatives | 18 | none live |

An item those lines name keeps its vault and title in this cleanup, and the table lists it by file and line.
`git grep -n -E 'find item vault folder|Verbs: find'` finds `claude-pass:72` and the skill; `secrets.md:13-14`
lists the verbs in other words, and task 1 updates it.

## Start conditions

Work from `origin/main`. Two sessions were live in this checkout on 2026-12-17, one of them the Dakota move; a
builder runs `claude-worktree-busy` first. The Dakota spec claims records 0009 to 0012, so task 1 takes the lowest
number above 0012 and above every file on `origin/main`. `claude-tooling-sync verify` exits 1 today on live `extraKnownMarketplaces` drift, outside both
tasks. The denials log refused two probe scripts in a scratch folder, so the move probe runs as plain
`claude-pass` calls. The spec closes no milestone, and the scoped sweep keeps #126, #173, #105, and #51.
`check-backlog --due` printed nothing.

The gate exits 1 on thinkpad-x1 today, on the `claude-refs` leg alone: 13 dead references to Classic-only
paths. Both tasks start after the Dakota spec's `hp-fix` merges, which mends it.

## The owner's steps

After both merges. Claude's agents work in Geoff's session, and every file lives in
`~/.local/state/credential-hygiene/`, mode 700.

| # | What Geoff does |
| --- | --- |
| 1 | Reads the review table his session drafts from a fresh inventory, and marks what he changes. Each row holds the current vault and title, the proposed vault, title, and note lines, and a reason. Duplicates and dead services are flagged to trash, alias items excepted. Rows that add a reader or that a script or doc names are marked, and so is a proposed title that already exists in the target vault |
| 2 | Trashes each same-title duplicate in the app (question 2) |
| 3 | Gets the sitting file after his session checks that no line makes a same-title pair in a vault. Runs `pass-sitting FILE`, then `pass-sitting --apply FILE`, in Ptyxis. Per item the file renames and notes first and moves last, each line by the inventory's vault and title |
| 4 | Reads the mask list: every live mask from JMAP that an item uses, with its vault and destination (`glw@907.life`, a Proton alias on `m.907.life`, or closing) |
| 5 | Changes each address at its site, and the item's username with it |
| 6 | Says when the list is done, and his session deletes the files |
| 7 | Starts a new login in the app and in the extension with no vault selected. If either doesn't read `Private`, saves one item there |

His session also runs `claude-pass find` for five sample services after step 3, at least one of them moved and
one the item `tech-mailbox-setup.sh` names. Each exits 0 in the checklist's vault, and only exit codes and vaults are shown. It also adds the checklist to the November decisions
file in initiatives, by "Direct changes".

## Tasks

Stops: `pass-inventory`, Geoff's merge, which `vault-checklist` waits on; then `vault-checklist`, which nothing waits on.

### Task 1: the inventory verb, the move probe, and the record

Name: pass-inventory
Tier: ask
Files: `bin/.local/bin/claude-pass`, `tests/claude-pass.test.sh`, `tests/fixtures/pass-cli`, `claude/.claude/docs/bluefin-admin/secrets.md`, `claude/.claude/settings.json`, `docs/decisions/00*.md`, `docs/research/2026-12-17-proton-pass-cleanup.md`
Parent: none

Changes run in this order: the shape probe, then the allowlist and fixtures, then the move probe.

| Change | What it does |
| --- | --- |
| 1 Shape probe | Before any fixture, one sign-in views an alias, a login, and a note in `Test accounts` and lists `Projects`, key paths only. The probe may run as one `find`-style session once the builder writes it into the verb; otherwise each call counts against the budget. The fixtures copy the probed shapes. If no folder key exists anywhere, the folder column is dropped and the evidence file says so |
| 2 Record | Writes the evidence file's proposed record to `docs/decisions/` under the start conditions' number, with `inventory` in its file name and `Accepted` under `## Status` |
| 3 `inventory` | Takes no arguments. Signs in once, as `find` does. For each vault in `share list`, runs `item list`, keeps `Active` items, and counts trashed ones. Pipes each `item view --output json` through one `jq` allowlist into a temp file in the private folder, created mode 700 under umask 077. A line holds vault, folder, id, title, type, username, email, URLs, alias address, created, modified, whether a note and a TOTP exist, passkey and attachment counts, and each custom field's title and type. No other key is copied, and pass-cli's stderr is counted, never kept. On success it renames the temp file to `inventory.jsonl` and prints `vault<TAB>active<TAB>trashed` lines and a `total` line. On any failure it removes the temp file and exits 2. The header and the line-72 refusal name the verb |
| 4 Tests | Fixtures for a login, an alias, a note, an unknown type, and a trashed item, with sentinel values in a password, a TOTP URI, a note, and a hidden field. A case whose third view fails expects exit 2 and no file |
| 5 Move probe | On one active login in `Test accounts`: inventory (done item 2's live run), move to `Private`, `item list` on `Private` into the private folder, whose new id and `create_time` `jq` reads against the first inventory before the listing is deleted, move back, inventory. No title reaches the transcript. A `## Move probe` section in the evidence file records the id, `create_time`, and passkey count, one line each, as `- id:`, `- create_time:`, and `- passkey count:`, saying whether each held |
| 6 Docs | `secrets.md:13-14` lists the allowed subcommands without `find`; it gains `find` and `inventory` |
| 7 Settings | Adds `Bash(claude-pass inventory)` and `Bash(claude-pass find *)` beside the other `claude-pass` rules (`settings.json:63-80`). Line 379 names five vaults as the agent's; it names the nine the agent reaches |

`INV` is `~/.local/state/credential-hygiene/inventory.jsonl`, and `EV` is the evidence file.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `bash tests/claude-pass.test.sh; echo rc=$?` | `rc=0`, no inventory cases | `rc=0`; no sentinel appears in the file, stdout, or stderr; a fixture's username, URL, alias address, and custom field title land in the file; every line has a non-null vault, id, type, and title; the failure case leaves no file |
| 2 | `bin/.local/bin/claude-pass inventory; echo rc=$?`, run as the move probe's first inventory | `subcommand 'inventory' is not allowed`, `rc=1` | nine vault lines and a `total` equal to their sum, `rc=0` |
| 3 | `stat -c %a ~/.local/state/credential-hygiene $INV; ls -A ~/.local/state/credential-hygiene` | `700`, then no such file; empty | `700`, `600`; `inventory.jsonl` alone |
| 4 | `grep -c -E '^- (id\|create_time\|passkey count):' $EV`, then `jq -r 'select(.vault=="Test accounts").title' $INV \| grep -c -w -F -f - $EV` | `0`; no file | `3`; `0` |
| 5 | `ls docs/decisions \| grep -i inventory`, then `grep -x -c Accepted` on that file | nothing | one file numbered above 0012; `1` |
| 6 | `grep -c -E '(^\| \|`)inventory' claude/.claude/docs/bluefin-admin/secrets.md` | `0` | `1` or more |
| 7 | `grep -c -e '^#   claude-pass inventory' -e 'allowed: find inventory' bin/.local/bin/claude-pass` | `0` | `2` |
| 8 | `grep -c -E '"Bash\(claude-pass (inventory\|find)' claude/.claude/settings.json`, then `sed -n 379p` on it, read for the vault names | `0`; five vaults | `2`; nine vaults |
| 9 | `git diff origin/main... \| grep -c -w -F -f <(jq -r '.title, (.username // empty)' $INV)` | no file | `0`. A hit is read by line number only, and a vendor name `origin/main` already carried passes |
| 10 | `bash scripts/gate.sh`, then `gitleaks git` on the branch | `gate exit: 1` on thinkpad-x1, the `claude-refs` leg alone | `gate exit: 0`, no leaks |

Reviewers: `standards:diff-reviewer` and `standards:web-auth-security-reviewer`. Minutes: 80. Time clause: 160.
Model: Opus at high. Outside input: none trusted; Proton's JSON is data, and only allowlisted keys pass.

### Task 2: the vault checklist in the skill

Name: vault-checklist
Tier: show
Files: `claude/.claude/skills/proton-pass/**`
Exempt: `claude/.claude/skills/proton-pass/evals/results/**`
Parent: pass-inventory

Through `claude-infra`, citing <https://code.claude.com/docs/en/skills>.

| Change | What it does |
| --- | --- |
| 1 Checklist | Replaces the tiebreaker (`SKILL.md:32-33`) with this spec's checklist |
| 2 Rows | `Family` drops "or would need". `Private` reads "what no earlier step claims". `Cathy & Geoff` takes step 9's wording |
| 3 Default vault | One line naming autosave: Proton's apps and its autosave preselect the vault of Geoff's newest item, so an agent that creates an item says in its report that his default moved there |
| 4 Inventory | The verb joins "Using claude-pass": what it writes, where, and that exit 2 means no file |
| 5 Eval cases | Case 5: an account only Geoff signs in to that the house's domains depend on, expecting `Infrastructure` by step 5 over step 6. Case 6: a kid's account Cathy pays for, expecting `Family` by step 8 over step 9 |

`SK` is `claude/.claude/skills/proton-pass/SKILL.md`, and `EJ` is its `evals/evals.json`.

| Item | Command | Today | After |
| --- | --- | --- | --- |
| 1 | `grep -c -i -e tiebreaker -e 'would need' $SK`; `grep -c -E '^[\|] ([1-9]\|10) [\|]' $SK`; `grep -c 'what no earlier step claims' $SK` | `2`; `0`; `0` | `0`; `10`; `1` |
| 2 | `grep -c 'claude-pass inventory' $SK`; `grep -c -i autosave $SK` | `0`; `0` | `1` or more; `1` or more |
| 3 | `jq length $EJ`; `jq -c '[(.[4].expected_behavior\|tostring\|contains("Infrastructure")), (.[5].expected_behavior\|tostring\|contains("Family")), (.[4].skills\|length>0), (.[5].skills\|length>0)]' $EJ` | `4`; `[false,false,false,false]` | `6`; `[true,true,true,true]` |
| 4 | `python3 -I claude/.claude/skills/building-from-specs/evals/run_evals.py --skill proton-pass --case N --model sonnet --state on --scratch S --out claude/.claude/skills/proton-pass/evals/results/DATE`, for N of 1, 5, and 6. `S` is a folder under the session's scratchpad, and `DATE` the run date as YYYY-MM-DD | cases 5 and 6 don't exist; case 1's run of 2026-11-21 named `Projects` | the final recommended vault in each run's answer under `--out`, not any mention, is `Projects`, `Infrastructure`, and `Family` in turn |
| 5 | `bash scripts/gate.sh` | `gate exit: 1` on thinkpad-x1, the `claude-refs` leg alone | `gate exit: 0` |

Reviewer: `standards:diff-reviewer`. Minutes: 20. Time clause: 40. Model: Sonnet at medium. No outside input.

## Calls Claude made

| Call | Why |
| --- | --- |
| "Personal" means `Private` | No vault is named Personal |
| Two tasks, Ask then Show | `claude-pass` is a secrets path; the skill is not on the Ask-only list |
| Task 1's PR carries the allow rules and line 379 | They are settings the verb needs, and Geoff approves them with the Ask merge; his session runs `claude-tooling-sync apply` after it |
| The move probe uses an existing login | Creating one would move Geoff's default |
| One item Geoff saves in `Private` sets the default | Proton has no setting, and the newest item's vault wins, whatever the moves do to `create_time` |
| Items a script or doc names keep their vault and title | A rename would break `tech-mailbox-setup.sh` and the docs |
| The brief's speed done item is split | The checklist half is eval cases 5 and 6; `find` can only show the result after Geoff's apply |
| Masks come from JMAP, not the November catalog | The catalog sits on pavilion |
| The checklist is recorded in the November decisions file, not a repo record | It is Geoff's rule, and that file holds the others |
