# Workstation Secrets Registry

Plaintext inventory — no secret values here. All values live in `secrets/values.age` (encrypted).

---

## Architecture

(Folded in from the retired `docs/secrets.md`, 2026-08-30; this file is the one
secrets document, at the path every project's doctrine already references.)

```
Proton Pass Age key vault (age key only)
    |
    v  ws-pass-key
    |
    v
secrets/values.age (encrypted, safe to commit)
    |
    v  scripts/secrets/sync.sh
    |
    +---> ~/.local/secrets (local env vars, sourced per command)
    +---> Cloudflare Workers (per-worker secrets via wrangler)
```

- **Proton Pass** holds the age encryption key, in the `Age key` vault (one item); a paper copy exists too
- **claude-pass** is Claude's own route into Proton Pass (Geoff, 2026-10-20): the `pavilion-claude` or `thinkpad-claude` agent, editor on `Infrastructure`, `Projects`, `ASC`, `Test accounts`, and `Age key` (the credential-hygiene layout, 2026-11-03), creates and edits items there. Because it is editor on `Age key`, Claude can read or change that item too, per Geoff's ruling. It plays no part in the age-key path above
- **values.age** is the encrypted bundle committed to this repo and holds all secret values
- **sync.sh** decrypts with the age key from `ws-pass-key` (the host's Proton agent token; a host with no token fails and is told to run `ws-pass-key --store`) and pushes to targets
- **~/.local/secrets** is chmod 600, gitignored, and loaded by no shell: a command or script that needs a value sources it
- Decryption happens in `/dev/shm` (tmpfs); plaintext never touches disk

**Sync-time** (occasional, needs the agent token): `sync.sh --local` after cloning or
when secrets change. **Runtime** (day to day, no key needed): no shell loads the
file, so a command that needs a token sources it first, as
`source ~/.local/secrets && command` (`~/.claude/docs/bluefin-admin/secrets.md`).

**Sudo helper**: `claude-sudo-setup` asks Geoff for the sudo password in a
hidden-entry dialog and caches it in tmpfs (`/dev/shm/claude-sudo-$UID`, umask 077); `claude-askpass`
supplies it to `sudo -A`; `claude-sudo-clear` shreds it when a Claude session
exits, and reboot clears it regardless. The password persists nowhere on disk.

**What goes where**: sensitive tokens in `~/.local/secrets` via sync.sh;
non-sensitive config (paths, emails, model names) as plain `.bashrc` exports;
worker secrets pushed by sync.sh via `wrangler secret put`; the sudo password
nowhere but the tmpfs cache above (`claude-sudo-setup` takes it from a dialog).

---

## How to Decrypt

1. **Fill the key cache** (once per session; no prompt when the host's agent token is stored):
   ```bash
   ws-pass-key
   ```

2. **Decrypt interactively** (for inspection):
   ```bash
   age --decrypt \
     -i /dev/shm/.age-key-$UID \
     ~/.dotfiles/secrets/values.age
   ```

3. **Run sync** (decrypt + push to local + workers):
   ```bash
   ~/.dotfiles/scripts/secrets/sync.sh
   ```

---

## Sync Script Modes

```
sync.sh               # Decrypt + push local + all workers
sync.sh --local       # Local only (no worker push)
sync.sh --worker NAME # Single worker only
sync.sh --dry-run     # Show what would happen, no changes
sync.sh --verify      # Diff targets vs registry, exits non-zero on mismatch
```

Local secrets land in `~/.local/secrets` (chmod 600, gitignored), which no shell loads.

---

## How to Add / Update a Secret

**Use `scripts/secrets/secret-set.sh` — do not leave loose key files on disk.** It edits
`values.age` (the source of truth), verifies the re-encrypted blob, and regenerates
`~/.local/secrets`. Then document the secret below and, for Workers, add it to the routing
table in `sync.sh`.

```bash
secret-set.sh NAME --value 'literal'    # single-line value (token, id)
secret-set.sh NAME --file PATH          # raw file contents (must be single-line)
secret-set.sh NAME --b64-file PATH      # base64-encode a file → one line (PEMs / multi-line)
secret-set.sh --sync                    # just regenerate ~/.local/secrets
secret-set.sh --dry-run NAME --value …  # preview, write nothing
```

`values.age` is **line-parsed** (`KEY=value`, one per line), so multi-line material (e.g. an
RSA PEM) **must** be stored base64-encoded via `--b64-file`; decode at the consumer
(`atob()` in a Worker, `base64 -d` in shell). Re-encryption targets the single recipient
`age197mcd2m3z90t49n9t5v3ujjntw7krfkw5y9sjfc545v28qvezugshg7jgk`.

**Authenticate once per session.** The host's Proton agent token sits in GNOME Keyring, so
`secret-set.sh` fetches the age key through `ws-pass-key` on first use, caches it in tmpfs
(`/dev/shm/.age-key-$UID`, chmod 600), and reuses it for the rest of the session — only the
first call prompts. The cache is wiped on reboot, when the `claude` shell function exits, or
via `scripts/secrets/secret-session-clear.sh`. `sync.sh` shares the same cache and the
same once-per-session behavior.

To rotate: regenerate the source credential, then `secret-set.sh NAME …` overwrites it.

---

## Master Routing Table

(Worker names: ecxc.ski's worker is `ecxc` — renamed from
`ecnordic` at the ECXC rebrand, Rename 4, 2026-06-08.)

(Regenerated 2026-08-30 against `sync.sh`'s WORKER_SECRETS routing, the code-side source
of truth; a mismatch between this table and that table is a bug in whichever changed last.)

| Secret              | Local | ecxc | asc-site |
|---------------------|-------|------|----------|
| CLOUDFLARE_API_TOKEN | ✓    | —    | —        |
| CAIRN_CF_ACCOUNT_ID | ✓     | —    | —        |
| CAIRN_CF_READ_TOKEN | ✓     | —    | —        |
| CAIRN_GH_READ_TOKEN | ✓     | —    | —        |
| CAIRN_DOCS_READER_OAUTH_TOKEN | ✓ | — | — |
| CF_ZT_TOKEN         | ✓     | —    | —        |
| ACCESS_GITHUB_CLIENT_ID / _SECRET | ✓ | — | — |
| CF_ACCESS_CLIENT_SECRET | ✓ | —    | —        |
| ANTHROPIC_API_KEY   | ✓     | ✓    | ✓        |
| CMS_BOT_PAT         | ✓     | —    | —        |
| RESEND_API_KEY      | ✓     | ✓    | —        |
| DAISYUI_BLUEPRINT_LICENSE | ✓ | —    | —        |
| DAISYUI_BLUEPRINT_EMAIL | ✓  | —    | —        |
| HCLOUD_TOKEN_SERVERS | ✓    | —    | —        |
| CF_WS_SERVERS_TOKEN | ✓     | —    | —        |
| CF_WS_CAIRN_GATE_TOKEN | ✓ | — | — |
| CF_WS_CAIRN_CLEANROOM_TOKEN | ✓ | — | — |
| CF_SHEET_ECXC_PRINTOUT_TOKEN | ✓ | — | — |
| CLAUDE_CLEANROOM_OAUTH_TOKEN | ✓ | — | — |
| GITHUB_TEST_LOGIN / _PASSWORD / _TOTP_SECRET / _TOKEN / _RECOVERY_CODES | ✓ | — | — |
| CF_WS_R2_ARCHIVE_RW_TOKEN / _KEY_ID / _SECRET | ✓ | — | — |
| CF_WS_R2_MUSIC_RW_TOKEN / _KEY_ID / _SECRET | ✓ | — | — |
| CF_WS_R2_BACKUPS_RO_TOKEN / _KEY_ID / _SECRET | ✓ | — | — |
| CF_ORPHEUS_R2_BACKUP_RW_TOKEN / _KEY_ID / _SECRET | ✓ | — | — |
| CF_WARD_R2_BACKUP_RW_TOKEN / _KEY_ID / _SECRET | ✓ | — | — |
| MONITOR_READ_TOKEN | ✓ | — | — |
| HEARTBEAT_TOKEN_ORPHEUS / HEARTBEAT_TOKEN_WARD | ✓ | — | — |
| IMMICH_DB_PASSWORD | ✓ | — | — |
| RESTIC_PASSWORD_ORPHEUS | ✓ | — | — |
| TUNNEL_TOKEN_ORPHEUS | ✓ | — | — |
| WEBDAV_PASSWORD_GEOFF / _OPERATOR2 / _MEMBERC | ✓ | — | — |
| RESTIC_PASSWORD_WARD | ✓ | — | — |
| TUNNEL_TOKEN_WARD | ✓ | — | — |
| BULWARK_SESSION_SECRET | ✓ | — | — |
| STALWART_ADMIN_PASSWORD | ✓ | — | — |
| STALWART_PASSWORD_GEOFF / _OPERATOR2 / _TEST / _TEST2 | ✓ | — | — |
| STALWART_PASSWORD_PHONEBOOK | ✓ | — | — |
| STALWART_PASSWORD_CAIRN_GATE | ✓ | — | — |
| STALWART_PASSWORD_TECH | ✓ | — | — |
| TECH_MAIL_APP_PASSWORD | ✓ | — | — |
| SPORTSYOU_NOTIFY_JMAP_PASSWORD | ✓ | — | — |
| FASTMAIL_API_TOKEN  | ✓     | —    | —        |
| FASTMAIL_DAV_PASSWORD | ✓   | —    | —        |
| FASTMAIL_OPERATOR2_PASSWORD | ✓ | — | — |
| FASTMAIL_OPERATOR2_API_TOKEN | ✓ | — | — |
| SPAMHAUS_DQS_KEY | ✓ | — | — |
| TEST_YAHOO_ADDRESS | ✓ | — | — |
| TEST_YAHOO_PASSWORD | ✓ | — | — |
| GITHUB_APP_ID       | ✓     | —    | —        |
| GITHUB_APP_INSTALLATION_ID | ✓ | —    | —        |
| GITHUB_APP_PRIVATE_KEY_B64 | ✓ | ✓    | —        |
| GOOGLE_SA_KEY_B64   | ✓     | ✓    | —        |
| GOOGLE_WORKSPACE_CLI_CLIENT_ID | ✓ | —    | —        |
| GOOGLE_WORKSPACE_CLI_CLIENT_SECRET | ✓ | —  | —        |
| DUBPLATE_SMTP_PASSWORD | ✓  | —    | —        |
| MUSIC_R2_RO_ACCESS_KEY_ID | ✓ | —    | —        |
| MUSIC_R2_RO_SECRET_ACCESS_KEY | ✓ | —    | —        |
| DUBPLATE_MAGIC_LINK_SECRET | ✓ | —    | —        |
| DUBPLATE_SESSION_SECRET | ✓ | —    | —        |
| PHONEBOOK_PHONE_ADMIN_KITCHEN | ✓ | — | — |
| PHONEBOOK_VOICEMAIL_PIN | ✓ | — | — |
| PHONEBOOK_PHONE_USER | ✓ | — | — |
| VOIPMS_API_USERNAME | ✓ | — | — |
| VOIPMS_API_PASSWORD | ✓ | — | — |
| VOIPMS_RELAY_KEY | ✓ | — | — |
| PHONEBOOK_SIP_OFFICE | ✓ | — | — |
| PHONEBOOK_SIP_PHONE2 | ✓ | — | — |
| PHONEBOOK_SIP_PHONE3 | ✓ | — | — |
| PHONEBOOK_SIP_TESTLINE | ✓ | — | — |
| PHONEBOOK_ACCESS_CLIENT_ID | ✓ | — | — |
| PHONEBOOK_ACCESS_CLIENT_SECRET | ✓ | — | — |
| IMMICH_PIKAPODS_API_KEY | ✓ | — | — |
| ROUTER_ADMIN_PASSWORD | ✓ | — | — |
| ROUTER_SSH_KEY_B64 | ✓ | — | — |
| ROUTER_WIFI_WARWICK | ✓ | — | — |
| ROUTER_WIFI_DEVICES | ✓ | — | — |
| ROUTER_WIFI_GUEST | ✓ | — | — |
| ROUTER_MONITOR_TOKEN | ✓ | — | — |
| DISCOGS_TOKEN | ✓ | — | — |
| SPOTIFY_CLIENT_ID | ✓ | — | — |
| SPOTIFY_CLIENT_SECRET | ✓ | — | — |

> `DUBPLATE_MAGIC_LINK_SECRET` and `DUBPLATE_SESSION_SECRET` (minted 2026-10-05, dubplate rung
> 5d's first-deploy sitting): the greenfield server's two HMAC keys, 48 random bytes each
> (`openssl rand -base64 48`). Local-only and box-only: `dubplate/scripts/deploy.sh` renders them
> into `/etc/dubplate/server.env`. Not Worker secrets, so neither joins `sync.sh`'s
> `WORKER_SECRETS`. Rotation: mint the new value, move the old one to the matching `_PREVIOUS`
> name for the overlap window (the count doubles during rotation), deploy, then drop `_PREVIOUS`.
> Rotating the session key signs every member out.

> `DUBPLATE_SMTP_PASSWORD` (Fastmail app password, SMTP scope, minted 2026-08-31) is canonical
> and rendered into dubplate-server's `/etc/dubplate/server.env`. Rotation: Fastmail
> app-passwords page + secret-receive + deploy.

> **The musicbox stack is retired (Geoff, 2026-10-05).** Navidrome, the cloudflared tunnel,
> the box's beets, and the old `dubplate` binary's units are gone from the box, and 42 names
> that only they used were deleted from the store (`secret-set.sh NAME --delete`; dotfiles
> git keeps the history): the `MUSICBOX_*` and `ND_*` aliases, `NAVIDROME_ADMIN_*`,
> `FILEBROWSER_ADMIN_PASSWORD`, the tunnel tokens, the `DUBPLATE_PING_*` and `MUSICBOX_HC_*`
> URLs, and the incumbent `DUBPLATE_*` path and Navidrome rows rendered to the retired
> `/etc/dubplate/env`. Kept: the `DUBPLATE_R2_*` credentials (the bucket still exists),
> `MUSIC_R2_RO_*`, the SMTP rows, and the two HMAC keys. The pings Worker and its admin token
> were retired later, in the 2026-10-14 repo organization pass.

> The ecxc worker stopped needing `GITHUB_APP_ID`/`GITHUB_APP_INSTALLATION_ID` as secrets at
> the Waymark rebuild (2026-07-05): the v2 adapter commits both in `cairn.config.ts` (they
> are public identifiers), and only the private key stays secret.

> `GITHUB_APP_*` are the cairn-cms committing identity (GitHub App, App ID 3847496,
> Installation `135372268` — single install on glw907). **The `ecxc` worker is wired into
> `sync.sh` and pushed (go-live 2026-05-25 as ecnordic).** The old `907-life` worker was
> wired too until the 907-rebuild retirement (2026-11-07) took it out, so a routine sync can't
> push the shared App key into the rebuilt site's worker.
>
> **Per-site, NOT in this registry:** each cairn site's `MAGIC_LINK_SECRET` + `SESSION_SECRET`
> are worker-only (set directly via `wrangler secret put`, freshly generated per site so sessions
> don't cross sites — the locked "no cross-site SSO" decision). Rotatable: regenerate + re-put to
> invalidate all active links/sessions. `sync.sh --verify` will list them as "extra" on the
> ecxc worker — expected (same as CONTACT_EMAIL / TURNSTILE_SECRET_KEY).

**Not in values.age:** the sudo password. `claude-sudo-setup` takes it from a dialog into the
tmpfs cache; no password manager holds it for scripts.

**Out of scope** (ASC project manages separately):
- STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET
- DISCORD_WEBHOOK_* (four webhooks)

**Orphaned** (removed from .bashrc, DNS migrated to Cloudflare):
- CLOUDNS_AUTH_ID, CLOUDNS_AUTH_PASSWORD

**Non-secrets** (remain as plain exports in .bashrc):
- CLAUDE_CODE_SUBAGENT_MODEL, WORKSPACE_ADMIN_EMAIL, ANDROID_HOME, AGE_KEY_FILE
- NVM_DIR, GOOGLE_APPLICATION_CREDENTIALS (path only), SUDO_ASKPASS

---

## Per-Secret Scope

### CLOUDFLARE_API_TOKEN
- **Grants**: Full Cloudflare API access (DNS, Workers, Pages, Access, R2)
- **Used by**: wrangler, DNS automation scripts, all project deployments
- **Rotate at**: https://dash.cloudflare.com/profile/api-tokens
- **Exposure post-mortem (2026-08-30 audit)**: a PRIOR value of this token sat in plaintext
  in the public repo's git history (`bash/.bashrc`, 2026-01-30 to 2026-03-19, also copied
  into `cli-mode.md` for a period). Verified 2026-08-30: the leaked value is dead
  (Cloudflare rejects it) and differs from the live value by hash. History PURGED
  2026-08-30 on Geoff's go (git filter-repo: token redacted, browser-bookmarks blobs
  dropped, HEAD tree verified byte-identical, force-pushed, 374 commits rewritten).
  Pre-purge backup: `~/.local/state/workstation-prepurge-2026-08-30.bundle` (mode 600,
  still contains the dead token; delete when no longer wanted). Secret scanning + push
  protection are enabled on the repo, and the claude-secret-guard hook blocks
  credential-shaped writes at the source.
- **Also wrapped as a Workers Builds build token** (2026-08-22, Geoff's call): build token
  `503cd3fe-a701-4d5e-be7b-4c93a61335fa` "xcathletes build token (CLAUDE_CODE admin token)"
  backed both old `907-life` triggers until the 907-rebuild teardown deleted them (the
  three older build tokens on the account were rolled). Rotating this token breaks
  auto-deploy for both workers until a new build token is created
  (`POST /accounts/{id}/builds/tokens` with the new token id and value) and each trigger
  is PATCHed to it. Scope added 2026-08-22: Workers Builds Configuration: Edit.
- **Issuer-side token name**: `ws-admin`, renamed from "Cloudflare Admin 2026-07" on
  2026-10-18 under the API token scheme in `~/.claude/docs/cloudflare-estate-inventory.md`
  (My Profile > API Tokens; user-owned). The scheme replaces its CI and Workers Builds copies
  with `ci-deploy`, which is still planned. **Rotate by 2027-10-18.** Permission groups added 2026-08-30 for the pings Worker build-out
  (Task P2b): Workers KV Storage: Edit, Email Routing Addresses: Edit — plus Cloudflare
  Tunnel: Edit (closed the same day, the musicbox `CF_ZT_TOKEN` blocker above). The token
  cannot edit its own permissions (confirmed: `GET /user/tokens/{id}` 403s even for this
  token against itself), so any future scope gap needs the same dashboard-edit path.

### CAIRN_DOCS_READER_OAUTH_TOKEN
- **Grants**: a long-lived Claude Code OAuth token minted by Geoff with `claude setup-token`
  (2026-09-23) on his own plan, for the cairn-cms docs-reset reader agents only. The reader
  runner passes it into each podman container as `CLAUDE_CODE_OAUTH_TOKEN`; no credential file
  is mounted, so readers never see `~/.claude/.credentials.json` or its MCP tokens, and nothing
  refreshes. Local only; no Worker consumes it.
- **Rotate or revoke**: run `claude setup-token` again and re-store with
  `secret-receive CAIRN_DOCS_READER_OAUTH_TOKEN`; revoking it does not touch Geoff's own login.
  Revoke it if a reader transcript is ever found carrying it.

### CAIRN_CF_READ_TOKEN / CAIRN_CF_ACCOUNT_ID / CAIRN_GH_READ_TOKEN
- **Grants**: the Go `cairn` operator tool's read-only credentials (cairn-cms `tool/`), minted
  2026-09-19 as the tool's Task 10 verification set. Local only; no Worker consumes them.
- **CAIRN_CF_READ_TOKEN**: Cloudflare token `ws-cairn-read` ("cairn tool read" until
  2026-10-18; user-owned, moves to account ownership at its next rotation). Seven Read groups: Workers
  Scripts, Workers Builds Configuration, Workers Observability, Zone, Zone Settings, DNS, Email
  Sending; account `glw907`, all zones. Zone Settings was added by dashboard edit the same day
  (the HTTPS-forced check reads `always_use_https` and `security_header`; the edit persisted).
  Every endpoint the checks use verified 200; a DNS write and a settings write both verified 403.
  No expiry. Rotate at https://dash.cloudflare.com/profile/api-tokens.
- **CAIRN_CF_ACCOUNT_ID**: the account id the tool pins. A public identifier, stored so the
  tool's three names resolve from one place.
- **CAIRN_GH_READ_TOKEN**: GitHub fine-grained token "cairn-tool-read". Contents: Read and
  Metadata: Read on glw907/ecxc-ski, 907-life, aksailingclub-org, and cairn-cms.
  **Expires 2026-10-19; rotate before then** at https://github.com/settings/personal-access-tokens
  (regenerating keeps the scope; re-store with `secret-receive CAIRN_GH_READ_TOKEN`).
  Verified 200 on `commits/main` and `contents/package.json` for the four sites and
  `contents/CHANGELOG.md` on cairn-cms; a contents write verified 403.
- **Gotcha (born at the mint)**: four of the five repositories are public, and a fine-grained
  token reads a public repository with NO permissions at all. The first mint carried no
  Contents permission and still probed 200 on all four; only the private `xcathletes-org`, since
  retired, exposed it (404). Verify any re-mint with the Contents permission visible in its settings.
- **Symptom of expiry**: every GitHub-backed check in `cairn health` turns unknown at once.

### HCLOUD_TOKEN_SERVERS
- **Grants**: Hetzner Cloud API read/write, project `servers` only (self-hosting initiative)
- **Token name at issuer**: servers-claude
- **Used by**: household-it's `infra/provision.sh` and `scripts/dry-run.sh`, which pass it to
  `hcloud` as `HCLOUD_TOKEN` through the environment. No `hcloud context` exists, because
  `hcloud context create` writes the token to `~/.config/hcloud/cli.toml`.
- **Rotate at**: console.hetzner.cloud > project servers > Security > API tokens
- **Received 2026-10-17** via `secret-receive` (desktop dialog, value never in transcript);
  verified with an empty `hcloud server list` and an SSH key created then deleted.

### GITHUB_TEST_LOGIN / _PASSWORD / _TOTP_SECRET / _TOKEN / _RECOVERY_CODES
- **Grants**: the GitHub machine account `glw907-test`: its sign-in (login, password, the TOTP
  secret for 2FA, and the recovery codes, space-separated) and a classic personal access token
  with `repo` and `delete_repo`, no expiry.
- **Used by**: every project's automated tests that need a GitHub account; first, cairn-cms's
  release gate. How to drive it: `~/.claude/docs/test-accounts.md`. Proton Pass record: the
  `Test accounts` vault item "GitHub (glw907-test)". It holds the token and recovery codes as
  hidden fields named "Token" and "Recovery codes", and the TOTP in the login's 2FA slot.
- **Created 2026-11-03** on pavilion: Geoff signed up; a session set up 2FA, the token, and the
  recovery codes through Playwright. A screenshot exposed an abandoned setup's codes, so the set
  was regenerated; the stored set was never displayed.
- **Rotate**: as `test-accounts.md` "Rotate" says, then update the vault item.

### CF_WS_CAIRN_GATE_TOKEN
- **Grants**: Cloudflare **user-owned** token `ws-cairn-gate` (id `2a378914...`), an exception to
  the token scheme's rule 2: Workers Builds accepts only user tokens. Zone `carin-test.org` only:
  Zone Write, DNS Write, SSL and Certificates Write. Account: Workers Scripts Write, Email Sending
  Write, Workers CI Write, D1 Write, Workers R2 Storage Write. No expiry.
- **Used by**: cairn-cms's release gate (`scripts/gate/run-gate.sh`), which passes it to
  `create-cairn-site` as the setup token and tears down each test install with it.
- **Minted 2026-11-03** on pavilion from `tmp-token-setup`, which was then deleted.
- **Rotate**: mint a new one the same way, store it, delete the old one by id. Move it to account
  ownership once Builds accepts account tokens.

### CF_WS_CAIRN_CLEANROOM_TOKEN
- **Grants**: Cloudflare **account-owned** token `ws-cairn-cleanroom` (id `a4c8be5d...`). Account: Workers
  Scripts Write, D1 Write, Workers R2 Storage Write, Email Sending Write, Account Settings Read.
  Zone `carin-test.org` only: Zone Read, DNS Write, Workers Routes Write. Expires 2026-12-10.
- **Used by**: the cairn-setup clean room (setup tooling passes 1 to 3), which hands it to
  `cairn new` inside the sandbox; it runs as the `cleanroom` user (Decide S-8).
- **Minted 2026-11-09** on pavilion by Geoff, per the setup tooling plan's pre-flight item 3.
- **Rotate**: none; it is deleted at the polish loop's end (Decide S-6). A rerun past its expiry
  mints a new one the same way.

### CF_SHEET_ECXC_PRINTOUT_TOKEN
- **Grants**: Cloudflare **account-owned** token `sheet-ecxc-printout` (id `fb085c53...`). Account
  `120c269ad6d3dfbe6d63a0bb53758ca0` only: Browser Run Write. No IP filter, since Google's Apps
  Script servers call it from no fixed address, and no expiry.
- **Used by**: the ECXC team sheet's bound script, which prints the attendance printout through
  Browser Run's `/pdf` endpoint. The script holds a copy in Geoff's Apps Script user properties
  (key `cloudflarePrintoutToken`), never in script properties, which any link editor can see.
- **Minted 2026-11-25** on pavilion from `tmp-account-tokens`, which was then deleted.
- **Rotate**: mint a new one the same way and store it here, then copy it to the script with
  `setPrintoutToken` through the Apps Script API (recipe in ecxc-ski
  `docs/coach-tools/team-sheet.md`, "Printout"), and delete the old token by id.

### CLAUDE_CLEANROOM_OAUTH_TOKEN
- **Grants**: a Claude Code subscription token from `claude setup-token` on Geoff's Claude account,
  so the clean room's runs draw on that plan's usage limits. No API key: the Console org holds no
  credit (Decide S-3, reversed 2026-11-09).
- **Used by**: the cairn-setup clean room's naive builder sessions, as `CLAUDE_CODE_OAUTH_TOKEN`.
- **Minted 2026-11-09** on pavilion by Geoff, per the setup tooling plan's pre-flight item 4.
- **Rotate**: run `claude setup-token` again and store the new value; it lasts about a year.
  Delete it at the polish loop's end if no later run needs it.

### CF_CI_CAIRN_BUILD_TOKEN
- **Grants**: Cloudflare **user-owned** token `ci-cairn-build` (id `15320960...`), rule 2's Builds
  exception. Account `120c269ad6d3dfbe6d63a0bb53758ca0` only: Workers Scripts Edit, D1 Edit, Workers R2
  Storage Edit. No expiry.
- **Used by**: the account's shared Workers Builds registration `cairn-build`, which `create-cairn-site`
  registers once per account and every later cairn site's Builds deploys reuse; first, cairn-cms's
  release gate. **Production-critical**: never roll or delete it without re-pointing every trigger that
  holds that registration. Proton Pass record: `Infrastructure` vault item "Cloudflare token
  ci-cairn-build".
- **Created 2026-11-04** on pavilion by Geoff from the narrow prefilled link, at the release round's
  pre-flight; the probe script registered, wrote with, and deleted probes under it.
- **Rotate**: create a new one from the same link, store it, register it with Builds, re-point every
  trigger, then delete the old registration by uuid and the old token by id.

### CF_WS_SERVERS_TOKEN
- **Grants**: Cloudflare account-owned token `ws-servers` (id `6a5623b2...`). Zone 907.life
  only: DNS Write, Dynamic URL Redirects Write (Single Redirect), Workers Routes Write, Zone
  Read. Account: Workers Admin (the scripts create and delete Workers), D1 Write, Email Sending
  Write, Access: Apps and Policies Write, Cloudflare Tunnel Write, Access: Audit Logs Read.
- **Used by**: household-it's `cloudflare/dns.sh`, `access.sh`, `deploy.sh`, and
  `scripts/dry-run.sh`.
- **Minted 2026-10-18** through the API under the API token scheme
  (`~/.claude/docs/cloudflare-estate-inventory.md`); the value went from the response into the
  store unseen. Smoke-tested: 907.life DNS read 200, ecxc.ski DNS read 403, R2 403.
- **Rotate**: the scheme's temporary token procedure (rule 6), then
  household-it's `docs/systems/cloudflare.md#rotating-a-cloudflare-token`.

### MONITOR_READ_TOKEN
- **Grants**: read access to the monitor Worker's `/alerts` endpoint: the open conditions, their
  severity, and the time of the last completed check. It writes nothing and posts no heartbeat.
- **Used by**: household-it's monitor Worker (a Worker secret, put by `cloudflare/deploy.sh
  monitor`) and the workstation's `monitor-subscribe` user service, which reads it from
  `~/.local/secrets`.
- **Generated** on the workstation (32 random bytes, hex-encoded), distinct from both heartbeat
  tokens; the value never appears in a transcript.
- **Rotate**: generate a new value, store it, redeploy the monitor, and restart
  `monitor-subscribe` on each workstation.

### IMMICH_DB_PASSWORD
- **Grants**: the password of orpheus's Immich Postgres role. Immich cannot start without it, and the restored database expects the role to exist with it.
- **Used by**: household-it's `roles/immich` compose file, rendered to `/etc/immich/immich.env` on orpheus only.
- **Generated 2026-10-19** on pavilion (40 random alphanumeric characters), in Pass 2 (M3).
- **Rotate**: store a new value, re-render orpheus's secrets, and change the role's password inside Postgres.

### TUNNEL_TOKEN_ORPHEUS
- **Grants**: the right to run the `servers-orpheus` Cloudflare Tunnel connector, which carries orpheus's Access browser terminal at `ssh-orpheus.907.life`. Anyone holding it can attach a connector to that tunnel. It replaced the media tunnel's token, which the rename pass retired.
- **Used by**: household-it's `roles/cloudflared`, rendered to `/etc/cloudflared/token` on orpheus only.
- **Generated 2026-10-20** by `cloudflare/access.sh --token orpheus` (the tunnel is created by `access.sh --apply`) and stored with `secret-set.sh`, in the rename pass (R6).
- **Rotate**: rotate the tunnel's token in Cloudflare (or recreate the tunnel with `access.sh`), store the new value, and re-render orpheus's secrets.

### WEBDAV_PASSWORD_GEOFF / _OPERATOR2 / _MEMBERC
- **Grants**: one household member's login to their own Floccus bookmark share at `https://dav.907.life/<name>/`, and nothing else. Each member's bookmarks file is also encrypted with a passphrase that member keeps, so the login alone doesn't reveal it.
- **Used by**: household-it's `roles/webdav`, in `/etc/webdav/<name>.env` on orpheus, and the member's Floccus. A copy of each is in Proton Pass in `Infrastructure` (Geoff's and each other member's), the members' for Geoff to share with that member (Geoff, 2026-10-24).
- **Generated 2026-10-21** on pavilion (32 random bytes, base64url), in the bookmarks pass.
- **Deleted 2026-10-24**: `_MEMBERA` and `_MEMBERB`, with their shares, after Geoff ruled that household members A and B were never people, only two unused Fastmail logins (servers#21).
- **Rotate**: store a new value, update the Proton Pass item, re-render orpheus's `/etc/webdav/<name>.env`, restart `webdav@<name>`, and paste the new value into the member's Floccus on each device (household-it's `docs/systems/bookmarks.md#rotate-a-members-password`).

### BULWARK_SESSION_SECRET
- **Grants**: the key that seals Bulwark's session cookies, including the encrypted mailbox password a remembered sign-in carries. It opens no account by itself, and a leak lets the holder forge or read a webmail session cookie.
- **Used by**: household-it's `roles/bulwark`, rendered to `/etc/bulwark/session-secret` on orpheus (0400, uid 1001) and read through `SESSION_SECRET_FILE`.
- **Generated 2026-10-22** on pavilion (48 random bytes, base64url), in the Bulwark pass (T1).
- **Rotate**: store a new value, re-render orpheus's secrets, and restart `bulwark.service`. Every member signs in again. It needs no emergency copy.

### RESTIC_PASSWORD_ORPHEUS
- **Grants**: the right to open the orpheus restic repository in `servers-backup-orpheus`. Losing it makes every orpheus backup unreadable. It replaced the media server's restic password, which the rename pass retired.
- **Used by**: household-it's `roles/backup` (rendered to `/etc/servers/restic-password` on orpheus) and the restore drill.
- **Generated 2026-10-20** on pavilion (32 random bytes, base64url), in the rename pass (R3), stored and pushed before `restic init`. The bucket's lock rules land only after this commit is on `origin/main`.
- **Rotate**: changing a restic password removes the old key file, which the `keys/` lock rule refuses, so a rotation needs Geoff to lift the rule.

### RESTIC_PASSWORD_WARD
- **Grants**: the right to open the ward restic repository in `servers-backup-ward`. Losing it makes every ward backup unreadable, and a regenerated value orphans the repository.
- **Used by**: household-it's `roles/backup` (rendered to `/etc/servers/restic-password` on ward) and the restore drill.
- **Generated 2026-10-21** on pavilion (40 random alphanumerics), in the mail server pass (L3), stored and pushed before `restic init`. The bucket's lock rules land only after this commit is on `origin/main`.
- **Rotate**: changing a restic password removes the old key file, which the `keys/` lock rule refuses, so a rotation needs Geoff to lift the rule.

### TUNNEL_TOKEN_WARD
- **Grants**: the right to run the `servers-ward` Cloudflare Tunnel connector, which carries ward's Access browser terminal and the Stalwart admin page. Anyone holding it can attach a connector to that tunnel.
- **Used by**: household-it's `roles/cloudflared`, rendered to `/etc/cloudflared/token` on ward only.
- **Generated 2026-10-21** by `cloudflare/access.sh --token ward` (the tunnel is created by `access.sh --apply`) and stored with `secret-set.sh`, in the mail server pass (L3).
- **Rotate**: rotate the tunnel's token in Cloudflare (or recreate the tunnel with `access.sh`), store the new value, and re-render ward's secrets.

### STALWART_ADMIN_PASSWORD
- **Grants**: the password of Stalwart's administrator account on ward. It manages every account, domain, and setting.
- **Used by**: household-it's `roles/stalwart` (the plan application and the bootstrap) and `roles/health` (queue and mailbox counts), rendered to root-only files on ward.
- **Generated 2026-10-21** on pavilion (40 random alphanumerics), in the mail server pass (L3).
- **Rotate**: store a new value and apply the Stalwart role again, which sets the account's password from the store.

### STALWART_PASSWORD_GEOFF / _OPERATOR2 / _TEST / _TEST2
- **Grants**: the passwords of four Stalwart accounts on ward: Geoff's and the second operator's mailboxes, and the two rehearsal test accounts. The mailbox passwords let their holders read that mail.
- **Used by**: household-it's `roles/stalwart` (the plan sets each account's password from the store) and the rehearsal scripts (`vandelay-run.sh`, L6's sends). The second operator's also goes into `Infrastructure` for him.
- **Generated 2026-10-21** on pavilion (40 random alphanumerics), in the mail server pass (L3). Each is shared with its owner in Pass 6; until then only the rehearsal uses them.
- **Rotate**: store a new value and apply the Stalwart role again.

### STALWART_PASSWORD_PHONEBOOK
- **Grants**: sign-in to the `phonebook` account on ward, which owns the household's Global Address Book and shares it read-only with each member. The account has no mail access: its permissions disable sending, receiving, IMAP, POP3, ManageSieve, and JMAP mail, so the password reads and writes contacts only.
- **Used by**: household-it's `roles/stalwart` (the plan sets the account's password, and `stalwart-apply` signs in with it to name the book and set its grants) and, as `WARD_PASSWORD`, the phonebook Worker, which writes the book's cards.
- **Generated 2026-10-25** on pavilion (40 random alphanumerics), in the ward address book pass (T3).
- **Rotate**: ward first (store a new value, re-render ward's secrets, and apply the Stalwart role), then the phonebook Worker's `WARD_PASSWORD`, which also clears the Worker's sign-in stop.

### STALWART_PASSWORD_CAIRN_GATE
- **Grants**: sign-in to the `cairn-gate@probe.907.life` test mailbox on ward, in the `probe.907.life` test domain. The account holds only test mail and is outside the household address book.
- **Used by**: household-it's `roles/stalwart` (the plan sets the account's password) and cairn-cms's release gate, which reads the mailbox over JMAP to check a sign-in email and follow its link. The mailbox is also the email of the gate's GitHub test account.
- **Generated 2026-11-03** on pavilion (32 random bytes, base64url), for cairn-cms's setup-fix pass.
- **Rotate**: store a new value, re-render ward's secrets and apply the Stalwart role (`scripts/apply.sh ward --apply` in household-it), then `secret-set.sh --sync` on each host.

### STALWART_PASSWORD_TECH
- **Grants**: sign-in to ward's technical mailbox with the account password. It opens the whole mailbox, which receives the reset mail for Geoff's technical accounts, so Claude never reads it as a credential and never signs in with it.
- **Used by**: household-it's `roles/stalwart` (the plan sets the account's password) and `scripts/tech-mailbox-setup.sh`, which makes it. Claude's ward applies hold it in their process, as they hold every ward password.
- **Copy**: Proton Pass, in the `Private` vault, made by the setup script under Geoff's own login. Claude has no grant on that vault.
- **Status**: set 2026-11-07 by the setup script's first run. The Proton Pass item is in `Private`.
- **Rotate**: change the Proton Pass item and the store name together (`secret-set.sh`), then apply ward (`scripts/apply.sh ward --apply` in household-it).

### TECH_MAIL_APP_PASSWORD
- **Grants**: a read-only Stalwart app password on the technical mailbox, described `claude-reader`. Its permissions are `authenticate`, `jmapEmailGet`, `jmapEmailQuery`, `jmapEmailChanges`, `jmapMailboxGet`, and `jmapMailboxQuery`: it reads and cannot send, delete, or change a filter. The setup script proves that on every run.
- **Used by**: household-it's `scripts/tech-mail.sh`, which reads one `export` line of `~/.local/secrets`. Workstation only: it is never in the servers store.
- **Copy**: none. A rerun of the setup script replaces it.
- **Status**: set 2026-11-07 by the setup script's first run, which proved it reads and is refused a send and a delete.
- **Rotate**: `secret-set.sh TECH_MAIL_APP_PASSWORD --delete`, then rerun `scripts/tech-mailbox-setup.sh` in household-it.

### SPORTSYOU_NOTIFY_JMAP_PASSWORD
- **Grants**: a Stalwart app password on Geoff's account with seven permissions: `authenticate`, `jmapEmailGet`, `jmapEmailQuery`, `jmapEmailChanges`, `jmapEmailUpdate`, `jmapMailboxGet`, and `jmapMailboxQuery`. It reads and updates the whole mailbox, because Stalwart scopes a password by permission and never by folder. It cannot send mail or delete it permanently. The program touches only the SportsYou folder.
- **Used by**: `sportsyou-notify` (repo `glw907/sportsyou-notify`), the top-bar indicator service and its Chromium native messaging host, on each workstation. It reads the value from `~/.local/secrets`. Proton Pass record: the `Projects` vault.
- **Generated 2026-11-01** on thinkpad-x1 by `scripts/create-app-password.sh` in that repo, in its pass 1. Geoff ran it, because a session's permission layer refuses to create a credential with his login password.
- **Rotate**: rerun `scripts/create-app-password.sh`, which removes the earlier copy and stores the new value, then run `secret-set.sh --sync` on each host, restart the service, and update the Proton Pass record. Rotated 2026-11-05 on thinkpad-x1. Pavilion missed the sync until 2026-11-07, and its service got `401 Unauthorized` until its restart.

### HEARTBEAT_TOKEN_ORPHEUS / HEARTBEAT_TOKEN_WARD
- **Grants**: the right to post one server's health heartbeat to the monitor Worker. Each token writes only its own server's row. They replaced the media and mail keys, which the rename pass retired.
- **Used by**: the monitor Worker (Worker secrets) and, rendered by household-it's `secrets/render.sh` as `HEARTBEAT_TOKEN`, that server's health timer only. Ward's health timer reads it from L3 of the mail server pass.
- **Generated 2026-10-20** on pavilion (32 random bytes, base64url), in the rename pass (R3).
- **Rotate**: store a new value, redeploy the monitor, and re-render the server's secrets.

### CF_ORPHEUS_R2_BACKUP_RW_* / CF_WARD_R2_BACKUP_RW_*
- **Grants**: two account-owned R2 tokens, `orpheus-r2-backup-rw` and `ward-r2-backup-rw`, each stored as `_TOKEN` plus its S3 pair (`_KEY_ID` is the token id, `_SECRET` the SHA-256 of the value). Each reads and writes its own backup bucket, `servers-backup-orpheus` or `servers-backup-ward`, and nothing else. They replace the media and mail tokens.
- **Used by**: orpheus's restic (ward's waits for Pass 5) and `scripts/dry-run.sh`. Readers per name: household-it's `secrets/registry.md#secrets-registry`.
- **Minted 2026-10-20** in the rename pass (R3) through a temporary token-management token, with the old tokens' policies and the bucket swapped. `ws-r2-backups-ro` was re-scoped in place to add both new buckets; its value did not change.
- **Rotate**: as for `CF_WS_SERVERS_TOKEN`; a server's token also rotates when that server is rebuilt or compromised.

### CF_WS_R2_ARCHIVE_RW_* / CF_WS_R2_BACKUPS_RO_*
- **Grants**: two account-owned R2 tokens, each stored as `_TOKEN` plus its S3 pair
  (`_KEY_ID` is the token id, `_SECRET` the SHA-256 of the value, per
  https://developers.cloudflare.com/r2/api/tokens/). `ws-r2-archive-rw` (`9ab3b968...`): object
  read and write on `servers-archive`. `ws-r2-backups-ro` (`d76af5a1...`): object read on
  `servers-backup-orpheus` and `servers-backup-ward` (the rename pass re-scoped it from the two old buckets).
- **Used by**: workstation archive copies; restores, drills, and the restore kit. Readers per name: household-it's `secrets/registry.md#secrets-registry`.
- **Minted 2026-10-18** as above. Smoke-tested over S3: each lists its own bucket (200) and is
  refused another (403); the read-only token lists both backup buckets.
- **Rotate**: as for `CF_WS_SERVERS_TOKEN`; a server's token also rotates when that server is
  rebuilt or compromised.

### CF_WS_R2_MUSIC_RW_*
- **Grants**: the account-owned R2 token `ws-r2-music-rw` (id `1b478a95c6c3537e5cd3b33d80bfe522`), stored as
  `_TOKEN` plus its S3 pair (`_KEY_ID` is the token id, `_SECRET` the SHA-256 of the value, per
  https://developers.cloudflare.com/r2/api/tokens/). Object read and write on `music-library`
  only, with no IP filter and no expiry. The key itself can overwrite and delete every object in
  the bucket, `state/` included; only `music-backup`'s one command never deletes. Treat a leak as
  a threat to the library's offsite copy. `ws-r2-music-ro` (`MUSIC_R2_RO_*`) stays beside it, so
  the pull from the bucket keeps a key that can't write.
- **Used by**: `music-backup` on pavilion, which `music-backup.timer` runs each night. It reads
  only the S3 pair, from `~/.local/secrets`, and runs `rclone copy` of `~/Music` to
  `music-library/library/`, which never deletes an object. The vault item is
  `R2 music token (music-library, read-write)` in `Infrastructure`.
- **Minted** 2026-11-25. The smoke test over S3 listed `music-library` (200), was refused
  `servers-archive` (403), and wrote then deleted one object under `music-library/_smoke/`.
- **Rotate**: mint a new `ws-r2-music-rw` with the same scope, store all three names with
  `secret-set.sh`, run `sync.sh --local`, rerun the smoke test, then delete the old token.

### ACCESS_GITHUB_CLIENT_ID / ACCESS_GITHUB_CLIENT_SECRET
- **Issuer**: the GitHub OAuth app "Wright Family Access" on Geoff's GitHub account, callback
  `https://907wrights.cloudflareaccess.com/cdn-cgi/access/callback`.
- **Grants**: signing in to Cloudflare Access as a GitHub user. The secret lets Access exchange a
  sign-in code for the user's identity; it grants nothing in GitHub itself.
- **Used by**: the Access GitHub identity provider (id `916192d5-ba81-48ae-be48-002abf1be8ef`),
  set with `CF_ZT_TOKEN` on 2026-10-19. No script reads them at run time; they are kept for a
  rotation or a rebuild of the provider.
- **Received** through `secret-receive` (the Client ID re-stored with `secret-set.sh --value`; it
  is not secret).
- **Rotate**: generate a new client secret on the OAuth app, store it, `PUT` the provider's config
  with `CF_ZT_TOKEN`, run the provider's Test in Zero Trust, then delete the old secret on GitHub.

### CF_ZT_TOKEN
- **Issuer-side token name**: "Zero Trust Edit" (user-owned). Also the aksailingclub-legacy
  Actions secret. The API token scheme retires it once `ci-deploy` lands and `ws-admin` gains
  Access identity-provider read.
- **Grants**: Cloudflare Zero Trust API (Access apps, policies, identity providers).
  Empirically confirmed 2026-08-30 (musicbox Task 5): can create/read Access
  applications and policies, and read Access identity providers (`onetimepin`,
  `google-apps`) — the general-purpose `CLOUDFLARE_API_TOKEN` gets `auth.forbidden` on
  the identity-providers endpoint, so this token is the one to use for IdP lookups.
  **Carries Cloudflare Tunnel:Edit as of 2026-08-30** — previously missing on both this
  token and `CLOUDFLARE_API_TOKEN` (`POST .../cfd_tunnel` 403ing
  `{"code":10000,"message":"Authentication error"}`); Geoff added the permission group to
  `CLOUDFLARE_API_TOKEN` via the dashboard the same day as the pings-Worker permission
  fixes noted on that entry above (API token self-management is deliberately not
  grantable via the API itself). Resume point for the still-pending musicbox tunnel
  creation: musicbox `docs/STATUS.md`.
- **Used by**: ASC ops dashboard configuration scripts; musicbox Cloudflare Access wiring
  (Task 5)
- **Rotate at**: https://dash.cloudflare.com/profile/api-tokens

### CF_ACCESS_CLIENT_SECRET
- **Grants**: Service token auth for Cloudflare Access protected apps
- **Client ID**: 355524dff8edea34539419e97c66a085.access
- **Used by**: Testing ops dashboard endpoints from CLI
- **Rotate at**: Cloudflare Access > Service Tokens dashboard

### DAISYUI_BLUEPRINT_LICENSE
- **Grants**: the daisyUI Blueprint MCP server (official, paid) for Claude Code; read by the `daisyui-blueprint` MCP entry (cairn-cms's local scope, not user scope) through the `daisyui-blueprint-mcp` launcher (dotfiles bin), which sources `~/.local/secrets` at spawn and exports the pair as `LICENSE` and `EMAIL`
- **Used by**: Claude Code on this workstation only (never a worker, never the cairn repo's committed `.mcp.json`)
- **Rotate at**: https://daisyui.com/blueprint/ (account page); purchased 2026-09-13

### ANTHROPIC_API_KEY
- **Grants**: Claude API access (claude-3-*, claude-sonnet-*, etc.)
- **Used by**: `cleanroom` when a run asks for it (`--secret ANTHROPIC_API_KEY`), ecxc worker and asc-site worker (editor tidy copy-edit). Never Claude Code itself, which bills Geoff's claude.ai plan (Geoff, 2026-12-04: never bill the API unless he asks for it).
- **Local form**: `~/.local/secrets` writes it as a plain assignment, not an `export`, so no program a shell starts inherits it (`scripts/secrets/local-line.sh`). A script that calls the API sources the file and exports the key itself.
- **Rotate at**: https://console.anthropic.com/settings/keys
- **Rotated 2026-07-14**: the prior key had been silently revoked (discovered when asc-site's
  editor Tidy failed auth); new key validated with a live messages call and pushed to both workers.

### CMS_BOT_PAT
- **Grants**: GitHub repository write access for CMS automation
- **Used by**: Content publish workflows, automated PR creation
- **Rotate at**: https://github.com/settings/tokens

### RESEND_API_KEY
- **Grants**: Resend transactional email API
- **Used by**: ecxc worker (all outbound mail: registration
  record/parent/coach copies, contact form, cairn magic links; the 2026-07-14 cutover off
  Cloudflare Email Service), local email testing
- **Scope note**: the Resend account's one verified sending domain is ecxc.ski as of
  2026-07-14 (aksailingclub.org was removed the same day); sends from any other domain fail
- **Rotate at**: https://resend.com/api-keys

### ECXC_COACH_PASSCODE
- **Grants**: Entry to the ECXC attendance coach page
- **Used by**: ECXC team sheet, hidden Settings tab cell B3, which is the working value
- **Scope note**: a shared low-stakes passcode that coaches hold; ten wrong tries lock the page
  for ten minutes
- **Rotate at**: change Settings!B3 on the team sheet, then update this store

### FASTMAIL_API_TOKEN
- **Grants**: Full Fastmail JMAP access (mail, contacts, calendars, files, settings)
- **Domain**: 907.life (business plan)
- **Used by**: aerc, Claude Code JMAP scripting (via env var), poplar
  corpus harvest
- **Rotate at**: Fastmail > Settings > Privacy & Security > App Passwords
- **History**: 2026-07-19 the stored value had gone stale (JMAP 401); re-anchored from the
  1Password Fastmail item's `api access` field via secret-set.sh (1Password has since left
  the workstations). If it goes stale again, re-anchor after any Fastmail-side rotation.

### FASTMAIL_DAV_PASSWORD
- **Grants**: Fastmail app password with mail, calendar, and contacts access (IMAP, SMTP,
  CalDAV, CardDAV)
- **Used by**: household-it's Fastmail reads (`scripts/vandelay-run.sh`, `scripts/imap-sweep.sh`,
  `scripts/dry-run.sh`) until Fastmail closes; vdirsyncer and its `fastmail-dav-password` helper are
  retired (2026-10-22)
- **Rotate at**: Fastmail > Settings > Privacy & Security > App Passwords
- **History**: minted 2026-10-13 and received on pavilion, replacing the loose
  `~/.config/fastmail/fastmail-dav-token.age` the helper read before. Revoke the old app
  password and delete that loose file once thinkpad-x1 pulls this and runs
  `sync.sh --local`.

### FASTMAIL_OPERATOR2_PASSWORD
- **Grants**: the second operator's Fastmail app password "Migration", with IMAP and DAV
  access to his mailbox, contacts, and calendars
- **Used by**: the self-hosting mail migration (Pass 5's rehearsal import, Pass 6's sweeps)
- **Rotate at**: created by Geoff as the account's admin, in the member's own Fastmail
  settings (Privacy & Security). Revoke it once the Fastmail account closes after cutover
- **History**: received on pavilion 2026-10-20; IMAP, CalDAV, and CardDAV logins pass

### FASTMAIL_OPERATOR2_API_TOKEN
- **Grants**: the second operator's Fastmail API token "Migration": JMAP read and write on
  his mail, contacts, and masked email, plus sending (`submission`); not read-only
- **Used by**: the self-hosting mail migration (Pass 5's size and mask counts) and, later,
  his masked-address work
- **Rotate at**: created by Geoff as the account's admin, in the member's own Fastmail
  settings (Privacy & Security). Revoke it once the Fastmail account closes after cutover
- **History**: received on pavilion 2026-10-20; its JMAP session is his account

### SPAMHAUS_DQS_KEY
- **Grants**: queries to Spamhaus's free Data Query Service (the `zen` and `dbl` blocklists
  through `<key>.<zone>.dq.spamhaus.net`), for non-commercial use, renewing yearly
- **Used by**: the self-hosting mail server ward (Stalwart's blocklist checks, a `File`
  secret on the host) and the household-it dry run's `spamhaus-dqs` row
- **Rotate at**: the Spamhaus Customer Portal (login in Geoff's Proton Pass), Products >
  Blocklists via DNS Query > Generate a new Query key; then `secret-receive SPAMHAUS_DQS_KEY`.
  A new key takes several minutes to answer
- **History**: received on pavilion 2026-10-21 in the Pass 5 sitting, rotated twice the same
  day after a copy reached chat; the dry run's test point answers `127.0.0.4`

### TEST_YAHOO_ADDRESS
- **Grants**: nothing on its own; the address of the throwaway Yahoo Mail test account
- **Used by**: the self-hosting Pass 5 rehearsal's delivery tests, which send to it and read
  it through Yahoo webmail in Claude's Chromium profile
- **Rotate at**: not rotated; the account's login is in the `Test accounts` vault
- **History**: stored from the Proton Pass item 2026-10-21 (now in `Test accounts`); it replaces the plan's Gmail test
  account on Geoff's ruling (Google's sign-up needs a smartphone)

### TEST_YAHOO_PASSWORD
- **Grants**: the Yahoo test account's sign-in password; two-step verification texts Geoff's
  phone, so a new browser sign-in needs him
- **Used by**: the Pass 5 rehearsal's webmail sign-in in Claude's Chromium profile. Yahoo
  withholds app passwords from new accounts, so no IMAP or SMTP use
- **Rotate at**: Yahoo > Account security > Change password, then the `Test accounts` vault item
  `login.yahoo.com`, then store it again from the vault
- **History**: stored 2026-10-21. A fragment of the first password reached that session's
  transcript, because `~/.local/secrets` is written unquoted and the value held shell
  separators. Geoff changed it the same day to letters and digits only, which keep the file
  loadable until the writer quotes values

### IMMICH_PIKAPODS_API_KEY
- **Grants**: an Immich API key on the PikaPods instance at photos.907.life, minted from
  Geoff's admin account with full permissions
- **Used by**: the hetzner-mail-host initiative, to read library statistics and later to
  drive the Immich migration off PikaPods
- **Rotate at**: photos.907.life, Account Settings > API Keys; then
  `secret-receive IMMICH_PIKAPODS_API_KEY`
- **History**: received on pavilion 2026-10-17 with `secret-receive`. Revoke it in Immich and
  drop it from the store once the migration retires the PikaPods instance.

### GITHUB_APP_ID / GITHUB_APP_INSTALLATION_ID / GITHUB_APP_PRIVATE_KEY_B64
- **Grants**: cairn-cms GitHub App — `Contents: Read & write` on glw907/ecnordic-ski and
  glw907/907-life. Used to mint short-lived installation tokens that commit markdown to
  `main` (committer = `cairn-cms[bot]`, author = the editor).
- **App ID**: 3847496 (GitHub App "cairn-cms", owner glw907)
- **Key encoding**: `GITHUB_APP_PRIVATE_KEY_B64` is the RSA PEM base64-encoded single-line
  (the registry is line-parsed; multi-line PEM would break it). Decode with `atob()` in the
  Worker before handing to `@octokit/auth-app`.
- **Used by**: cairn-cms admin Worker (ecxc) — wired in Pass A. The old 907-life worker used it until the 907-rebuild retirement (2026-11-07).
- **Rotate at**: https://github.com/settings/apps → cairn-cms → Private keys (generate new,
  base64 it, update values.age, re-run sync.sh). Revoke old key in the same screen.

### GOOGLE_SA_KEY_B64
- **Grants**: Google Sheets/Drive API as `ecxc-sheets@ecxc-registrations.iam.gserviceaccount.com`
  (GCP project `ecxc-registrations`, owned by geoff@907.life). Editor on the ECXC registration
  roster spreadsheet only ("Talkeetna Camp Registrations", ID in ecxc-ski's `wrangler.toml`
  as `REGISTRATION_SHEET_ID`).
- **Key encoding**: the service-account JSON key file, base64-encoded single-line
  (values.age is line-parsed). Decode with `atob()` in the Worker.
- **Used by**: the `ecxc` Worker's registration forms (Sheets `values.append` per
  submission; added by the registration-forms pass, 2026-07-13).
- **Rotate at**: `gcloud iam service-accounts keys create <file> --iam-account=ecxc-sheets@ecxc-registrations.iam.gserviceaccount.com --project=ecxc-registrations`,
  then `secret-set.sh GOOGLE_SA_KEY_B64 --b64-file <file>`, `sync.sh --worker ecxc`, delete
  the file and the old key (`gcloud iam service-accounts keys list/delete`). No loose copy
  lives on disk; GCP IAM is the mint-a-new-key origin.

### GOOGLE_WORKSPACE_CLI_CLIENT_ID / GOOGLE_WORKSPACE_CLI_CLIENT_SECRET
- **Grants**: nothing by themselves; the Desktop OAuth client `gws-thinkpad-x1` in GCP project
  `gws-personal` (id `gws-personal-508705`, owned by geoff@907.life). `gws auth login` uses the
  pair to mint a user token stored encrypted in `~/.config/gws/`; that token carries Docs and
  Drive scopes as geoff@907.life. Consent screen is External/Testing with geoff@907.life as the
  only test user, so the refresh token expires after 7 days and `gws auth login` re-runs.
- **Used by**: `gws` (Google Workspace CLI) from Claude Code sessions, personal Google Docs
  formatting work (2026-09-14). `gws` reads both names straight from the environment.
- **Rotate at**: console.cloud.google.com → gws-personal → Google Auth Platform → Clients →
  gws-thinkpad-x1 (reset secret or create a new Desktop client), then `secret-receive` each
  value. Delete `~/.config/gws/client_secret.json` if a downloaded copy exists.

### MUSIC_R2_RO_ACCESS_KEY_ID / MUSIC_R2_RO_SECRET_ACCESS_KEY
- **Grants**: R2 API token `ws-r2-music-ro` (id `1de499ec...`; "Claude Code ThinkPad X1"
  until 2026-10-18): Object Read only, scoped to bucket `music-library` only. Deliberately
  read-only: the workstation mirror pull (`music-pull`, Task 8) can never delete or overwrite
  the bucket, which has been the library's only copy since musicbox was deleted on 2026-10-17.
- **Used by**: the workstation's `music-pull` script (`rclone copy` of `library/` to
  `~/Music`).
- **Rotate at**: My Profile > API Tokens (user-owned today; its replacement is account-owned
  under the API token scheme in `~/.claude/docs/cloudflare-estate-inventory.md`). Mint it scoped
  identically, then `secret-set.sh` both halves.

---

### PHONEBOOK_PHONE_ADMIN_KITCHEN
- **Grants**: web UI admin login on both Yealink T54Ws, kitchen (192.168.1.181) and office
  (192.168.1.118), which share one password (Geoff, 2026-10-07). Received through
  `secret-receive`; the name predates learning the office phone shares it. Used by the phonebook project's conductor to drive
  the phone's web UI (exports, provisioning URL) without a password in the transcript, and by
  `~/Projects/phonebook/scripts/yealink/yealink.sh`, which hands it to curl on stdin for the
  Action URI reboot, reprovision, and status commands.
- **Scope**: local only. Phase 2 of `~/Projects/phonebook` may also serve a phone admin password
  as a Worker secret; that will be its own entry.
- **Rotation**: change it in the phone's web UI (Security), then `secret-receive` the new value.

### PHONEBOOK_PHONE_USER
- **Grants**: web UI login as the `user` account on the household Yealink T54Ws. Generated
  2026-10-27 (24 random alphanumerics) in Pass 4's pre-flight; it replaces the factory `user`
  password whose warning triangle shows on both phones.
- **Constraints**: the `phonebook` Worker holds it as the secret `PHONE_USER_PASSWORD` (put
  2026-10-27) and substitutes it into the household profile `y000000000096.cfg` only when serving
  it; it never reaches D1, git, or a log.
- **Rotation**: generate a new value with `secret-set.sh PHONEBOOK_PHONE_USER --stdin`, put it as
  `PHONE_USER_PASSWORD`, then reprovision both phones.

### VOIPMS_API_USERNAME / VOIPMS_API_PASSWORD
- **Grants**: the voip.ms REST/JSON API (`https://voip.ms/api/v1/rest.php`) for Geoff's account,
  set up 2026-10-07 for `~/Projects/phonebook` phase 2 (sub-accounts). The username is the
  account login email. The password is the typed **API Password** on the portal's SOAP and
  REST/JSON API page, not the login password and not the page's **Bearer Token**; `rest.php`
  ignores a bearer header (`missing_credentials`). Verified with `getIP`, 2026-10-07.
- **Used by**: the phonebook scripts (`~/Projects/phonebook/scripts/voipms/`), the `phonebook`
  Worker (the secrets `VOIPMS_API_USERNAME` and `VOIPMS_API_PASSWORD`, 2026-10-31), and the
  workstation's `voipms-sms`, which sends and reads texts on 907-277-9397 (2026-10-29). The scripts
  read the pair from `~/.local/secrets` as data.
- **Constraints**: the API answers only allow-listed IPs: orpheus (2.31.61.237) and, while Geoff
  keeps it, the home address. The Worker and the phonebook scripts send a multipart POST through
  the `voipms.907.life` relay on orpheus, so credentials stay out of URLs and logs; pass them to
  curl through `-K -` on stdin. `voipms-sms` stays direct and stops working if the home address
  leaves the allow list. `getSubAccounts` returns SIP passwords, so never print its output.
- **Rotation**: type a new API Password, click Save API Password, then `secret-receive
  VOIPMS_API_PASSWORD`.
- **When the API answers `invalid_credentials`**: compare both values with Geoff's voip.ms item in
  Proton Pass (`claude-pass`) before touching the portal. On 2026-10-27 the stored username was
  the retired fastmail.com login; the login is now `voip@m.907.life`, and the API password was
  re-set the same day.

### VOIPMS_RELAY_KEY
- **Grants**: the `voipms.907.life` relay on orpheus (`~/Projects/household-it`, `roles/caddy`), which
  forwards a `POST` to `/api/v1/rest.php` carrying this key as a `Bearer` token to voip.ms from
  orpheus's fixed address. Every other request gets a 404. Generated 2026-10-31 as 32 random hex
  bytes by the voicemail and rings pass.
- **Used by**: the `phonebook` Worker (the secret `VOIPMS_RELAY_KEY`), the phonebook scripts
  through `scripts/voipms/lib.sh`, and `secrets/render.sh orpheus`, which writes
  `/etc/servers/voipms-relay.env`.
- **Constraints**: exactly 64 lowercase hex characters; `render.sh` and both Caddy install scripts
  refuse anything else. Copy in Proton Pass: the `VOIPMS_RELAY_KEY` item in `Infrastructure`.
- **Rotation**: `openssl rand -hex 32 | secret-set.sh VOIPMS_RELAY_KEY --stdin`, keeping the
  trailing newline. Update the Pass item, run `scripts/apply.sh orpheus --apply` (Caddy reads the
  key only at start, so the install restarts it), then put the Worker secret. A host other than
  the one that set it runs `secret-set.sh --sync` first.

### PHONEBOOK_VOICEMAIL_PIN
- **Grants**: the PIN of the household voip.ms voicemail mailbox `1001` (`Household`), for
  `~/Projects/phonebook` Pass 4 (`scripts/voipms/mailbox.sh create`, which generates it).
- **Constraints**: four digits, the length the portal's voicemail form states ("Password (4
  digits)"); a six-digit value gets `invalid_password`. `skip_password` is on, so a household
  phone dialing `*97` skips it; a call through the DID still asks for it. Mailbox created
  2026-10-27.
- **Rotation**: `setVoicemail` with a new value, after storing it here first.

### PHONEBOOK_SIP_OFFICE
- **Grants**: SIP registration for the voip.ms sub-account `543625_office` (id 857310), the office
  T54W's line. Generated 2026-10-26 (24 random alphanumerics) by `conductor-phonebook` and set on
  the sub-account through `createSubAccount`; international calls are locked on it.
- **Constraints**: the `phonebook` Worker holds it as the secret `SIP_PASSWORD_OFFICE` (put
  2026-10-26 in the automation pass's sitting) and substitutes it into the office phone's cfg only
  when serving it; it never reaches D1, a stored hash, or a log.
- **Rotation**: generate a new value with `secret-set.sh PHONEBOOK_SIP_OFFICE`, set it with the
  voip.ms API's `setSubAccount`, then redeploy the Worker secret and reboot the phone.

### PHONEBOOK_SIP_PHONE2
- **Grants**: SIP registration for the voip.ms sub-account `543625_phone2`, internal extension
  102, internal caller ID name `Kitchen`, mailbox 1001, international locked. Created 2026-10-28
  by `~/Projects/phonebook/scripts/voipms/subaccount.sh create phone2` (Pass 4), for the kitchen
  T54W.
- **Constraints**: the `phonebook` Worker holds it as the secret `SIP_PASSWORD_PHONE2` (put by
  the same script) and substitutes it into the assigned phone's cfg only when serving it; it never
  reaches D1, a stored hash, or a log.
- **Rotation**: `subaccount.sh rotate phone2` sets a new value on voip.ms and the Worker; then
  reprovision the phone that holds it.

### PHONEBOOK_SIP_PHONE3
- **Grants**: SIP registration for the voip.ms sub-account `543625_phone3` (id 857838), the
  household's first spare: no extension, mailbox 1001, international locked. Created 2026-10-28
  by `~/Projects/phonebook/scripts/voipms/spare.sh create phone3` (Pass 4).
- **Constraints**: the `phonebook` Worker holds it as the secret `SIP_PASSWORD_PHONE3` and
  substitutes it into a phone's cfg only once "Add a phone" assigns the spare; it never reaches
  D1, a stored hash, or a log. voip.ms keeps a hidden caller ID name on it (`Kitchen`,
  `enable_internal_cnam` 0).
- **Rotation**: `spare.sh` rotates a spare's password when a phone gives it back; or
  `subaccount.sh rotate phone3`, then reprovision the phone that holds it.

### PHONEBOOK_SIP_TESTLINE
- **Grants**: SIP registration for the voip.ms sub-account `543625_testline`, internal extension
  109, internal caller ID name `CID-TESTLINE`, international locked, no DID. Created 2026-10-26 by
  `~/Projects/phonebook/scripts/voipms/subaccount.sh testline` (24 random alphanumerics).
- **Constraints**: only the phonebook `testline` wrapper reads it, rendering it into a 0600 file
  under `$XDG_RUNTIME_DIR/phonebook/testline/` for one test and removing it after. Registers to
  `seattle1.voip.ms`, the office line's server.
- **Rotation**: generate a new value with `secret-set.sh PHONEBOOK_SIP_TESTLINE`, then set it with
  the voip.ms API's `setSubAccount`.

### PHONEBOOK_ACCESS_CLIENT_ID / PHONEBOOK_ACCESS_CLIENT_SECRET
- **Grants**: the Access service token `phonebook-automation` (id `0ecd00bf-f3cb-44af-ac2f-4cf37e72ecce`,
  8760h, expires 2027-10-27), sent as `CF-Access-Client-Id` and `CF-Access-Client-Secret`. Its
  only policy is a Service Auth (`non_identity`) policy on the `phonebook` Access app that includes
  this token alone. The Worker pins the client ID in `ACCESS_AUTOMATION_CLIENT_ID` (passed by
  `scripts/cloudflare/deploy.sh`) and records the actor as `automation`, with full web-app write
  access. Created 2026-10-26 by `~/Projects/phonebook/scripts/cloudflare/service-token.sh`.
- **Constraints**: read by name by the phonebook nightly and gate runs and `phone-check`; never by
  a unit that sources the secrets file.
- **Rotation**: delete the token in Access, run `service-token.sh` again (it creates the token and
  policy and stores both halves), then redeploy with `deploy.sh` so the Worker pins the new ID.

### CF_CI_PHONEBOOK_TOKEN
- **Grants**: Cloudflare account-owned token `ci-phonebook` (id `6401c13e...`). Individual Workers
  Editor on the `phonebook` script only, and D1 Write across the account, because D1 Write has no
  per-database scope. A request to another Worker answers 403. No expiry and no IP filter.
- **Used by**: the `CLOUDFLARE_API_TOKEN` Actions secret on `glw907/phonebook`, for
  `.github/workflows/ci.yml`'s deploy job.
- **Minted 2026-10-31** through the API, value unseen. The Worker resource key isn't documented:
  it nests `com.cloudflare.edge.worker.script.<script tag>` under the account resource.
- **Rotation**: inventory rule 6, then `read_secret CF_CI_PHONEBOOK_TOKEN | gh secret set
  CLOUDFLARE_API_TOKEN -R glw907/phonebook`.

### CF_CI_CAIRN_CATALOG_R2_RW_TOKEN, CF_CI_CAIRN_CATALOG_PROVING_R2_RW_TOKEN
- **Grants**: Cloudflare account-owned tokens `ci-cairn-catalog-r2-rw` (id `29a62de6...`) and
  `ci-cairn-catalog-proving-r2-rw` (id `e79d4ecb...`). Each has R2 object read and write on one
  bucket, `cairn-catalog` or `cairn-catalog-proving`. The proving token answers 403 on the other
  bucket. No expiry and no IP filter. Each has an S3 pair stored as `_KEY_ID` (the token id) and
  `_SECRET` (the SHA-256 of the token value).
- **Used by**: the `R2_ACCESS_KEY_ID` and `R2_SECRET_ACCESS_KEY` secrets of the `catalog` and
  `catalog-proving` environments on `glw907/cairn-cms`, for the theme catalog's publish job.
- **Minted 2026-11-14** through the API, values unseen.
- **Rotation**: inventory rule 6, then `gh secret set --env` both halves of the pair on stdin.

### CF_CI_CAIRN_DEMOS_TOKEN, CF_CI_CAIRN_DEMOS_PROVING_TOKEN
- **Grants**: Cloudflare account-owned tokens `ci-cairn-demos` (id `97e6213d...`) and
  `ci-cairn-demos-proving` (id `1c3b21c1...`). The first is Individual Workers Editor on `cairn-demo-waymark` and, since 2026-11-14,
  `cairn-demo-pennant`; the second on `cairn-demo-proving` alone. No expiry and no IP filter. A `wrangler deploy`
  whose config names the custom domain fails with code 10084, so the deploy config carries no
  `routes` entry; the domain stays attached.
- **Used by**: the `CLOUDFLARE_API_TOKEN` secret of the `catalog` and `catalog-proving`
  environments on `glw907/cairn-cms`, for the publish job's demo deploys.
- **Minted 2026-11-14** through the API, values unseen. A new theme's demo Worker needs its script
  added to `ci-cairn-demos`, which takes a temporary token.
- **Rotation**: inventory rule 6, then `gh secret set CLOUDFLARE_API_TOKEN --env <environment>`.

### ROUTER_ADMIN_PASSWORD / ROUTER_SSH_KEY_B64
- **Grants**: full control of the house router, a GL.iNet Flint 2 (GL-MT6000) on OpenWrt. The
  password signs `root` in to the router's web page, which answers on the household network
  alone. The key is the Ed25519 key that household-it's `scripts/router/` scripts sign in over
  SSH with; SSH refuses passwords. Minted 2026-11-13 by the router pass. Local only: no Worker
  and no server reads either.
- **Rotate**: store a new value with `secret-set.sh`, update the `Router (Flint 2)` item in the
  `Infrastructure` vault, then run `scripts/router/apply.sh --apply` in household-it. For the
  key, put the new public half in `scripts/router/config/authorized_keys` first and apply with
  the old key.

### ROUTER_WIFI_WARWICK / ROUTER_WIFI_DEVICES / ROUTER_WIFI_GUEST
- **Grants**: a place on the household Wi-Fi (`Warwick`), the isolated network for devices
  (`Warwick-Devices`), and the guest network (`Warwick-Guest`). Minted 2026-11-13. The router
  holds them through `scripts/router/render.sh`, and each has an item in the `Infrastructure`
  vault. Local only.
- **Rotate**: store a new value, update the vault item, run `scripts/router/apply.sh --apply`,
  then rejoin every device on that network. The desk phones take the `Warwick` value through
  their web pages.

### DISCOGS_TOKEN
- **Grants**: read access to the Discogs API as Geoff's account: artist and release data and their images. The
  pavilion music library's artist photo fill reads it. Generated 2026-11-24 by Geoff as a Discogs personal access
  token. The vault item is `Discogs token (music library)` in `Infrastructure`.
- **Rotate**: generate a new token at Discogs Settings > Developers, run `secret-receive DISCOGS_TOKEN`, and update
  the vault item.

### SPOTIFY_CLIENT_ID, SPOTIFY_CLIENT_SECRET
- **Grants**: the client-credentials sign-in of Geoff's Spotify developer app (Development Mode, owned by his Premium
  account) for the music library: catalog reads such as artist images and album search. dubplate's picture-source
  work probes it and records fixtures (`~/Projects/dubplate/docs/specs/2026-12-09-intake-web-and-pictures.md`).
  Received 2026-12-10 through `secret-receive`.
- **Rotate**: rotate the client secret in the Spotify developer dashboard, then run `secret-receive SPOTIFY_CLIENT_SECRET`.

### ROUTER_MONITOR_TOKEN
- **Grants**: the right to post reports to the monitor Worker's `/router/report` route. The home
  router sends it as a header from its upkeep job. Minted 2026-11-14 by the router-upkeep pass:
  32 random bytes in hex (`openssl rand -hex 32`). The vault item is `Router (Flint 2) monitor
  token` in `Infrastructure`.
- **Rotate**: store a new value with `secret-set.sh`, update the vault item, run
  `scripts/router/apply.sh --apply` in household-it, then `cloudflare/deploy.sh monitor`.


## age Key Details

- **Algorithm**: X25519 (age native)
- **Public key**: age197mcd2m3z90t49n9t5v3ujjntw7krfkw5y9sjfc545v28qvezugshg7jgk
- **Private key storage**: Proton Pass > `Age key` vault > "Age key (workstation)"
  (the only item in that vault), plus a paper copy checked 2026-10-19 against the recipient
  with `age-keygen -y`. Each host reads it with its own agent token (`pavilion-scripts`, later
  `thinkpad-scripts`; viewer role on that vault only). The ASC age key stays in its own key
  file; Geoff restores it by hand from Proton Pass when that file is missing.
- **No persistent copy of THIS store's key on disk** — it is fetched through `ws-pass-key` at
  decrypt time and cached only in tmpfs. (The separate ASC project key at
  `~/.config/age/asc-key.txt` is a different key for a different store and does live on
  disk, mode 600, by that project's own design.)
