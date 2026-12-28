# Light work

Light work takes no spec or review subagent, and `SKILL.md` "Direct changes" says how a change to a repo lands.
"Not everything I do needs a full PR ceremony, and not all work fits a software development process." (Geoff,
2026-12-21)

## The three tests

Work is light when all three hold:

1. It's for Geoff's machines, accounts, or household.
2. Geoff is in the session while it runs.
3. It doesn't change who can sign in or read a secret. A login added or removed is full work.

Work that fails a test is full. It runs by `SKILL.md`'s four steps, unless "Direct changes" covers it.

A change to `settings.json`, a hook, or a permission rule is full too when it changes what an unattended Claude
session or its launcher does. A guard that only refuses bad input stays light (Geoff, 2026-12-02), as do mail
rules and server timers.

Judge by what the edit does. A repo's list of sensitive paths doesn't make an edit full: a `GOPATH` line in
`bash/.bashrc` is light, though that file also sources the secrets (Geoff, 2026-12-17). The Ask-only lists aren't
a fourth test.

| Work | Lane | Test it fails |
| --- | --- | --- |
| Mail kinds | light | none |
| Fastmail cleanup | light | none |
| Dakota laptop move | light | none |
| Quiet inbox, household-it part | light | none |
| Quiet inbox, aksailingclub-legacy part | full | 1: the club's people use it |
| Proton Pass cleanup | full | 3: it changes who can read vault items |
| Dubplate sender | full | 1: `dubplate` serves a group of members |

## The steps

1. Name the lane in one line when the work starts, with the reason. Geoff overrules it in a word. Don't ask him
   which lane to use (Geoff, 2026-11-16).
2. Play the plan back in a few plain sentences: what changes, and how the result is checked.
3. Do a dry run where the tool has one, and show Geoff what it would change before anything destructive.
4. Record a way back for each change before making it: the old value, a backup, or the commit to revert.
5. Make a change to a repo in a worktree cut from `origin/main`, and run the repo's gate there. In household-it
   that is `bash scripts/check.sh --changed`. A fix already made live is recorded in its repo the same way
   (Geoff, 2026-11-16).
6. Log each change in one line, with its way back. Work that ends in one session puts the line in the commit
   message, or in the report when nothing is committed. Work that spans sessions keeps a checklist and the log
   where its skill or runbook already does, else in its initiative's `STATUS.md` or the repo's `docs/STATUS.md`.
7. Commit, push with `git push origin HEAD:main`, and pull the main checkout under the conditions of `SKILL.md`
   "Merging" step 4. Then run the repo pass skill's "After a merge" when it has one.
8. Report only what Geoff must do himself (Geoff, 2026-11-26).

If Geoff leaves before the work is done, stop at the last finished change and log what is left. With
him away, the rest is full work.
