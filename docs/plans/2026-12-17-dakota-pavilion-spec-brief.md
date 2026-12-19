# Spec brief: move pavilion from Bluefin Classic to Bluefin Dakota

This brief is for the spec writer, who starts with no context. Write the spec to
`docs/specs/2026-12-17-dakota-pavilion-design.md` in `~/.dotfiles`, with its evidence in
`docs/research/2026-12-17-dakota-pavilion.md`, by `building-from-specs` (`references/writing-a-spec.md`,
`references/planning-a-system.md`) and `dotfiles-pass`. Leave `Status: proposed`. The laptop's spec,
`docs/specs/2026-12-14-dakota-laptop-design.md`, and its research file show the house form and hold most of the
Dakota facts. This brief replaces `docs/plans/2026-12-14-dakota-migration-spec-brief.md`; that older brief stays
as input for pavilion's hardware facts and restore paths, read it, but where the two disagree this one wins.

Write no file outside the spec and its research file. Commit nothing. The session that dispatched you reviews
and commits.

## Read first

- `bluefin/DAKOTA-MOVE.md`: the laptop's move card, the document this spec replaces for pavilion.
- `bluefin/dakota-move-log.md`: the laptop move's log. Every row with a "runbook change" cell is input. Fold in
  each one that applies to pavilion, and list the rows you leave out with a reason in the research file.
- `bluefin/SECOND-WORKSTATION.md` "Hardware": the HP crash, its cause, and the other three hardware issues.
- `docs/STATUS.md`: the laptop's loose ends and the `pavilion-claude` agent's expiry (about 2027-01-20).
- `~/Projects/dubplate/STATUS.md`: dubplate's state. Pavilion's move waits on it.
- `docs/decisions/` 0005 to 0008 and the laptop spec's Task 6 (`runbook-rewrite`).
- `~/.claude/docs/bluefin-admin/secrets.md`, the `proton-pass` skill, and `~/.claude/docs/unattended-work-guards.md`.

## Intent, in Geoff's words (2026-12-17)

- "My goal is to learn from the thinkpad migration to make the experience much smoother."
- "The samba music share should be eliminated, the home directory should be cleaned and pruned before the
  migration."
- "During the migration, I'll install dakota, then claude code. I'll establish a remote control session with the
  thinkpad. The installer medium will have instructions for claude, and all the passwords it needs to get
  started. The goal is minimal work on the part of the user, with claude code driving the pavilion setup after
  it's been wiped."
- "I'll migrate Pavilion once dubplate is up and running, so we won't need to worry about music."
- "We'll need to test the hp setup first, which I'm assuming we can just do with the bootable usb-c drive. Once
  that's proven we can do 2" (2 = the gaming image).
- Still standing from the older brief: "minimally disruptive, and won't leave behind a bunch of cruft"; "all the
  work done to make bluefin work on this HP hardware is preserved"; "good gaming experience".
- Geoff's three rules from the laptop log: the fewest owner steps, all front-loaded in one opening sitting;
  Claude open on both hosts with Remote Control on from step zero (2026-12-17); an encrypted bundle on the
  installer stick.

Failure even if it works: Geoff does more than the counted owner steps; pavilion crashes at boot after an update;
music, Samba, or other dropped pieces come back; a secret is left on the stick or in the repo after the move.

## Decisions Geoff made

1. **Music goes.** Pavilion moves only after dubplate is live on orpheus. Nothing music-related returns: `~/Music`
   (42 GB), the Samba share (`bluefin/etc/samba/smb.conf.pavilion`) with its firewall and SELinux pieces,
   `fresh-tracks`, beets, pavilion's stopgap Navidrome, and the nightly music backup. The repo's copies and
   references go too (search for them: `check-drift`, `fresh-tracks`, `home-archive.sh`, `etc-drift.md`, and
   whatever else a search finds). Chromium goes as well; Chrome is the test browser.
2. **The home is pruned before the archive.** A survey on pavilion sorts every top-level folder into keep,
   drop, or "yours to decide". Caches and anything the restore rebuilds are dropped without asking. Geoff
   decides the rest from one list. The archive is made from the pruned home.
3. **The move kit (approach 2 of 3).** One command on the old system, before the wipe, builds everything: the
   pruning survey, the archive with its verification from R2, fresh Proton agents for pavilion, a GitHub token,
   and an encrypted bundle on the installer stick. It also copies the HP fix script onto the stick. The
   approaches passed over: patching the laptop card with roles swapped (the laptop spec's queued plan, which
   keeps a step-by-step document Geoff called far too many steps), and baking the kernel arguments into a
   derived image with `kargs.d` (bootc's documented route, but an image pipeline, which design-scale rules out).
4. **The bundle is `age` passphrase mode.** Geoff types the passphrase once, in the opening sitting. A script,
   never Claude, opens the bundle. The stick is wiped once the move ends. Record the bundle as an exception to
   the house rule that secrets live only in the age store and Proton, with the wipe as its end (a decision
   record).
5. **The bundle holds:** Claude's instructions, the facts file, two fresh Proton agent tokens minted before the
   wipe (`pavilion-claude`, `pavilion-scripts`), a GitHub token, and Geoff's account password. The password lets
   Claude run `sudo` and unlock the login keyring after its own restarts.
6. **Disk unlock is TPM.** Pavilion boots to the login screen with nobody there. Geoff chose this before
   Claude corrected the caveat, and he hasn't answered the correction, so the caveat goes in the spec's
   questions for him (see the calls below).
7. **Auto-login is on during the move and off at the end.** Pavilion's GDM today has no auto-login
   (`bluefin/etc/gdm/custom.conf.pavilion`).
8. **The image is the gaming image, reached in order.** Install `dakota-nvidia` from the standard ISO (there is
   no gaming ISO), prove the HP fix, `bootc switch` to `dakota-nvidia-gaming`, prove the fix again, then
   restore. If crash lines show on the gaming kernel, `bootc rollback` and go on without the gaming image.
   Solasta's mods move from the Flatpak Steam folders into native Steam's layout (the older brief lists the
   paths).
9. **Remote Control.** After the install Geoff starts Claude Code on pavilion and connects it to the laptop's
   session over Remote Control. The laptop's session works from a written helper brief in the repo. Geoff said
   he installs Claude Code; Claude proposed that the one first-boot command installs it. Pick one in the spec
   and list it as a call.

## Calls Claude made, to carry into the spec's list

- TPM's caveat, for the spec to put in front of Geoff: Dakota binds PCR 7 only (dakota issue #2017), and with
  Secure Boot off, someone holding the whole machine could get a root shell at boot, so TPM then protects only a
  disk taken out. Turning Secure Boot on later breaks the unlock until the TPM is enrolled again. Claude's call:
  Secure Boot stays off and TPM stays, unless Geoff says otherwise.

- The test boot comes first and can run now, independent of dubplate. The stick holds the laptop's testing ISO
  with the plain entry as default, so the HP boot entry must be added back. The test boot proves: the firmware
  loads Dakota's 163-character boot path (bootc #2585, reported on HP business laptops only), the HP fix holds
  on the standard kernel (crash lines counted in the boot log), the NVIDIA driver loads (the live session may
  use the basic driver, so the full proof can wait for the installed system), and the installer sees the SSD as
  a plain drive (the Optane pairing hid it in October; it was disabled and `wipefs` run). Use whichever ISO
  carries the fix for the "disk already used" installer bug at that time.
- The live-session order needs checking: the installed boot entry doesn't exist until the installer writes
  it, so say what the fix script edits and when (the stick's entry for the live boot, the installed entry
  before its first boot). Say how the arguments reach the new entry after `bootc switch` and after
  `bootc rollback`; that is the same open question as persistence.
- The fix script carries both argument forms: `module_blacklist=intel_lpss_pci,hp_wmi,hp_bioscfg` (the driver is
  a module on Dakota's standard kernel) and `initcall_blacklist=intel_lpss_pci_driver_init` (in case the gaming
  kernel builds it in; nobody found whether it does). Keep the NVIDIA and `simpledrm` arguments pavilion has
  today unless Dakota's NVIDIA image makes one unnecessary; check.
- Kernel-argument persistence is unproven: dakota #2150 (a hand-edited booted entry survives `bootc upgrade`
  with bootc 1.17.6) against #1310 (no supported path). The laptop runs a harmless marker argument through its
  next update to settle it. Fallback if it doesn't survive: a small unit in `/etc` that adds the arguments to
  each new boot entry. No image pipeline.
- The one risk with no fallback is the firmware failing to load the boot path. Then pavilion stays on Classic,
  and a non-HP motherboard becomes the question for Geoff. A BIOS newer than F.24 exists (F.27 to F.31 on
  forums) but nothing says it fixes the ACPI collision, a flash can't be undone, and it isn't part of this plan.
- Owner steps are counted across every phase (the test boot, the pre-wipe sitting, the live session, and
  install day), numbered in one list, and the count is a done item where any extra hands-on step counts as a
  miss. The pre-wipe sitting holds at least the Proton sign-in that mints the agents, the pruning list, choosing
  the passphrase, and entering the account password by dialog. After the install, about seven: the first-boot command with the passphrase and Claude sign-in; connecting Remote Control;
  Firefox Sync; the Claude extension in Chrome; Steam Guard; importing Authenticator from the laptop; a final
  look. In the live session before that: the HP fix script, then the installer with TPM unlock. Then one login,
  Wi-Fi, and the one command.
- The tools that drive chain tabs (`claude-as chain --tab`, the `claude-kill` tab rule, the 18 GB tab cap) are
  keyed to Ptyxis. They must work in Ghostty before pavilion moves, because chains run on pavilion. Check first
  whether the laptop's loose ends already cover this.
- This spec rewrites the move document itself, in place of the laptop spec's Task 6 step 2. Task 6 keeps its
  other items. Say so in both specs' terms, and name the line the laptop spec needs changed.
- Dakota facts are re-read at move time; Dakota moves fast.
- The laptop log's runbook changes are folded in without asking Geoff (the short launch script that passes the
  start prompt and checks its own flags, Proton first, facts passed between hosts by file, corrected Syncthing
  counts, each item's vault named, the session started outside `~`, and the rest).

- The restart story has no mechanism yet, and it is a least-proven assumption. Decisions 5 to 7 promise Geoff
  types nothing after the first command, so the spec must say where the decrypted password lives between
  reboots, what relaunches Claude after one, and how the login keyring unlocks without a prompt, and reconcile
  that with decision record 0008. Rehearse it on the laptop, which already runs Dakota, before the spec names
  its commands.
- The end of the move removes, besides the stick's contents: the secrets staged on pavilion's disk, the
  GitHub token, the R2 archive once its keep period passes, and auto-login.
- Verdicts the older brief left open: the Avahi name, the firewall zone, and the `/var/home` paths in pavilion's
  three units and sudoers.
- On the rollback branch (no gaming image), Solasta stays in the Flatpak Steam folders.

## Gating

A chain launches every task with no parent at its first tick and can't wait on an outside event. Sort the
tasks into three groups and express the waits with `Parent:` lines and Ask stops:

1. Lands now: the stick's HP entry, the fix script, and the test boot's checks.
2. Waits on the test boot's result: everything that builds the kit.
3. Waits on dubplate and the wipe: removing `fresh-tracks`, the Samba config, the music backup, and their
   `check-drift` legs. Classic pavilion still runs these, so an early merge breaks it.

## Facts still pending

The older brief said not to dispatch the writer until the test boot results are in. Geoff said "write it up"
before the test boot ran, so the spec carries those results as pending: the test boot is the first thing that
runs, and every install-day step waits on it. Each pending fact names the task that waits on it. Order the tasks so the least-proven assumption goes first.

## Shape and scale

- Design-scale (Geoff rejects ballooning designs): no new monitoring, no image pipeline, no extra review rounds.
- The spec names the merge stops, the minutes per task from `task-report`, and a `Tier:` per task by
  `claude-show-merge --ask-only glw907/workstation`.
- Usage on 2026-12-17: all models 70 percent, Fable 32 percent, resetting 2026-12-18.
- No home paths with a username, no item titles, no secret values, in the public repo.
