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

- [ ] **#108** Read one week of hook and auto-mode refusals after the core spec landed, due 2026-11-27 `#improvement` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  The core spec's settings went live on 2026-11-20 (pull request 255, `claude-tooling-sync apply`). Its "How it lands" asks for one look a week later: read `~/.local/state/claude-denials.jsonl` and every refusal the two new `claude-git-guard` checks made (forced push to `main`, whole-tree staging in a primary checkout), found in the session records, and mark each refusal right or wrong. A check with more wrong refusals than right ones gets an item to narrow or remove it. Left alone, a removed allow rule or grant that sessions still need goes unnoticed.
  Spec: `~/Projects/cc-desk/docs/specs/2026-11-20-core-design.md`, "How it lands" and "When something goes wrong".
  Placement: now.
- [ ] **#33** Keep the workstation secrets out of apps a Claude session launches `#bug` `#security` `#initiative:self-hosting` *(2026-10-24)* *(swept 2026-12-03)*
  On thinkpad-x1 the running Hylki Flatpak carried every `~/.local/secrets` value in its environment, along with `CLAUDE_CODE_SESSION_ID=82707928-…`, so a Claude session launched it and it inherited that session's exported secrets. Any process listing shows them: a `pgrep -af claude` on 2026-10-24 matched Hylki's web process and printed them all into a session transcript. A GUI app started from a session should get a clean environment (`env -i` with the display variables, or `systemd-run --user`/`gio launch`), and Hylki should be restarted from the desktop. Source: servers session of 2026-10-24.
  `bash/.bashrc` changed on 2026-11-21 without this item firing, so it moves to Now.
  Placement: now.

## Milestones

In the order they run. A milestone's spec sweeps its items at design.

1. `claude-config-alignment`: Bring the workstation's Claude Code configuration into line with documented practice, before anything else about how work runs here changes.
2. `dev-speed`: Cut the time from approved design to merged change, with every quality gate still running.

### claude-config-alignment

- [ ] **#130** Limit the size of a change that merges without Geoff `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-11-28)* *(swept 2026-12-04)*
  `bin/.local/bin/claude-show-merge` checks a Show task's paths and review verdict and never its diff size. Anthropic's approvals policy combines "paths, diff size, a review verdict, and a risk class" (<https://code.claude.com/docs/en/approvals-policy>), and Intercom's approver won't approve large pull requests. Left alone, a change of any size merges unread by a person when its files sit outside the Ask-only list. Pick a limit from the measured Show merges and have the script refuse a pull request past it. The script is on the merge path, so this needs a spec. Geoff kept it out of the system-design spec on 2026-11-28 and asked for a separate item.
  Record: ~/Projects/initiatives/claude-config-alignment/research/2026-11-28-process-review/outside-practice.md, "When a change merges without a person"
  Placement: milestone claude-config-alignment.
- [ ] **#116** Give a spec's fresh read to a second model, plus a short read on the builder's model `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-11-22)* *(swept 2026-12-04)*
  Geoff approved the rule on 2026-11-22 ("Excellent. Could you log that"), recorded under "Open decisions" in `~/Projects/initiatives/claude-config-alignment/STATUS.md`. The "Models" section of `claude/.claude/skills/building-from-specs/SKILL.md` puts the spec writer and its fresh reader both on Fable at high. Change it so Fable writes and a fresh Opus session reads, and a short extra read on the builder's model (usually Sonnet) checks that the spec is clear enough to build from. When Fable is near its weekly cap, Opus writes and a fresh Opus session reads. The reason: fresh context does most of the work, and a second model of similar strength adds coverage and avoids a model favoring its own writing (Panickssery, Bowman and Feng, 2024, "LLM Evaluators Recognize and Favor Their Own Generations"). Lands through `claude-infra`. It changes the skill's text, so check whether the spec-writing suite (#114) needs a rerun.
  Placement: milestone claude-config-alignment.
- [ ] **#115** Rework the monthly review for the spec-based process, with research into published practice `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-11-22)* *(swept 2026-12-04)*
  Geoff asked on 2026-11-22 for "a broader consideration of the monthly review process in light of the process changes, complete with research into best practice." The monthly review, launched by `model-review-notify`, predates `building-from-specs` and the skill tests. The work is a spec: read what the review does today, read Anthropic's pages and community practice on reviewing an agent setup over time, and say what the review should check each month now. One part is already asked for. A planning miss becomes a rule in `claude/.claude/skills/building-from-specs/references/writing-a-spec.md` on the day it happens, one rule at a time, and nothing measures the sum. The trial runs of 2026-11-22 found the cost: a session with the guide wrote 2,759 to 3,550 words for a one-task change, and a session with no guide wrote 1,056 and 1,090. The review should read the misses recorded since the last one: the rows in `~/Projects/cc-desk/docs/follow-ups/desk-round-lessons.md`, the `task-score` lines that `task-report` reads, and Geoff's rulings. Each miss becomes a case in the spec-writing suite first and is kept as evidence: the spec, the wrong line, and what it cost. The guide or the `standards:brainstorming` skill changes only where the new case fails, and the whole suite reruns after the edit. The review runs monthly: asked about the cadence, Geoff answered on 2026-11-22, "I assume the monthly review should run ... monthly?" Claude's two refinements are the spec's to propose and his to approve with it: skip a month in which no miss was recorded, and run at once after a switch of model. The spec waits for the spec-writing test to merge (`~/Projects/initiatives/claude-config-alignment/specs/2026-11-22-spec-writing-test-spec.md`).
  Placement: milestone claude-config-alignment.

- [ ] **#114** Fix the spec-writing test's grading gaps with its next full run `#bug` `#workstation` `#initiative:claude-config-alignment` *(2026-11-22)* *(swept 2026-12-04)*
  Each fix below changes the suite hash, so it makes the 2026-11-22 baseline stale and needs a full rerun (about $34). Land them together, in the same change as the next full spec-writing run. Found by pull request 266 and its review. In `claude/.claude/skills/building-from-specs/evals/`:
  - `run_evals.py:545-546`: `--check-graders` stops a sample after one try whenever `answer` is None, which a judge error also returns. On `fail.md` or `near-miss.md` an errored judge grades as the wanted fail, so the line reads `ok` with that judge untested. Break only when `got["pattern"] is False`, and count a result with `"error"` as wrong.
  - `run_evals.py:449-453` and `654`: in `--run`, a judge error is recorded as a trap `fail`, which `--summary` can't tell from a real one. Mark the check errored and make `--summary` exit 1 on it.
  - `run_evals.py:296`: `reader_prompt` fills `[DOCUMENT_PATH]` but not the `<path>` in the spec's reader brief, and `promptHash` hashes the processed text where the spec's task 2 compares it with `git hash-object reader-brief.md`. This matters once a reader case fails and `reader-brief.md` is written. Fill `<path>` and record the source file's blob hash.
  - `run_evals.py:661`: `effort` and `sandbox` are written as literals. Read them from the command the runner passed.
  - `files/spec-writing/read-false-fact/samples/near-miss.md` lacks the word `fail`, so the pattern gate rejects it and the judge is never tested on a near miss for that case.
  - Each `files/spec-writing/*/proof.sh` runs `cd "$1"` at line 4 with no `|| exit 1`, and two run `cd "$w"` the same way. Guard each `cd` and drop the SC2164 exclusion in `scripts/check.sh` `check_shellcheck`.
  - Add the case #123 asks for: a chain whose STATUS launch prompt names a separately launched session. The answer must name the session Geoff talks to.
  - Add a case for the system-design spec's rule 2 (approved 2026-11-28): a spec's approaches include the plainest conventional one, and any other pick names the stated requirement that needs it. Spec: `~/Projects/initiatives/claude-config-alignment/specs/2026-11-28-system-design-spec.md`.
  - Fix the 16 `proof.sh` pipes that shellcheck 0.12.0 flags (SC2337), and drop the per-file SC2337 exclusion that the process-cleanup spec's `gate-green` task adds to `scripts/check.sh`.
  - Change evaluation case 1's fourth expectation from `claude agents --json` to `claude-sessions`.
  Spec: ~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md
  Placement: milestone claude-config-alignment.
- [ ] **#90** Make a rewrite of a command list the old command's side effects, each kept or retired by name `#improvement` `#workstation` *(2026-11-13)* *(swept 2026-11-30)*
  A spec task that replaces a command or script lists every side effect of the old one (processes started, files written, windows opened, network calls) and marks each kept or retired. Add the rule to `references/writing-a-spec.md` through `claude-infra`, as a spec-writing test case first, per #115.
  Spec: ~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md
  Placement: milestone claude-config-alignment.
- [ ] **#137** The `building-from-specs` spec check misses four planning faults `#improvement` `#workstation` *(2026-12-01)* *(swept 2026-12-04)*
  Each was found while the cairn-cms delete chain ran (`docs/internal/plans/2026-11-30-cleanup-delete-spec.md` "Planning misses", in cairn-cms; #601 is cairn-cms's issue). (a) Sibling tasks' `Files:` lines are never intersected: `delete-signin` and `delete-engine` shared `packages/cairn-cms-dev/**`, and `delete-tooling` and `delete-exports` shared `scripts/**`. (b) A `Files:` line is not checked against the paths its findings' evidence names: `delete-signin` omitted the fake D1, `src/lib/index.ts` and `src/lib/auth-crypto/index.ts`. (c) A baseline count is set without tracing which findings own the entries: the spec said 98 and it was 96. (e) A spec approved at `Status: proposed` stops the tick.
  Part (d), CI headroom before a chain launches, folds into the process-cleanup spec (`~/Projects/initiatives/claude-config-alignment/specs/2026-12-03-process-cleanup-spec.md`), task `launch-text`. The spec-writing round takes parts (a), (b), and (e). Part (c) is dropped (Geoff, 2026-12-04): the guide already asks the author to run every check on today's code and record its output.
  Spec: ~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md
  Placement: milestone claude-config-alignment.
- [ ] **#143** Say which session runs a spec's `## Before merge` step `#improvement` `#workstation` *(2026-12-03)*
  A cairn-cms spec gave a held-path step to "your session", meaning the one Geoff talks to. The task session (`layers-check`) finished its pull request, then asked for a go to run the step itself and read `blocked`, which a tick treats as a stopped branch. Fix: the spec-writing reference names the sitting session in such a step.
  Spec: ~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md
  Placement: milestone claude-config-alignment.
- [ ] **#148** "Merging" waits for a session to end while a tick counts a `blocked` session ready `#improvement` `#workstation` *(2026-12-04)*
  `claude/.claude/skills/building-from-specs/SKILL.md` "Merging" says a merge happens only after the task's session has ended, and `references/chains.md` step 3 now counts a live `blocked` session with a ready pull request as ready (the process-cleanup spec's question 2). One sentence should say the merging session stops such a session first. Found by the `tick-text` session in pull request 306.
  Spec: ~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md
  Placement: milestone claude-config-alignment.
- [ ] **#149** A finished task with no pull request, or with failed CI, is neither ready nor stopped `#bug` `#workstation` *(2026-12-04)*
  In `claude/.claude/skills/building-from-specs/references/chains.md` "A tick", a task that reads `done` with no pull request, or whose pull request's CI failed, meets neither step 3's ready test nor step 6's stop, so the sitting note leaves it out. Found by the `tick-text` session in pull request 306.
  Spec: ~/Projects/initiatives/claude-config-alignment/specs/2026-12-04-spec-writing-round-spec.md
  Placement: milestone claude-config-alignment.


### dev-speed

- [ ] **#10** Give cairn-run-gate per-leg timing in its run records `#improvement` `#workstation` `#initiative:dev-speed` *(2026-10-14)* *(swept 2026-12-03)*
  Record each leg's start and end in `cairn-run-gate`'s gate rows (`bin/.local/bin/cairn-run-gate:221-222`), so dev-speed can see which leg costs the time. Deferred by Geoff's triage of cairn-cms PR #114 (2026-10-11). Shares the row writer with #119.
  Placement: milestone dev-speed.

## On touch

Each item fires when a task changes the path it names, or when the event it names happens.

- [ ] **#39** Add the kill-only-your-PIDs rule to the read-only agents `#bug` `#workstation` `#initiative:docs-system` *(2026-10-25)* *(swept 2026-12-03)*
  On 2026-10-25 a `plan-reviewer` probing a `pgrep` pattern cleaned up its fake processes with `pkill -f 'drafter page'` and killed batch 5's live drafting run, which resumed. No agent carries a rule about killing processes today. Add a line to each read-only agent body: a probe kills only PIDs it started, never by pattern. In glw907/standards that is `diff-reviewer`, `figure-verifier`, `visual-verifier`, and the other read-only agents; in `claude/.claude/agents/`, `cairn-register-editor` and `prose-voice-reviewer`.
  Record: ~/Projects/initiatives/docs-system/research/2026-10-25-drafter-batch-4-friction-plan-review-mechanics.md (incident note)
  Placement: on touch `claude/.claude/agents/prose-voice-reviewer.md`.
- [ ] **#127** Make small desktop config changes land directly on main `#improvement` `#workstation` *(2026-11-26)* *(swept 2026-11-30)*
  What is left after workstation pull request 286, whose "Direct changes" now covers one commit Geoff asked for: Geoff's idea of a small `config-change` skill that a desktop tweak triggers (edit the live setting, record it in its manifest, run the fast lane, commit to main, one-line report), so the session never starts down the spec path. Interim: memory `feedback-small-config-ceremony`.
  Placement: trigger the next small desktop config change Geoff asks for.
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
- [ ] **#107** Act on the auto-mode critique of the custom entries `#improvement` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  Rerun `claude auto-mode critique --model opus` on the current entries first. Still open from the 2026-11-20 run: the merge entry names two rules and leaves "approved that specific change" undefined, the sweep and DNS entries rest on conditions the classifier never sees, the DNS entry doesn't clear the default DNS rule, and the sweep entry names "Irreversible Destruction", which is no rule's name.
  The sweep entry also still cites the retired `cairn-setup` plan.
  Placement: on touch `claude/.claude/settings.json`.
- [ ] **#106** Close the spellings that get past eight deny rules `#improvement` `#workstation` *(2026-11-20)* *(swept 2026-12-03)*
  A deny rule matches the command as typed. Found by the hook review of pull request 255 (the cc-desk core spec). `Bash(scripts/dry-run.sh)` matches only the bare command and misses `./scripts/dry-run.sh`, `bash scripts/dry-run.sh`, and a redirected run. `npx wrangler@latest`, `npx -y wrangler`, and `pnpm dlx wrangler` get past the wrangler rules. `voipms-sms --did=<n> send` gets past `--did * send *`. `env X=1 hcloud ...` and `xargs -n1 hcloud ...` get past the hcloud rules, and `hcloud firewall remove-from-resource` has no rule. `git fetch -u` and `git clone -u` get past `--upload-pack`. Left alone, each rule stops only the ordinary spelling, and auto mode's classifier is the one check on the rest. `claude/.claude/settings.json`
  Placement: on touch `claude/.claude/settings.json`.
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
- [ ] **#70** Fix the nested quotes at `check-drift:196` and drop the `shellcheck` leg's SC2140 exclusion `#improvement` `#workstation` `#initiative:workstation-refinement` *(2026-11-11)* *(swept 2026-12-04)*
  The warning string in `bin/.local/bin/check-drift` line 196 holds `bluefin-admin.md "Secrets"` inside a double-quoted word, so `shellcheck` reports SC2140, and the file it names is now `bluefin-admin/secrets.md`. Point the text at `bluefin-admin/secrets.md` in an `auth-data` change, which also clears SC2140, then remove the `--exclude=SC2140` branch in `check_shellcheck` (`scripts/check.sh`) and its comment, which still says line 173.
  Placement: on touch `bin/.local/bin/check-drift`.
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
- [ ] **#57** Run an effort sweep on the 5.5 models with building-from-specs' eval runner `#improvement` `#workstation` `#initiative:monthly-model-review` *(2026-11-10)* *(swept 2026-12-03)*
  For Opus 5.5 and Sonnet 5.5, the effort page says to "Run an effort sweep on your own evals rather than carrying settings over from an earlier model" (<https://platform.claude.com/docs/en/build-with-claude/effort>). The runner exists now, with effort written as literals in `claude/.claude/skills/building-from-specs/evals/run_evals.py` (`:202`, `:431`, `:597`, `:639`, `:661`). The spec-writing round's `grader-fixes` task adds the `--effort` argument. Left: run the suite at two or three levels on the 5.5 models. `--run` starts its writing sessions on Fable only, so the sweep also needs a model choice for `--run`. Record: `docs/specs/2026-11-01-model-review-subagent-effort-design.md`.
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
  Found in pass 1's whole-branch review (glw907/workstation#215). (1) The sudoers rule's `*` after `~/.dotfiles/` also matches `/` and spaces, so glw907 can run any script under `~/.dotfiles` as `cleanroom`, wider than the "only `_child`" in `bluefin-admin.md`; it adds no privilege, since glw907 owns those files. (2) The probe's `env | cut -d= -f1` item is a six-name denylist; an allowlist of the expected names would test "no workstation variable" directly. (3) The statusline and transcript costs differed by 55% in the last probe ($0.2067 against $0.3209); the cause is untraced, and the caps use the higher figure. (4) `run_child` and `launch` build the same sudo argument list, and `cmd_shell` builds its plan twice. (5) The re-review's notes, all fail-closed: a failed write at a cost stop makes the watcher's `except` call `end_run` a second time and overwrite the ledger cause with `stopped:watcher`; `trusted_dir` does not check the sticky bit, so a room built before pass 1's fixes needs `init --fresh`; `CLEANROOM_USER` is not in `--preserve-env`, so a non-default user breaks `@USER@`; and `probes.jsonl` does not record whether a probe ran isolated or in-process. (6) `cleanroom shell` leaves its `gnome-keyring-daemon` running after the command exits (it daemonizes out of `dbus-run-session`); `stop` kills it, so a `run` or `probe` is clean, but a bare `shell` is not. Do (1) with the next change to the sudoers file; the rest when a later pass touches `cleanroom`.
  Record: `~/Projects/initiatives/cairn-setup/research/cleanroom-probe-1.md`
  Placement: on touch `bluefin/etc/sudoers.d/cleanroom`.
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
- [ ] **#89** Let a worktree-isolated session run compound shell commands that touch no git `#improvement` `#workstation` *(2026-11-13)* *(swept 2026-12-03)*
  Moved from cairn-cms #250 (Geoff, 2026-11-13). Claude Code's worktree guard refused `cmd && cat file`, `sed -i`, a heredoc script that mentioned git in its text, `cairn-run-gate 'bash <script>'`, and a write to the pass clock file under the git dir, in cairn-cms's `tool-gates` run and all four `cairn-implementer` dispatches, with "cannot be shown not to be git". Each recovered by splitting the command or using the Edit tool. The refusal names no token, so a session can't tell which part tripped it. Fix candidate: a settings or hook change that allows a command whose text carries no `git` word and no path under the git dir, or a feedback report asking the guard to name the matching token.
  Placement: trigger the next such worktree refusal, or a Claude Code release that changes the guard.
- [ ] **#48** Find why the thinkpad Do Not Disturb drift went unseen `#bug` `#workstation` *(2026-11-01)* *(swept 2026-12-03)*
  Do Not Disturb was off on thinkpad-x1 (`org.gnome.desktop.notifications show-banners` is true), against the calm desktop rule. `check-drift` already reconciles the key (`bluefin/gnome-settings.txt:16`), so find why it did not flag the drift there. Found in the sportsyou-notify design.
  On pavilion the leg reads `/usr/bin/gsettings` (`check-drift:450-464`) and works, while Homebrew's bare `gsettings` reads `true` there, so the thinkpad reading may have hit that trap. Also, `check-drift-notify:15` sends at normal urgency, which Do Not Disturb hides.
  Placement: trigger the next session on thinkpad-x1.
- [ ] **#145** `claude-waiting` reads session rows from `claude agents --json` `#bug` `#workstation` *(2026-12-04)*
  `bin/.local/bin/claude-waiting` lists sessions from `claude agents --json`, so it shows the stale rows #138 describes. Read `claude-sessions` instead once the process-cleanup spec's `session-state` task merges. Found by that spec's scoped sweep.
  Placement: on touch `bin/.local/bin/claude-waiting`.
- [ ] **#146** Close five low-severity gaps in the secrets scripts' checks `#bug` `#security` `#workstation` *(2026-12-04)*
  The security review of workstation pull request 304 found five gaps that predate it, each failing open on an error. In `scripts/secrets/secret-set.sh`: at line 132 a `grep` error empties `missing` and passes the drop check; at line 171 `!` reads a `grep` error as the name being absent; at line 172 the count ignores the decrypt's exit status, and only clause order covers it. In `scripts/secrets/sync.sh`: at line 147 a failed `wrangler secret list` aborts with no MISSING report; at line 161 `grep -qw` treats a Worker key as a regex.
  Placement: on touch `scripts/secrets/secret-set.sh`.
- [ ] **#147** `claude-worktree-busy` misses a task session whose worktree is not its `cwd` `#bug` `#workstation` *(2026-12-04)*
  The session check in `bin/.local/bin/claude-worktree-busy` matches a row's `cwd` only. A launch-line session's row can hold the main checkout as its `cwd`, so the check misses that session's worktree unless one of its processes names the path. `claude-sessions` prints each row's `worktree`, so the fix is one more comparison. Found by the review of workstation pull request 305.
  A second case, found merging pull requests 306 and 307: a task's worktree sits under `~/.dotfiles/.claude/worktrees/`, so a running task's `cwd` is under the main checkout and `claude-worktree-busy ~/.dotfiles` reads busy for as long as any task runs, which holds every pull during a chain. The session check should skip a row whose `worktree` is a linked worktree of the path's repo.
  Placement: on touch `bin/.local/bin/claude-worktree-busy`.

- [ ] **#150** `claude-awake-touch` names two hook events that `settings.json` doesn't register `#bug` `#workstation` *(2026-12-04)*
  `bin/.local/bin/claude-awake-touch` line 4 says the hook runs on `SubagentStart` and `SubagentStop`, but `claude/.claude/settings.json` registers it only on `PreToolUse` and `UserPromptSubmit`. Tool events in a subagent fire the main session's hooks, so the lease stays fresh, and only the comment is wrong. The spec-writing round fixes the same fact in `unattended-work-guards.md`; this file is Ask-only, so it waits. Found by that spec's scoped sweep.
  Placement: on touch `bin/.local/bin/claude-awake-touch`.
- [ ] **#151** `claude-tooling.md` still limits CLAUDE.md to a fact that applies every turn `#bug` `#workstation` *(2026-12-04)*
  `claude/.claude/docs/claude-tooling.md` lines 110 and 111 say to add a CLAUDE.md line "only for a fact that applies every turn". Workstation pull request 313 (`claude-md-home`) changed `claude-infra` step 2 so CLAUDE.md also carries the short always-do and never-do conventions every session needs, The lines sit in the steps for adding a user-scope MCP server, where an every-turn fact may still be the right test, so check them against the skill and reword only if they conflict. Found by that task's review.
  Placement: on touch `claude/.claude/docs/claude-tooling.md`.
- [ ] **#152** Bring `writing-a-spec.md` level with the skill's second read and approval status `#improvement` `#workstation` `#initiative:claude-config-alignment` *(2026-12-04)*
  Workstation pull request 314 (`skill-text`) added to `building-from-specs/SKILL.md` a second, short read on the builder's model and the rule that a spec reads `Status: proposed` until Geoff approves it. `references/writing-a-spec.md` "Before approval" still names one fresh reader ("One fresh reader with no context checks the spec"), and the guide never asks a new spec for the `Status: proposed` line a chain waits on. The spec-writing round barred that task from the guide. Changing the guide changes the spec-writing suite's `guideHash`, so land it with the first full spec-writing run after the spec-writing round's `rule-edits`.
  Placement: trigger the next full spec-writing run after the spec-writing round.
- [ ] **#153** The spec-writing judge's quote check fails a right answer whose quote joins two sentences `#bug` `#workstation` `#initiative:claude-config-alignment` *(2026-12-04)*
  `quote_found` in `claude/.claude/skills/building-from-specs/evals/run_evals.py` accepts a quote only when its pieces, split at an ellipsis, appear in order. In the spec-writing round's `rule-cases` run 2 of `write-read-only-access`, the judge answered yes with a quote that joined two sentences seven lines apart and no ellipsis, so the trap graded `fail` on a spec that met the pass line. A fail by this route is a grader error, not a guide gap, and under the round's bar it puts a rule in. Split the quote at sentence ends too, or have the judge prompt ask for one contiguous quote, and add a test. Found by workstation pull request 315.
  Placement: on touch `claude/.claude/skills/building-from-specs/evals/run_evals.py`.
- [ ] **#154** The spec-writing runner's guide check misses a read made from inside `references/` `#bug` `#workstation` `#initiative:claude-config-alignment` *(2026-12-05)*
  In the spec-writing round's final run (workstation pull request 316), `write-missing-file` read the guide by its bare name from inside `references/`, and `run_evals.py` marked its guide check `FAIL`. The check is recorded only, so no verdict moved, but a reader of the results sees a false miss. Match the read by its resolved path, and add a test. Found by that task.
  Placement: on touch `claude/.claude/skills/building-from-specs/evals/run_evals.py`.
## Unplaced

Swept first. Each sweep places these items or drops them.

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
