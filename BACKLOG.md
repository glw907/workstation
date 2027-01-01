# BACKLOG

> Project issue tracker, grouped by when work happens. `/log-issue` files an item and
> `standards:backlog-sweep` checks it against the code. Closed items are in `BACKLOG-ARCHIVE.md`.
>
> Every open item ends with one `Placement:` line that matches its section: `now`, `milestone
> <name>`, `on touch <path>`, `trigger <event>`, or `unplaced`. File a new item under `## Unplaced`
> unless its placement is plain, and number it past the highest id here and in the archive. Close
> an item by moving it to the top of `BACKLOG-ARCHIVE.md`.

## Now

Live defects, worked before the next milestone.

- [ ] **#207** Read Navidrome's new integer scan time in `artist-photos` `#bug` `#workstation` *(2026-12-27)*
  `bin/.local/bin/artist-photos:531` (`parse_scan_time`) calls `.strip()` on Navidrome's `last_scan_at`, which the installed Navidrome now stores as an integer, so `artist-photos.service` stops with an `AttributeError`. Until it's fixed, no new artist gets a photo. Accept an integer as well as the old text, check its unit (seconds, milliseconds, or nanoseconds) against the live database, and add a test for it. Seen on pavilion on 2026-12-27, the first run after the move to Dakota.
  Placement: now.

- [ ] **#205** Keep Claude's background service out of the command pool `#bug` `#workstation` `#initiative:dev-speed` *(2026-12-26)*
  A pooled command that has to start the service (`claude --bg` with none running) leaves it in that command's `claude-cmd-*` scope. The service and every background session then share one command's cap, 10.3 GB and 2 GB of swap on pavilion. Seen on 2026-12-26 when `claude-task-launch` launched `pair-test`; its seven processes were moved into `claude-daemon-moved.scope` under `app.slice` by hand. The shared-workstation spec listed this as not tested and keeps Claude's own processes out of the pool.
  Placement: now.

- [ ] **#164** Hand the daisyUI Blueprint MCP server only its two values, from a pinned version `#bug` `#security` `#workstation` *(2026-12-06)*
  `bin/.local/bin/daisyui-blueprint-mcp:8` sources all of `~/.local/secrets`, whose lines export every name, then `exec npx -y daisyui-blueprint@latest` at `:12`. Every Claude session therefore starts an unpinned npm package that holds all 123 secrets. Read the two values in a subshell, as `blogdeploy` reads its token (`bash/.bash_blog_functions`), and pin the package to a version the vendor rules accept. Found by the security review of workstation pull request 324.
  Placement: now.

- [ ] **#163** Give pavilion's nightly cairn health sweep a `cairn` to run `#bug` `#workstation` *(2026-12-06)*
  `cairn-tripwire.service` fails each night on pavilion with status 127, because `bin/.local/bin/cairn-tripwire:22` runs `$HOME/.local/bin/cairn`, which doesn't exist there; the last failure was 2026-12-06 00:05. Until it's fixed, no health sweep of Geoff's registry runs on that host. Install the `cairn` command where the script looks (or point the script at where it lives), and check thinkpad-x1 too. Found by the secrets-env round's spec writer.
  Placement: now.

- [ ] **#89** Let a worktree-isolated session run compound shell commands that touch no git `#improvement` `#workstation` *(2026-11-13)* *(swept 2026-12-03)*
  Moved from cairn-cms #250 (Geoff, 2026-11-13). Claude Code's worktree guard refused `cmd && cat file`, `sed -i`, a heredoc script that mentioned git in its text, `cairn-run-gate 'bash <script>'`, and a write to the pass clock file under the git dir, in cairn-cms's `tool-gates` run and all four `cairn-implementer` dispatches, with "cannot be shown not to be git". Each recovered by splitting the command or using the Edit tool. The refusal names no token, so a session can't tell which part tripped it. Fix candidate: a settings or hook change that allows a command whose text carries no `git` word and no path under the git dir, or a feedback report asking the guard to name the matching token.
  The trigger fired on 2026-12-05: the guard refused `waiting-rows`'s `old` export (a `git archive | tar` into a temporary folder, for done items 3 and 4 of the process-bugs spec), so the task listed both unmet and Geoff's session ran them by hand (workstation pull request 318). Any done item that runs a check against `origin/main`'s script hits it.
  Placement: now.

## Milestones

In the order they run. A milestone's spec sweeps its items at design.

1. `claude-config-alignment`: Bring the workstation's Claude Code configuration into line with documented practice, before anything else about how work runs here changes.
2. `dev-speed`: Cut the time from approved design to merged change, with every quality gate still running.

### claude-config-alignment

- [ ] **#115** Decide whether the monthly review skips a month with no recorded miss `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-11-22)* *(swept 2026-12-04)*
  What is left after workstation pull request 371, which reworked the review to read feeds, `/doctor`, and misses every month. Claude proposed on 2026-11-22 that a month with no recorded miss be skipped, and Geoff has not ruled on it. The light lane spec leaves it out.
  Placement: milestone claude-config-alignment.
### dev-speed

- [ ] **#10** Give cairn-run-gate per-leg timing in its run records `#improvement` `#workstation` `#initiative:dev-speed` *(2026-10-14)* *(swept 2026-12-03)*
  Record each leg's start and end in `cairn-run-gate`'s gate rows (`bin/.local/bin/cairn-run-gate:221-222`), so dev-speed can see which leg costs the time. Deferred by Geoff's triage of cairn-cms PR #114 (2026-10-11). Shares the row writer with #119.
  Placement: milestone dev-speed.

## On touch

Each item fires when a task changes the path it names, or when the event it names happens.

- [ ] **#208** Have check-drift report a pavilion timer that's switched off `#improvement` `#workstation` *(2026-12-27)*
  Nothing in `bin/.local/bin/check-drift` or `bluefin/bootstrap.sh` names `music-backup.timer`, `artist-photos.timer`, or `claude-respawn-idle.timer`. The move to Dakota left all three off, and no check noticed; a comparison with the old system's backup found them. Left alone, the next reinstall stops the nightly music backup the same way. Have the bootstrap enable them on pavilion and check-drift report any that are off.
  Placement: on touch `bin/.local/bin/check-drift`.

- [ ] **#206** Stop asking for a pull request on a small change Geoff approved in chat `#improvement` `#workstation` *(2026-12-27)*
  A session opened household-it pull request 76 for two mail-sorting rules Geoff had already approved in chat, then planned a second for two more. He said neither needed one (2026-12-27). Two lines ask for it. `claude/.claude/skills/mail-tend/SKILL.md:84` says "A rule change takes a pull request" and overrides "Light work", which these changes meet: his household, him in the session, no change to sign-in or secrets. "Direct changes" in `claude/.claude/skills/building-from-specs/SKILL.md` allows one commit only and bars any change but wording in a path that runs unattended. Left alone, each small mail rule costs him a needless approval. Let a mail rule he approved in chat land as "Light work", and check the other house skills for the same line.
  Placement: trigger Geoff next updates the workstation's rules or skills.

- [ ] **#201** Have a task's `Files:` line cover what reads a file the task moves or matches `#improvement` `#workstation` *(2026-12-24)*
  Three tasks of the cairn-cms setup-local chain missed a file at planning. `writing-a-spec.md:86` says what a `Files:` glob covers and not the readers of a deleted or reworded thing: pull request 481's search for `npm install` covered three folders and missed `scripts/gate/grade.mjs`, and 482 missed two scripts that read a deleted file, and a `BACKLOG.md` path the gate checks that the spec barred the task from editing. Left alone, a task stops as a draft or breaks a later run. Found in glw907/cairn-cms pull requests 477, 481, and 482, under `## Planning misses`.
  Placement: on touch `claude/.claude/skills/building-from-specs/references/writing-a-spec.md`.

- [ ] **#200** Let the chain closeout take a spec whose tasks build in two repos `#bug` `#workstation` `#initiative:claude-config-alignment` *(2026-12-22)*
  `merged_tasks` in `bin/.local/bin/claude-chain-closeout` looks for every task in the one `--repo`, so it refuses a spec that builds in two repos and the session writes the records by hand. Found closing the light lane spec (household-it and workstation).
  Placement: on touch `bin/.local/bin/claude-chain-closeout`.

- [ ] **#199** Point the Dakota move card's repo fixes at "Light work" `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-12-22)*
  The line in `bluefin/DAKOTA-MOVE.md` that starts "A fix the repo needs during move step 7" sends fixes through "Direct changes", which is narrower than "Light work", so a light fix would wait for task 6. Found by task `light-work` (workstation pull request 372).
  Placement: on touch `bluefin/DAKOTA-MOVE.md`.

- [ ] **#187** Move the model pins from Opus 5.5 and Sonnet 5.5 to 5.6 `#improvement` `#workstation` `#initiative:monthly-model-review` *(2026-12-21)*
  The `opus` and `sonnet` aliases resolve to 5.6 since Claude Code 2.1.354, so builders run on 5.6 while reviewers stay on 5.5. Thirteen agents pin `claude-opus-5-5`: `cairn-register-editor` and `prose-voice-reviewer` here, eight in glw907/standards, `docs-fact-checker` and `engine-triage` in cairn-cms, and `poplar-reviewer` in poplar.
  Also here: `bin/.local/bin/cairn-docs-cycle:55`, `bin/.local/bin/survey-writing-review:31`, `MODELS` in both `evals/run_evals.py` files (`building-from-specs` and `survey`) with `tests/test_run_evals.py:14`, and "Model pins" in `claude/.claude/docs/claude-tooling.md`. Keep existing prompts, and change one only where a 5.6 problem shows (<https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-6>).
  It waits because the chains-streamline chain reviews every task with `diff-reviewer`, and its last task edits and runs the `building-from-specs` runner.
  Placement: trigger the chains-streamline chain's `word-ceilings` task merges.
- [ ] **#181** Close the claude-pass inventory's open redaction gaps `#improvement` `#workstation` `#initiative:credential-hygiene` *(2026-12-18)*
  Geoff accepted these when he merged PR #345 (the `inventory` subcommand of `bin/.local/bin/claude-pass`), whose review listed them. Open findings: a short secret blanks every value holding it (two titles and one URL are blank now); secrets of non-login items are not compared; pass-cli's stderr is kept until exit. Accepted gaps: each item is compared only with its own secrets, so another item's password in a title or folder name passes; text field and note values are not treated as secrets; fragments under six characters are not matched. Security lows: other-script digits and letter-like separators defeat the fold; vault names are not compared; `Bash(claude-pass find *)` prints titles unchecked; `docs/research/2026-12-17-proton-pass-cleanup.md` publishes per-vault item counts; a `pass-cli login` crash may log the token. Left alone, a password typed into the wrong field can reach `~/.local/state/credential-hygiene/inventory.jsonl` (mode 600).
  Placement: on touch `bin/.local/bin/claude-pass`.
- [ ] **#180** Put a move card's long first-boot commands in a script `#improvement` `#workstation` *(2026-12-17)*
  At Dakota move step 5 Geoff had to type the `claude --name dakota-move --permission-mode auto --disallowedTools ...` line by hand on the fresh laptop, and the resume line and the log's miss notes are as long. The next fresh-install card puts them in a script on the stick's `PROBE` partition (or one short `curl` from the repo), so the owner types one short command. `bluefin/DAKOTA-MOVE.md` step 5 and its resume lines are the model.
  Placement: trigger the next fresh-install card is written.
- [ ] **#176** Read the static host name for the GDM drop, and probe sudo once per setup `#improvement` `#workstation` *(2026-12-16)*
  `bluefin/bootstrap.sh:250` and `bin/.local/bin/check-drift:312` pick the auto-login GDM drop when `hostname` prints `thinkpad-x1`. That is the kernel's name, which DHCP can set on a fresh install with no `/etc/hostname`, so a network that names the machine could choose auto-login, and check-drift would agree. Read `hostnamectl hostname --static` in both. One Dakota `setup` also probes `sudo -k -A true` twice (`run_sudo`, then `bluefin/chrome-setup.sh:32`); with a stale askpass cache and pam_faillock on, that is up to six failed logins. Pass the choice down to `chrome-setup.sh`. Found by the security review of PR #339 (dakota-bootstrap).
  Placement: on touch `bluefin/bootstrap.sh`.
- [ ] **#175** Check the Chrome RPM's signature in `chrome-update` `#improvement` `#workstation` *(2026-12-16)*
  `chrome-update` downloads the Chrome RPM from dl.google.com over HTTPS and unpacks it into the user-owned `/opt/google/chrome` with no `rpmkeys --checksig` against Google's key. A tampered or swapped package would become the browser Claude's tooling drives. Found by the security review of PR #339 (dakota-bootstrap), which runs it from `setup`.
  Placement: on touch `bin/.local/bin/chrome-update`.
- [ ] **#174** Fix two blind spots in check-drift's `/etc` leg `#bug` `#workstation` *(2026-12-16)*
  `etc_pair` in `bin/.local/bin/check-drift` runs `diff` as the user even when `sudo -n true` succeeds, so a root-only file such as pavilion's `/etc/sudoers.d/zz-cleanroom` (0440) reads as "differs" in place of being compared. And on a Classic host with Chrome installed, `check_etc` checks Chrome's policy folder only, so the still-layered Chromium's `/etc/chromium/policies/managed` goes unchecked. Found by the security review of PR #339 (dakota-bootstrap).
  Placement: on touch `bin/.local/bin/check-drift`.
- [ ] **#173** Harden `ws-pass-key`'s key cache path `#improvement` `#workstation` *(2026-12-16)*
  `bin/.local/bin/ws-pass-key:27` defaults the cache to `/dev/shm/.age-key-UID`, a predictable name in a world-writable folder, and `:127` runs `chmod 600 ... || true`, so a failure to secure the file passes silently. Another local user can plant the path; `fs.protected_regular` and `fs.protected_symlinks` block the leak, leaving a denial of service. Move the default under `$XDG_RUNTIME_DIR`, or check `-O` and `! -L` and fail when `chmod` fails. Found by the security review of PR #338 (home-archive).
  Placement: on touch `bin/.local/bin/ws-pass-key`.
- [ ] **#169** Make `vps-conventions` fit the household's Debian servers `#improvement` `#workstation` *(2026-12-07)*
  The skill's description and body speak to "a RHEL-family VPS" (`claude/.claude/skills/vps-conventions/SKILL.md:3`, and `:64`'s `almalinux:10 dnf` package probe). The retired `musicbox` server ran AlmaLinux; orpheus and ward run Debian 13 (`hcloud server describe orpheus`: `debian-13`). dubplate's `CLAUDE.md` sends every systemd and deploy change through this skill, and dubplate 0.8 deploys to orpheus. Say which judgment calls hold on any systemd host and give the Debian forms (apt, `debian:13` probe) where they differ. Found by dubplate's 2026-12-07 plan-ready spec.
  Placement: on touch `claude/.claude/skills/vps-conventions/SKILL.md`.

- [ ] **#165** Give the docs a sourcing form that hands a command only the token it needs `#improvement` `#security` `#workstation` *(2026-12-06)*
  The form `source ~/.local/secrets && command`, in `claude/.claude/CLAUDE.md` "Secrets" and `claude/.claude/docs/bluefin-admin/secrets.md`, exports every secret to the command and to its build tools, because the file's lines carry `export`. `blogdeploy` now uses `NAME="$(. ~/.local/secrets && printf '%s' "$NAME")" command`, which hands over one value. Document that form as the default, and keep the whole-file form for a command that needs several values. Found by the security review of workstation pull request 324.
  Placement: on touch `claude/.claude/docs/bluefin-admin/secrets.md`.

- [ ] **#126** Use the Proton Pass access tokens more effectively `#improvement` `#workstation` *(2026-11-26)* *(swept 2026-11-30)*
  Geoff plans a full design session for this the week of 2026-11-30. An agent token's session lasts two hours, but `claude-pass` and `ws-pass-key` log in and out on every call. That trips Proton's login throttle after about four calls, which is why `check-drift --titles` sleeps 150 s between vaults. Geoff approved reusing a short-lived session (2026-11-26). Also in scope:
  - Allow `agent monitor` alone in `claude-pass`, so the monthly review can read the access log and its reasons.
  - Change the renewal steps in `~/.claude/docs/bluefin-admin/secrets.md` from creating a fresh token to `pass-cli agent renew <name> --expiration 3m`, which keeps the grants.
  - Reconcile the ASC age key restore rule. `secrets.md` says Geoff restores it by hand. `aksailingclub-legacy/CLAUDE.md` and its `scripts/secrets/sync.sh` say Claude restores it through `claude-pass`.
  - Move every token to a one-year lifetime (Geoff, 2026-11-26: "A year is fine for my purposes"). Today each runs 3 months. Renew with `--expiration 1y`, then update `secrets/proton-grants.tsv`, the `ws-pass-key --store` default, and the "three months" lines in `secrets.md` and the `proton-pass` skill.
  Sources: <https://protonpass.github.io/pass-cli/commands/agent/>, <https://protonpass.github.io/pass-cli/commands/personal-access-token>. `bin/.local/bin/claude-pass`, `bin/.local/bin/ws-pass-key`, `bin/.local/bin/check-drift`
  Placement: trigger the Proton Pass token design session.
- [ ] **#119** Record the failed check labels in the `cairn-run-gate` run record `#improvement` `#workstation` *(2026-11-23)* *(swept 2026-12-03)*
  `cairn-run-gate` writes `kind: "gate"` rows to `~/.local/state/cairn-run-gate/runs.jsonl` with the lane string, `exit`, and `outcome`, but no field for which check failed (`bin/.local/bin/cairn-run-gate:221-222`). `check:close` in cairn-cms already prints the failed names (`scripts/checks/run.mjs:199`). A per-gate failure read therefore needs the per-key `/tmp` gate logs, which are overwritten per key and gone on reboot. Carry the labels into the row. Moved from cairn-cms #308 by the reshape's backlog sweep (cairn-cms pull request 265). Placement: the next task that changes `cairn-run-gate`.
  Placement: on touch `bin/.local/bin/cairn-run-gate`.
- [ ] **#113** Drop the deleted `approval-packet` skill from Vale's config `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-11-22)* *(swept 2026-12-03)*
  `vale/.config/vale/.vale.ini:13-16` still names "the approval-packet models" in a comment and globs `**/skills/approval-packet/references/*.md`. The skill is gone, so the glob matches nothing and the comment names a retired word. The `**/*.queue.md` glob stays, since `written-for-people.md` step 2 names pages that way. Left alone, the next retired-words search over `vale/` prints these lines. Found by the first "Retiring the old process" pull request, whose searches leave `vale/` out.
  Placement: on touch `vale/.config/vale/.vale.ini`.
- [ ] **#109** Trim thinkpad-x1's Chromium to what development work needs `#improvement` `#workstation` *(2026-11-21)* *(swept 2026-11-30)*
  Geoff, 2026-11-21: "And Chromium can be cleaned up, so it has only what it needs for development work." Pavilion is done (2026-11-21). Geoff said there, "remove my profile from chromium", and asked for one development profile in its place. Its `Geoff` profile went to the trash, a `Default` profile that takes only the Claude extension replaced it, and `claude/.claude/docs/bluefin-admin/browsers.md` records the one-profile rule and the new policy file.
  Left on thinkpad-x1: the same change. Geoff, 2026-11-21: "I'll want to follow this same process on the thinkpad." The steps are in `bluefin/SECOND-WORKSTATION.md`, "Changes to carry to thinkpad-x1", the 2026-11-21 entry, and `docs/STATUS.md` lists it as an open step.
  Placement: trigger the next session on thinkpad-x1.
- [ ] **#105** Cover the wrappers `claude-block-pass` misses, and bound its run time `#improvement` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  Found by the hook review of pull request 255 (the cc-desk core spec). The hook lets `pass-cli` through behind `ssh host pass-cli ...`, `mise exec --`, `flatpak-spawn --host`, `systemd-run`, `"$(which pass-cli)"`, and `find -exec pass-cli`; `su -c` and `script -qc` are covered (`tests/test_claude_block_pass.py:418-419`). A long line with many separators and no spaces takes quadratic time and can pass the hook's 10 s timeout. Left alone, a session can reach Proton Pass outside `claude-pass` by any of those spellings. `bin/.local/bin/claude-block-pass`
  Placement: on touch `bin/.local/bin/claude-block-pass`.
- [ ] **#104** Cover the `.env` commits and credential lines `claude-secret-guard` misses `#improvement` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  Found by the hook review of pull request 255 (the cc-desk core spec). The hook misses `git add config && git commit` when `config/.env` is untracked, and `.env*` globs. In its credential scan, an allow marker such as `placeholder` skips the whole line, and the assignment rule matches only at the start of a line, so it misses `echo "CLOUDFLARE_API_TOKEN=..." >> .env`. Left alone, a `.env` file or a token can still reach a commit by those routes; the `gitleaks` scan is the one check behind it. `bin/.local/bin/claude-secret-guard`
  Placement: on touch `bin/.local/bin/claude-secret-guard`.
- [ ] **#103** Cover the test commands `claude-tail-guard` misses and fix two rewrite faults `#bug` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  Found by the hook review of pull request 255 (the cc-desk core spec). The hook misses `npm run test`, pytest, `npx vitest`, and `pnpm test`, and grouped commands such as `(npm test; echo $?) | tail`. A comment line can make its rewrite merge two lines, and a rewrite drops a redirect that follows `tail`. Left alone, a gate piped to `tail` still hides its failure in those forms, and a rewritten command can run differently from the one the session wrote. `bin/.local/bin/claude-tail-guard`
  Placement: on touch `bin/.local/bin/claude-tail-guard`.
- [ ] **#102** Cover the staging and merge spellings `claude-git-guard` misses `#improvement` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  The guard misses `git commit -m wip .` (a pathspec commit of the whole tree), pathspec excludes, `xargs -I {} gh pr merge`, and `gh pr --repo o/r merge`, and a fake heredoc start hides every later line from it. The `nice` and `sudo -u` wrappers and `gh --repo o/r pr merge` are handled now. The merge checks apply only in a task session. `bin/.local/bin/claude-git-guard`
  Placement: on touch `bin/.local/bin/claude-git-guard`.
- [ ] **#101** Stop `claude-git-guard` refusing a tags-only forced push and dry runs `#bug` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  Found by the hook review of pull request 255 (the cc-desk core spec). On `main` in a primary checkout the guard refuses `git push --force --tags`, which rewrites no branch, and the dry runs `git add -A -n` and `git commit -a --dry-run`, which stage nothing. The core spec's own live probe uses `git add -A --dry-run`, so the fix keeps one harmless form the guard still refuses, or the probe changes with it. Left alone, a session is refused a harmless command and told to stage by name. `bin/.local/bin/claude-git-guard`, `tests/test_claude_git_guard.py`
  Placement: on touch `bin/.local/bin/claude-git-guard`.
- [ ] **#88** Put a size limit on Node's compile cache in `/tmp` `#improvement` `#workstation` *(2026-11-13)* *(swept 2026-12-03)*
  `/tmp/node-compile-cache` has no size limit and had grown to 3.1G when pavilion's 13.0G per-user `/tmp` quota filled on 2026-11-13, which made every Claude session's Bash fail with EDQUOT (the larger share was cairn-cms backlog #465). `/tmp` is a RAM-backed tmpfs that also holds `/tmp/claude-1000`. Left alone the cache grows back. Options: point `NODE_COMPILE_CACHE` at a disk path outside `/tmp`, or prune it on a timer. Found by session `dotfiles-d8`.
  Placement: trigger the next `/tmp` quota failure.
- [ ] **#71** Bring back the Svelte language server once mise can install it `#feature` `#workstation` `#initiative:workstation-refinement` *(2026-11-11)* *(swept 2026-12-03)*
  Pull request #229 added a local `svelte-lsp` plugin and `"npm:svelte-language-server" = "0.18"` in `mise/.config/mise/config.toml`. On mise 2026.11.6, `mise install` refuses `svelte-language-server@0.18.6` with a trust downgrade for its dependency `svelte@4.2.20`: that release (2025-05-20) has no provenance attestation, and the earlier `svelte@5.0.0` (2024-10-19) has one. `svelte@4.2.19` has none either. 0.18.6 is the newest server, and it depends on `svelte ^4.2.19`. The plugin and the mise line were removed the same day, so `.svelte` files have no server for the `LSP` tool. Restore both from #229 when a server release depends on Svelte 5, or when the owner rules on a version-scoped `trust_policy_excludes` entry for `svelte@4.2.20`. Left alone, sessions in the Svelte repos keep using `grep` for definitions in `.svelte` files.
  Placement: trigger a `svelte-language-server` release that supports Svelte 5.
- [ ] **#68** Require that `cairn-run-gate`'s active marker names a `cairn-run-gate` process `#improvement` `#workstation` `#initiative:workstation-refinement` *(2026-11-10)* *(swept 2026-12-03)*
  `cairn-run-gate` takes any live ancestor as the `CAIRN_RUN_GATE_ACTIVE` marker (`bin/.local/bin/cairn-run-gate` lines 257 to 266), so a top-level `CAIRN_RUN_GATE_ACTIVE=$$ cairn-run-gate` skips the lane lock. Also require that `/proc/<pid>/cmdline` names `cairn-run-gate`. Item #103 tracks the `claude-tail-guard` points.
  Placement: on touch `bin/.local/bin/cairn-run-gate`.
- [ ] **#51** Add the two remaining `claude-block-pass` false positives to its must-allow tests `#improvement` `#workstation` `#initiative:credential-hygiene` *(2026-11-07)* *(swept 2026-12-03)*
  The quoted-separator false positives were fixed in `8e2da9d4`, and the `proton-pass-cli`-after-`cd` question was settled in `71aea7e4`. Two refusals have no fixture yet: a `pgrep -fa 'cairn-cms-cairn-new-1|cairn-pub-cairn-pub-docs-md' | grep -v ...` wait loop, and a `git commit -m` whose message holds "(pass-cli docs". Add both to `tests/fixtures/block-pass-searches.json`. Parse the command into words (`shlex` or `bashlex`) only if quoted-text false positives recur.
  Placement: on touch `bin/.local/bin/claude-block-pass`.
- [ ] **#46** Add Email Sending to `retire-project`'s teardown `#improvement` `#workstation` *(2026-11-01)* *(swept 2026-12-03)*
  Found retiring xcathletes-org. A domain onboarded to Email Sending keeps locked `cf-bounce` records that answer "managed by Email Routing" even with routing off, and disabling the domain under Email Sending removes them. Add Email Sending to step 1's inventory and step 4's teardown, both as dashboard steps in the dry run.
  Placement: on touch `claude/.claude/skills/retire-project/SKILL.md`.
- [ ] **#38** Catch an edit made only in a vendored skill's copy `#bug` `#workstation` *(2026-10-25)* *(swept 2026-12-03)*
  Three commits (`b01f85f`, `8a629f6`, `5296043`) edited `claude/.claude/skills/survey/writing/approval-brief.md` in place, so the next vendor from Survey would have reverted them; the Survey v1.5.0 release found it by hand and took the text back into Survey (glw907/survey#6). `claude-tooling-sync lint` checks manifest shape, licenses, and overlays, never content. Add a check that each vendored skill matches its source at the manifest's `commit`, overlays applied, and fails with the files that drifted. `bin/.local/bin/claude-tooling-sync` (`lint`).
  Placement: on touch `bin/.local/bin/claude-tooling-sync`.
- [ ] **#37** Name the framework version in the register editor's and docs fact-checker's briefs `#improvement` `#workstation` `#initiative:docs-system` *(2026-10-25)* *(swept 2026-12-03)*
  Both agents raised `#lib` imports as defects. They are SvelteKit 3's subpath-import convention, which the migration notes record. The agents' briefs should name the framework version. `claude/.claude/agents/cairn-register-editor.md`, and `docs-fact-checker` in cairn-cms (`.claude/agents/docs-fact-checker.md`).
  The `docs-fact-checker` half belongs in the cairn-cms backlog.
  Record: ~/Projects/initiatives/docs-system/research/2026-10-24-extend-blueprints-batch-4/friction.md (P9)
  Placement: on touch `claude/.claude/agents/cairn-register-editor.md`.
- [ ] **#23** Narrow Vale's `docs/voice` glob to `written-for-people.md` `#improvement` `#workstation` `#initiative:approval-packets` *(2026-10-17)* *(swept 2026-12-03)*
  `vale/.config/vale/.vale.ini:16` globs `**/docs/voice/*.md`, and five of the six files in `claude/.claude/docs/voice/` link into `skills/survey/writing/`. Survey's registers are edited and linted in Survey (`vendored-skills.json`, survey's `_why`), so narrow the glob to `written-for-people.md`. The same edit as #113.
  Placement: on touch `vale/.config/vale/.vale.ini`.
- [ ] **#22** `ci-green` cannot watch a `master` repo `#improvement` `#workstation` `#initiative:approval-packets` *(2026-10-17)* *(swept 2026-12-03)*
  `bin/.local/bin/ci-green` merge-bases against `origin/main`, so `ci-green <sha> --pr <n> --wait` exits 3 ("couldn't find remote ref main") in poplar and dubplate, whose default branch is `master`. Read the default branch from the repo. The pass watched poplar PR 3 with `gh pr checks --watch` instead.
  Placement: on touch `bin/.local/bin/ci-green-lib.mjs`.
- [ ] **#8** PR test CI for dotfiles `#improvement` `#workstation` *(2026-10-14)* *(swept 2026-12-04)*
  **PR test CI for dotfiles.** Add a workflow that runs `bash scripts/check.sh` on `pull_request`. Until it lands, the full-suite home is the local close gate (ruling 11 of the lean pass process spec).
  Placement: on touch `.claude/skills/dotfiles-pass/SKILL.md`.
- [ ] **#57** Run an effort sweep on the 5.6 models with building-from-specs' eval runner `#improvement` `#workstation` `#initiative:monthly-model-review` *(2026-11-10)* *(swept 2026-12-03)*
  For Opus 5.5 and Sonnet 5.5, the effort page says to "Run an effort sweep on your own evals rather than carrying settings over from an earlier model" (<https://platform.claude.com/docs/en/build-with-claude/effort>). The runner exists now, with effort written as literals in `claude/.claude/skills/building-from-specs/evals/run_evals.py` (`:202`, `:431`, `:597`, `:639`, `:661`). The spec-writing round's `grader-fixes` task adds the `--effort` argument. Left: after #187 moves the runner to 5.6, run the suite at two or three levels on Opus 5.6 and Sonnet 5.6, `low` included, since a level doesn't mean the same amount of thinking on 5.6 (<https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6>). `--run` starts its writing sessions on Fable only, so the sweep also needs a model choice for `--run`. Record: `docs/specs/2026-11-01-model-review-subagent-effort-design.md`.
  Placement: on touch `claude/.claude/skills/building-from-specs/evals/run_evals.py`.
- [ ] **#60** Tighten `visual-verifier` to 4.5:1 for a CTA pair in glw907/standards `#improvement` `#workstation` `#initiative:monthly-model-review` *(2026-11-10)* *(swept 2026-12-03)*
  `visual-verifier:30` flags a call-to-action pair under 3:1, while `daisyui-a11y-reviewer:72` uses 4.5:1 for text. Raise the verifier to 4.5:1, WCAG's floor for button labels. The agent lives in glw907/standards, so the edit lands there. Record: `docs/specs/2026-11-01-model-review-open-flags-design.md`.
  Placement: trigger the next change to `visual-verifier` in glw907/standards.
- [ ] **#63** Add a no-argument gate wrapper to cairn-cms and the site repos, and name it in cairn-pass and site-pass `#improvement` `#workstation` `#initiative:monthly-model-review` *(2026-11-10)* *(swept 2026-12-03)*
  `claude/.claude/skills/cairn-pass/SKILL.md:23` and `claude/.claude/skills/site-pass/SKILL.md:30` give the `cairn-run-gate '<string>'` form that `dotfiles-pass` says the worktree guard refuses. Add a no-argument `gate.sh` wrapper to cairn-cms and each site repo the next time its adapter changes, and name it in both skills. Shares its cause with #89. Record: `docs/specs/2026-11-01-model-review-open-flags-design.md`.
  Placement: on touch `claude/.claude/skills/site-pass/SKILL.md`.
- [ ] **#54** Clamp token counts and keep the first turn in `cleanroom`'s transcript cost `#bug` `#workstation` `#initiative:cairn-setup` *(2026-11-09)* *(swept 2026-12-04)*
  `usage_cost` does not clamp negative token counts, and `transcript_totals` lets a later line that reuses a message id replace the real turn, so a transcript the agent can write could lower the dollar figure the cap reads. Both predate the cost-unknown change (glw907/workstation#218), and the agent already holds a simpler path through `cleanroom statusline`. Clamp each count at zero and keep the first line seen for an id.
  Earlier placement: with the next `cleanroom` change.
  Claude Code writes several lines per message id, so keeping the first line could undercount output tokens; keep the largest value of each field instead.
  Placement: trigger the next change to `cleanroom`'s cost or stop logic.
- [ ] **#55** Unit-test `cleanroom`'s `verdict()` directly `#improvement` `#workstation` `#initiative:cairn-setup` *(2026-11-09)* *(swept 2026-12-04)*
  `verdict()` decides when a run stops, and only the live tests in `tests/test_cleanroom_live.py` cover it, which skip when tmux, dbus, the keyring, or `script` is missing. A table-driven test of the four combinations (statusline stale or fresh, transcript advancing or not, priced or not), plus the two caps, would run on every gate.
  Earlier placement: with #54.
  Also prove the dollar cap fires from the transcript alone with a stale statusline (`observe()` takes the larger of the statusline and transcript costs; the live test proves only the time cap): a stale statusline with a transcript cost over `cap_usd` yields `stopped:cost`, in this table. Folded from #56.
  Placement: trigger the next change to `cleanroom`'s cost or stop logic.
- [ ] **#53** Tighten `cleanroom`'s trust edges `#improvement` `#workstation` `#initiative:cairn-setup` *(2026-11-09)* *(swept 2026-12-04)*
  Found in pass 1's whole-branch review (glw907/workstation#215). (1) The sudoers rule's `*` after `~/.dotfiles/` also matches `/` and spaces, so glw907 can run any script under `~/.dotfiles` as `cleanroom`, wider than the "only `_child`" in `bluefin-admin.md`; it adds no privilege, since glw907 owns those files. (2) The probe's `env | cut -d= -f1` item is a six-name denylist; an allowlist of the expected names would test "no workstation variable" directly. (3) The statusline and transcript costs differed by 55% in the last probe ($0.2067 against $0.3209); the cause is untraced, and the caps use the higher figure. (4) `run_child` and `launch` build the same sudo argument list, and `cmd_shell` builds its plan twice. (5) The re-review's notes, all fail-closed: a failed write at a cost stop makes the watcher's `except` call `end_run` a second time and overwrite the ledger cause with `stopped:watcher`; `trusted_dir` does not check the sticky bit, so a room built before pass 1's fixes needs `init --fresh`; `CLEANROOM_USER` is not in `--preserve-env`, so a non-default user breaks `@USER@`; and `probes.jsonl` does not record whether a probe ran isolated or in-process. (6) `cleanroom shell` leaves its `gnome-keyring-daemon` running after the command exits (it daemonizes out of `dbus-run-session`); `stop` kills it, so a `run` or `probe` is clean, but a bare `shell` is not. (1) is closed: the rule now names the tool's exact path and `_child` (2027-01-01). The rest waits when a later pass touches `cleanroom`.
  Record: `~/Projects/initiatives/cairn-setup/research/cleanroom-probe-1.md`
  Placement: on touch `bluefin/etc/sudoers.d/zz-cleanroom`.
- [ ] **#12** Clear the infra-sweep 2 leftovers: `register-check`'s argument-hint, `figure-verifier`'s copied text, and dispatches without effort `#improvement` `#workstation` `#initiative:monthly-model-review` *(2026-10-14)* *(swept 2026-12-03)*
  Deferred by Geoff's triage of workstation PR #16 (2026-10-11). `claude/.claude/skills/register-check/SKILL.md` has no `argument-hint`. `cairn-figure` and `figure-verifier` (both in glw907/standards) copy the register's `repro` caption and diagram exemption text. Three skills were said to dispatch without `effort`; find which before fixing. The kitty wording is in #18, the review worktree lock goes with #115, and poplar's rules belong to poplar.
  Placement: on touch `claude/.claude/skills/register-check/SKILL.md`.
- [ ] **#18** Remove the host kitty install now that `kitty-headless-shot` runs in a distrobox `#improvement` `#workstation` *(2026-10-14)* *(swept 2026-12-03)*
  `kitty-headless-shot` moved off the host into a distrobox in September (`8d9da683`). What is left to remove is the host kitty install and its wording in `bluefin/bootstrap.sh` (lines 351-374), and the `xdotool` block with its "kitty-shot harness" comment in `bluefin/Brewfile` (lines 50-54).
  Placement: on touch `bluefin/bootstrap.sh`.
- [ ] **#20** Retire `bootstrap.sh restore` `#improvement` `#workstation` *(2026-10-14)* *(swept 2026-12-03)*
  The restore phase (`bluefin/bootstrap.sh:604-966`) serves no machine: `bluefin/SECOND-WORKSTATION.md` says never to run it, and no third machine is planned (Won't do #19).
  Placement: on touch `bluefin/bootstrap.sh`.
- [ ] **#29** tellgrader posthook tests fail in a worktree under /tmp `#bug` `#workstation` *(2026-10-22)* *(swept 2026-12-03)*
  **Three `internal/posthook` tests fail when the dotfiles checkout sits under `/tmp`** (`TestRunFlagsChangedLineOnly`, `TestRunSkipsUngovernedPaths`, `TestWholeDocFindingsOnlyOnWrite` return no advisory), so the gate goes red in a scratchpad worktree while the same tests pass in `~/.dotfiles` and in `.claude/worktrees/`. The hook likely treats a `/tmp` path as ungoverned. Make the tests use a path independent of where the checkout lives.
  Placement: on touch `claude/.claude/skills/writing-voice/evals/tellgrader/internal/posthook/posthook_test.go`.
- [ ] **#48** Find why the thinkpad Do Not Disturb drift went unseen `#bug` `#workstation` *(2026-11-01)* *(swept 2026-12-03)*
  Do Not Disturb was off on thinkpad-x1 (`org.gnome.desktop.notifications show-banners` is true), against the calm desktop rule. `check-drift` already reconciles the key (`bluefin/gnome-settings.txt:16`), so find why it did not flag the drift there. Found in the sportsyou-notify design.
  On pavilion the leg reads `/usr/bin/gsettings` (`check-drift:450-464`) and works, while Homebrew's bare `gsettings` reads `true` there, so the thinkpad reading may have hit that trap. Also, `check-drift-notify:15` sends at normal urgency, which Do Not Disturb hides.
  Placement: trigger the next session on thinkpad-x1.
- [ ] **#146** Close five low-severity gaps in the secrets scripts' checks `#bug` `#security` `#workstation` *(2026-12-04)*
  The security review of workstation pull request 304 found five gaps that predate it, each failing open on an error. In `scripts/secrets/secret-set.sh`: at line 132 a `grep` error empties `missing` and passes the drop check; at line 171 `!` reads a `grep` error as the name being absent; at line 172 the count ignores the decrypt's exit status, and only clause order covers it. In `scripts/secrets/sync.sh`: at line 147 a failed `wrangler secret list` aborts with no MISSING report; at line 161 `grep -qw` treats a Worker key as a regex.
  Placement: on touch `scripts/secrets/secret-set.sh`.
- [ ] **#150** `claude-awake-touch` names two hook events that `settings.json` doesn't register `#bug` `#workstation` *(2026-12-04)*
  `bin/.local/bin/claude-awake-touch` line 4 says the hook runs on `SubagentStart` and `SubagentStop`, but `claude/.claude/settings.json` registers it only on `PreToolUse` and `UserPromptSubmit`. Tool events in a subagent fire the main session's hooks, so the lease stays fresh, and only the comment is wrong. The spec-writing round fixes the same fact in `unattended-work-guards.md`; this file is Ask-only, so it waits. Found by that spec's scoped sweep.
  Placement: on touch `bin/.local/bin/claude-awake-touch`.
- [ ] **#151** `claude-tooling.md` still limits CLAUDE.md to a fact that applies every turn `#bug` `#workstation` *(2026-12-04)*
  `claude/.claude/docs/claude-tooling.md` lines 110 and 111 say to add a CLAUDE.md line "only for a fact that applies every turn". Workstation pull request 313 (`claude-md-home`) changed `claude-infra` step 2 so CLAUDE.md also carries the short always-do and never-do conventions every session needs, The lines sit in the steps for adding a user-scope MCP server, where an every-turn fact may still be the right test, so check them against the skill and reword only if they conflict. Found by that task's review.
  Placement: on touch `claude/.claude/docs/claude-tooling.md`.
- [ ] **#160** Track a bare `cd`, `cd -`, and a failed `cd` in the spec-writing runner's guide check `#bug` `#workstation` `#initiative:claude-config-alignment` *(2026-12-05)*
  `command_paths` in `claude/.claude/skills/building-from-specs/evals/run_evals.py`, added by workstation pull request 320 for #154, leaves the tracked folder unchanged on a bare `cd` or `cd -`, and moves it on a `cd` inside a call that failed. Either can pass a later relative read of the guide that missed the project's copy. Found by that pull request's review and left unfixed there, since a fix would have outdated its baseline run. Geoff asked for one item on 2026-12-05.
  Placement: on touch `claude/.claude/skills/building-from-specs/evals/run_evals.py`.
- [ ] **#155** Mark a classifier outage apart from a refusal in `claude-denied-log` `#improvement` `#workstation` *(2026-12-05)*
  The #108 read found 6 of the 57 auto-mode rows since 2026-11-20 read "Classifier unavailable", each on a read or a check that was retried, yet a count of `~/.local/state/claude-denials.jsonl` reads them as wrong refusals. Have `bin/.local/bin/claude-denied-log` write `"outage": true` when the reason is a classifier outage, and leave those rows out of a refusal count. Claude Code keeps failing closed.
  Record: ~/Projects/initiatives/claude-config-alignment/research/2026-12-05-refusals-read.md
  Placement: on touch `bin/.local/bin/claude-denied-log`.
- [ ] **#156** Clear a scratchpad probe's `claude --bg` launch for the auto-mode classifier `#improvement` `#workstation` *(2026-12-05)*
  On 2026-11-23 the classifier refused a Haiku probe launched with `claude --bg` in a throwaway scratchpad clone as "Unsanctioned Communication", that category's only refusal since 2026-11-20 (the #108 read). If it recurs, add an `autoMode.allow` entry in `claude/.claude/settings.json` for a `claude --bg` probe under the scratchpad or `$CLAUDE_JOB_DIR`; if it hasn't recurred by the next refusal read, drop this item.
  Record: ~/Projects/initiatives/claude-config-alignment/research/2026-12-05-refusals-read.md
  Placement: trigger the next classifier refusal of a scratchpad probe launch.
## Unplaced

Swept first. Each sweep places these items or drops them.

- [ ] **#214** Let `bootc upgrade` run without a password on pavilion `#bug` `#workstation` *(2027-01-01)*
  `/etc/sudoers.d/001-bootc` is read before `/etc/sudoers.d/wheel`, and sudo takes the last match, so
  `sudo bootc upgrade` probably asks for a password. Confirmed 2027-01-01 in a container with sudo-rs 0.2.16, where the command was refused without a password. The clean
  room rule had the same fault until it became `zz-cleanroom`.
  Placement: unplaced.

- [ ] **#213** Stop an open finding that adds behavior at once, and count every send-back in one place `#improvement` `#workstation` *(2026-12-28)*
  An open blocking finding whose fix adds behavior the spec didn't name should be an immediate stop, and `claude-show-merge` sends the task back first, so it reaches Geoff after two tries. The script also counts only the send-backs it orders, not those after a time clause, so a chain tick counts pull request comments. Found by the merge-on-deviation chain (workstation pull request 386).
  Placement: unplaced.
- [ ] **#212** Send a conflicting pull request with no CI run back to its builder `#bug` `#workstation` *(2026-12-28)*
  Under `Merge rule: deviation`, a conflicting pull request whose head has no CI run makes `bin/.local/bin/claude-show-merge` exit 1, where the spec's send-back table says 4. It waits for Geoff instead of going back, so it fails safe. Found by the merge-on-deviation chain (workstation pull request 384).
  Placement: unplaced.
- [ ] **#211** List every guard hook in `WORKSTATION_HOOKS` `#bug` `#workstation` *(2026-12-28)*
  The comment on `WORKSTATION_HOOKS` in `bin/.local/bin/claude-show-merge` says it lists the hooks `settings.json` runs, and it omits `claude-deny-guard`, `vale-hook`, `tellgrader`, and `gather-dotfiles.sh`. A change to one can merge without waiting unless another list names it. Found by the merge-on-deviation chain (workstation pull request 384).
  Placement: unplaced.
- [ ] **#210** Refuse guarded commands that hide behind a quoted substitution `#bug` `#security` `#workstation` *(2026-12-28)*
  In a task session `X="$(pwd)" gh pr merge 5 --body "$(cat b.md)"` passes `claude-git-guard`, as does `claude-show-merge` when its whole path is quoted around a substitution. `git commit -m "$(cat m)" .env` and `git add "$(pwd)/.env"` pass `claude-secret-guard`. Found by the merge-on-deviation chain (workstation pull request 383).
  Placement: unplaced.
- [ ] **#209** Read a `stop after <n> minutes` clause that wraps a line `#bug` `#workstation` *(2026-12-28)*
  The pattern at `bin/.local/bin/claude-sessions:32` matches single spaces only, so a goal that wraps inside the phrase gets no `clauseMin` and its session uses no lane. Match any whitespace between the words. Found by the merge-on-deviation chain (workstation pull request 381).
  Placement: unplaced.
- [ ] **#204** Hold `dotfiles-pass`'s unattended-work list to the merge script's groups with a test `#improvement` `#workstation` *(2026-12-25)*
  `tests/test_claude_show_merge.py` checks the skill's secrets list against `claude-show-merge --ask-only`, and nothing checks the unattended list. `claude-as` is in `WORKSTATION_CHAIN` and missing from that list, the gap #194 fixed for `claude-chain-closeout`. Test that every name in `WORKSTATION_PROCESS`, `WORKSTATION_CHAIN`, and `WORKSTATION_GATE` is listed, and add `claude-as`. Found by task `claude-pool`.
  Placement: unplaced.

- [ ] **#203** Add dubplate's gate configs to its Ask-only list `#bug` `#workstation` *(2026-12-25)*
  `DUBPLATE` in `bin/.local/bin/claude-show-merge` holds `scripts/**` and `Makefile` but not `.golangci.yml`, `web/scripts/gates/**`, `web/package.json`, or the other machinery paths of dubplate's `scripts/check.sh` `classify_path`. A Show task under 400 lines can loosen the gate that checks it and merge with no word from Geoff. The list also decides a task's tier, so `dubplate-build`'s risk map changes with it. Add `internal/queue/**` to both as well: dubplate's decision-queue spec creates that package, and it decides what a member may read and who may settle an upload. Found by the review of branch `guarded-merge-terms`.
  Placement: unplaced.

- [ ] **#198** Rerun `claude-task-close` after a failed step instead of running its steps by hand `#improvement` `#workstation` *(2026-12-22)*
  `claude/.claude/skills/building-from-specs/SKILL.md` "Merging" step 5 runs the printed steps by hand. A session still alive could push in between, and a second run of the script repeats its checks. Found by workstation pull request 358.
  Placement: unplaced.

- [ ] **#197** Have `claude-waiting` mark a red the default branch shares `#bug` `#workstation` *(2026-12-22)*
  `bin/.local/bin/claude-waiting` prints `failing` for a check the default branch also fails, which no longer blocks a merge. Found by workstation pull request 363.
  Placement: unplaced.

- [ ] **#195** Have `claude-task-close` find a session that has no recorded worktree `#bug` `#workstation` *(2026-12-22)*
  `bin/.local/bin/claude-task-close` matches a session only by its recorded worktree. Without that record it would remove the worktree and leave the session running. Not reproduced. Found by workstation pull request 364.
  Placement: unplaced.

- [ ] **#193** Let the chain closeout close a spec whose tasks span two repos `#improvement` `#workstation` *(2026-12-22)*
  `bin/.local/bin/claude-chain-closeout` takes one `--repo`, so it can't close a spec with tasks in two. Found by workstation pull request 367.
  Placement: unplaced.

- [ ] **#192** Guard `claude-as chain --tab` against a second session of one name `#bug` `#workstation` *(2026-12-22)*
  `bin/.local/bin/claude-as` starts a second chain tab when one of that name exists. Only the closeout checks first, so two ticks can run one chain. Found by workstation pull request 367.
  Placement: unplaced.

- [ ] **#191** Drop the `socat` uninstall from the Dakota move runbook `#bug` `#workstation` *(2026-12-22)*
  `bluefin/DAKOTA-MOVE.md` line 231 uninstalls `socat` on pavilion. `bluefin/Brewfile` lists it again, so running that step leaves `check-drift` failing and the sandbox unable to start. Found when task `word-ceilings` could not run its eval suite.
  Placement: unplaced.

- [ ] **#190** Stop `gate.sh --fresh` returning a run that began before the last commit `#bug` `#workstation` *(2026-12-22)*
  `scripts/gate.sh --fresh` once returned the result of a run started before the newest commit, which reads as a pass for code it never ran. Found by workstation pull request 369.
  Placement: unplaced.

- [ ] **#189** Keep the error output of a failed eval probe `#bug` `#workstation` *(2026-12-22)*
  `claude/.claude/skills/building-from-specs/evals/run_evals.py` discards a session's error output, so `probe.json` doesn't say why a probe failed. A missing `socat` took a session to trace. Found by workstation pull request 369.
  Placement: unplaced.

- [ ] **#188** Make the guide-read check see a read inside parentheses or quotes `#bug` `#workstation` *(2026-12-22)*
  `guide_check` in `claude/.claude/skills/building-from-specs/evals/run_evals.py` misses `(cat <guide>)`, and a command with `|` or `;` inside quotes. A passing case can then fail. A quote-aware tokenizer would fix both. Found by workstation pull request 369.
  Placement: unplaced.

- [ ] **#186** Add the Proton item to the store list in `bluefin-admin/secrets.md` `#bug` `#workstation` *(2026-12-21)*
  The "Check the stores" list in `claude/.claude/docs/bluefin-admin/secrets.md` omits the Proton Pass item, so a
  session following it can call a credential missing when it isn't. The `proton-pass` skill's list starts with it.
  Found by workstation pull request 359.
  Placement: unplaced.

- [ ] **#185** Share one tier rule between `claude-chain-stops` and `claude-show-merge` `#bug` `#workstation` *(2026-12-21)*
  `bin/.local/bin/claude-chain-stops` keeps its own tier rule. It reads an untiered task in an older spec as Show
  where `claude-show-merge` says Ask, ignores the cutoff date and the `Stops:` line, and judges every task against
  `--repo` rather than its `Repo:` line. It only forecasts and merges nothing. Found by workstation pull requests
  357 and 362.
  Placement: unplaced.

- [ ] **#183** Decide whether cairn-cms's showcase Cloudflare config waits for Geoff's merge `#improvement` `#workstation` *(2026-12-21)*
  Both `cloudflare` globs in `CAIRN_CMS` (`bin/.local/bin/claude-show-merge`) match only at the repo root, so a change to
  `examples/showcase/cloudflare.config.ts` would not stop a Show merge. If it is `auth-data`, add it to `cairn-build`
  first, then to `CAIRN_CMS`. Found by workstation pull request 355.
  Placement: unplaced.

- [ ] **#178** Drop the relative `scripts/tech-mail.sh` allow rule `#improvement` `#workstation` *(2026-12-16)*
  `Bash(scripts/tech-mail.sh *)` in `claude/.claude/settings.json` (beside the two absolute-path rules) matches a `scripts/tech-mail.sh` in whatever folder a session runs in. Left alone, a repo or worktree whose `scripts/tech-mail.sh` was changed runs it with no prompt. The absolute-path rules cover the real script. Found by the security review of pull request 340 (task `dakota-idiom`).
  Placement: unplaced.
- [ ] **#177** Use one path prefix in the room's sandbox filesystem lists `#improvement` `#workstation` *(2026-12-16)*
  `bin/.local/share/cleanroom/settings.json` writes the whole-home `denyRead` lines and the node `allowRead` lines with one leading slash and the state folder's `denyRead` lines with two. If the sandbox reads one slash as relative to the settings file, as permission rules do, the whole-home `denyRead` points nowhere and the room can read the home in in-process mode. Check the current sandbox settings docs and use the form they name throughout. Found by the security review of pull request 340 (task `dakota-idiom`).
  Placement: unplaced.
- [ ] **#172** Close the clean-tree gaps in the DNS auto-mode entry `#improvement` `#workstation` *(2026-12-10)*
  The `autoMode` rule 8 in `claude/.claude/settings.json` clears a DNS publish when the tree is clean, and that test can't see a session that commits its own edits under `cloudflare/`, an ignored file, or a pull that changes `dns.sh`. The tracked rule before pull request 330 had the same gaps. Left alone, a publish can run from content the clean-tree test never checked. Found by the review of pull request 330 (task `automode-entries`).
  Placement: unplaced.
- [ ] **#171** Tighten the `claude-kill` sentence in auto-mode rule 6 `#improvement` `#workstation` *(2026-12-10)*
  Rule 6 in `claude/.claude/settings.json` says `claude-kill` refuses "a process tree the calling session does not own", but its check 5 also clears a tree in the caller's tab over 8 GiB that the session didn't start. The rule still requires a PID the session printed at start, so it clears nothing more. Left alone, the classifier reads a narrower rule than the script enforces. Found by the review of pull request 330 (task `automode-entries`).
  Placement: unplaced.

## Won't do

- **#16** The deferred infra-sweep checks: its trigger is a defect of a class from an October plan that no current process reads, so it can never fire; a real defect of that kind is filed on its own (Geoff, 2026-12-03)
- **#2** Move the music-VPS spec, plan, and library design from dubplate to household-it: household-it's `docs/systems/servers.md` points to dubplate for the server docs, and the music-VPS design is superseded by music on pavilion (Geoff, 2026-12-03)
- **#69** Rebuild the session-start fast-forward of the dotfiles, servers, and initiatives checkouts: `workstation-sync` fast-forwards every checkout daily under the same rules (`bin/.local/bin/workstation-sync:80-108`), the 113-commit lag predates it, and a 10 s SessionStart hook can't fetch every repo (Geoff, 2026-12-03)
- **#50** Let an Approval Queue decision reach the auto-mode classifier: the Approval Queue is retired (Won't do #86), and merges now ride Geoff's typed "Merge" or `claude-show-merge`, so no classifier refusal of an approved merge is left to guard against (Geoff, 2026-11-30)
- **#11** Move the CSP and queue items to the approval-queue backlog: the approval queue is retired and cc-desk replaces it, so the CSP and prune gaps have no app left to fix (Geoff, 2026-11-30)
- **#14** Move the brief leftovers to the approval-queue backlog: the plan item was built on the deleted `pass-core` and the approval queue is retired, so the brief app's leftovers have no home (Geoff, 2026-11-30)
- **#19** Custom uBlue image: the second machine is already installed and no third is planned, so a custom image would save nothing (Geoff, 2026-11-30)
- **#111** Carry the cairn front-door "one section per read" rule into cairn-cms `cairn-writing-docs`: `cairn-writing-docs` now covers only `docs/editors/` and `docs/admin/`, and the workstation has no home for the rule. If the front door needs it, the item belongs in the cairn-cms backlog (Geoff, 2026-11-28)
- **#110** Record engine-consult's first-run note in the cairn-cms rulings ledger: the note was a one-off instruction that deleted itself, and the ledger's header limits it to rulings (Geoff, 2026-11-28)
- **#100** Fix three loose pointers in the conductor's rules after run-past-park: every file with those pointers was deleted in `fd123218` (Geoff, 2026-11-28)
- **#98** Say where the desk gets each round's `round-watch` prefix: the desk's rules and `round-watch` were deleted, and the chain tick and the watcher now catch a finished task (Geoff, 2026-11-28)
- **#97** Settle which of two rules opens the desk's brief: the desk's rules were deleted in `fd123218`, and reports follow `building-from-specs` (Geoff, 2026-11-28)
- **#86** Give a `## Before merge` step a place between the pull requests of one merge document: the approval queue and its merge document are retired, and no document merges several pull requests any more (Geoff, 2026-11-28)
- **#83** Build one index of Geoff's rulings for the advisor consult: the advisor's rules were deleted with `pass-core` in `fd123218`, and the spec process puts each ruling into the approved spec before the build (Geoff, 2026-11-28)
- **#82** Let `claude-launch-guard` tell a plan from the other files a prompt names: `claude-launch-guard` was deleted in `fad437a8`, and a task now launches from the `/goal` line, which reads no plan file (Geoff, 2026-11-28)
