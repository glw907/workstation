# The rest of pull request 261 on main

Status: approved (Geoff, 2026-11-28: "Zen theme spec approved.")

## Intent

Geoff, 2026-11-28: "Yes, keep the theme; write the task." Pull request 261 made Zen the daily browser on both
hosts with an Adwaita theme, and gave pavilion's Chromium one development profile. Zen on both hosts reached
`main` through other commits (`d71a3d8c` and the commits around it), and 261 now conflicts in nine files.

- Goal: the parts of 261 that `main` lacks land on current `main`, so the repo matches pavilion's live Zen and
  Chromium, and 261 closes.
- Non-goals: doing #109's laptop work, which stays Geoff's step on thinkpad-x1; moving the theme's pin.
- Failure: a link in either Zen profile still points at a missing file after the merge, or a doc still names
  pavilion's `Geoff` Chromium profile.

## What main lacks

A `git diff main zen-pavilion` of the 14 files 261 touched, read on 2026-11-28 and checked by a fresh reader,
leaves five pieces.

1. The theme: `setup_zen_theme` in `bluefin/bootstrap.sh`, called at the end of `setup_zen`, and
   `bluefin/zen/user.js`. Both Zen profiles on pavilion link `user.js` to that path, so the link is broken today.
2. The `about` and `unknown` scheme handlers in `zen.desktop`, without which `xdg-settings` replaces the stow
   link with a copy, as it did on pavilion. `chromium-browser.desktop` takes them too, to match.
3. `bluefin/etc/chromium-policies/development-browser.json` (`DefaultBrowserSettingEnabled: false`). Pavilion has
   it installed byte for byte, and the repo doesn't track it. Its "no default-browser prompt" clauses in
   `browsers.md` and the first-boot list in `bootstrap.sh` come with it.
4. Chromium's one `Default` profile on pavilion. Live, `jq '.profile.info_cache | keys'
   ~/.config/chromium/"Local State"` prints `["Default"]`, but `browsers.md`, `bootstrap.sh`'s first-boot list,
   and `SECOND-WORKSTATION.md` Part 3 step 2 on `main` still describe two profiles and a `Geoff` profile.
5. The theme's paragraph in `browsers.md`, with its undo; its clause in `software-tiers.md`; its first-boot check;
   the laptop's seven-step entry in `SECOND-WORKSTATION.md` "Changes to carry to thinkpad-x1"; and `Adwaita` in the
   House Vale vocabulary.

The branch's text is the source. Where `main` has since rewritten the same lines, `main`'s wording stands and only
the missing fact goes in. A backticked `~/.local/share/zen-gnome-theme` takes `<!-- host-ok -->`, as
`browsers.md:3` does for `~/.local/zen`, so the laptop's gate passes before its step runs. Doc edits follow the
workstation developer-docs voice (`writing-voice`).

## Approaches

Rebasing 261 would fight nine conflicts in text `main` has rewritten. Copying each missing piece onto `main` is
smaller, and it's the pick.

## When it goes wrong

The theme breaks Zen's chrome: the undo this task adds to `browsers.md` takes out the `setup_zen_theme` call,
deletes the three links, and resets `zen.theme.content-element-separation`.

## Task: the rest of 261

Name: zen-theme

Tier: ask

Files: `bluefin/bootstrap.sh`, `bluefin/zen/user.js`, `bluefin/etc/chromium-policies/development-browser.json`, `bluefin/SECOND-WORKSTATION.md`, `applications/.local/share/applications/zen.desktop`, `applications/.local/share/applications/chromium-browser.desktop`, `claude/.claude/docs/bluefin-admin/browsers.md`, `claude/.claude/docs/bluefin-admin/software-tiers.md`, `vale/.config/vale/styles/config/vocabularies/House/accept.txt`

Starts from `main` and reads pieces with `git show zen-pavilion:<path>`, never a merge. It runs nothing from
`bootstrap.sh`, since the links it makes would point into the worktree. The denials log holds no refusal of
`git show`, `grep`, `cmp`, or the gate in 30 days. Reviewer: `standards:diff-reviewer`. 45 minutes, against the
repo's 35-minute median path (`task-report`), since it edits four docs.

| Done item | Command | Today | Holds when |
| --- | --- | --- | --- |
| Theme prefs | `test -f bluefin/zen/user.js; echo $?` | 1 | 0 |
| Theme step | `grep -c setup_zen_theme bluefin/bootstrap.sh` | 0 | 2 or more |
| Launchers | `grep -c 'x-scheme-handler/about' applications/.local/share/applications/{zen,chromium-browser}.desktop` | 0 and 0 | 1 and 1 |
| Policy tracked | `cmp bluefin/etc/chromium-policies/development-browser.json /etc/chromium/policies/managed/development-browser.json; echo $?` | 2 | 0 |
| Theme docs | `grep -c zen-gnome-theme claude/.claude/docs/bluefin-admin/browsers.md` | 0 | 1 or more |
| No `Geoff` profile | `grep -c "Geoff's own\|his own profile\|holds only \`Geoff\`" claude/.claude/docs/bluefin-admin/browsers.md bluefin/bootstrap.sh bluefin/SECOND-WORKSTATION.md` | 2, 1, and 1 | 0, 0, and 0 |
| Laptop entry | `grep -c development-browser.json bluefin/SECOND-WORKSTATION.md` | 0 | 1 or more |
| Gate | `bash scripts/gate.sh` | passes | passes on the last commit |

## After the merge

Geoff's session pulls `main`, checks that both profiles' `user.js` links resolve, and replaces the copied launcher
with `cd ~/.dotfiles && rm ~/.local/share/applications/zen.desktop && stow -R applications`. It runs
`check-drift`, closes 261, and deletes `zen-pavilion` locally (`-D`, since Git reads it as unmerged) and on the
remote. In `docs/STATUS.md` it drops 261 from the open pull requests and adds the branch's two open steps: the
laptop's carry-over, and pavilion's `[you]` steps (Floccus in Zen, the Claude extension in Chromium's `Default`
profile, which has no extensions yet). Geoff restarts Zen, and the sidebar is Adwaita gray.

## Backlog sweep

`grep -n -i 'zen\|theme\|chromium' BACKLOG.md`: six lines in four items. #109 is reworded to the branch's text
(pavilion done, the laptop left). #127 stays. The router item at line 271 and the approval-queue item at line 363
are unrelated.

## Calls Claude made

- The Chromium profile facts come along: they are 261's and true on pavilion, and leaving them keeps docs that
  name a profile in the trash.
- The pin stays at `33c8da4`, the commit pavilion runs, though upstream's head is now `d98b658`.
- Ask, since every `bluefin/**` path is on the Ask-only list.
