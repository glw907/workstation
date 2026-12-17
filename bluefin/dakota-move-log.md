# Dakota move log

The session that follows `bluefin/DAKOTA-MOVE.md` writes one row for each step and each miss, in order. The repo
is public, so a row holds no item title, no username, and no secret.

| Step | What happened | Miss | Fix | Runbook change |
| --- | --- | --- | --- | --- |
| Move 2 | Gate 2's work check on Classic, 2026-12-17. `check-drift --work-only` lists uncommitted files in cairn-cms and dubplate and household-it behind `origin`, all under restored `Projects`. Every `~/.dotfiles` branch's commits are on a remote, `~/.dotfiles` has no stash, and none of the 43 worktrees holds an uncommitted file beyond build output. The `household-it` second checkout is clean, with its commit on `origin`, and `puppy/notes.md` matches the copy in `~/Documents` | None | None | The card's note on the second checkout ("branch is gone from `origin`", "one changed file") is stale: both are settled |
