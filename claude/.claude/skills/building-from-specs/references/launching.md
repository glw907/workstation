# Launch checks

The checks `SKILL.md` "Launching a task" points to, and what the launch line's `--settings` value holds. The
session Geoff is talking to runs checks 1 and 2 before a launch, and `claude-task-launch` runs checks 3 to 6. A
session that meets one of them mid-run can only end early.

When a check fails, the script launches nothing, prints `check <number>:` with what it read, and exits 1.

At a chain's start, the chain session runs the script once for each repo the chain's tasks build in, on the first
task there, with `--print` and without `--tick`. That runs checks 3 to 6 and launches nothing, and it is the only
time a chain runs check 3. When any check but 4 fails, the session tells Geoff and doesn't arm the loop. Each
tick reads check 4 again.

## Before a launch

1. Every secret the task needs is in the store, checked by name.
2. Each repo whose CI the task needs can run CI today. `gh repo view <owner/repo> --json visibility` answers for
   a public repo. A CI run that starts no job is read from its annotation, never fixed as a failing test.
3. At a chain's start or a launch outside a chain, each workflow's newest completed run on the default branch
   passes, and no job of a workflow that runs on `pull_request` took over 80 percent of its `timeout-minutes` in its last ten completed runs. A tick
   skips this check with `--tick`, because one flaky run would stop every later launch with nobody there to read
   it. A spec waives a repo with the sentence `This spec waives <owner/repo> at launch check 3.`, in those words.
4. On pavilion, fewer than four task sessions are working. A `claude-sessions` row counts when its `state` is
   `working` and its `clauseMin` isn't null, so a tab, a chain's included, never counts. A row with a `parent`
   doesn't count, because it is a child of another session, such as an eval run. When `claude-sessions`
   exits 2, nothing launches.
5. The main checkout isn't `ahead` of the remote, since the task's worktree starts from the remote and would miss
   a local commit. At a chain's start Geoff pushes the commit or drops it. With `--tick` the launch goes on, and
   the script adds a line to the goal that tells the task session to leave those commits alone.
6. The goal's condition holds 8,000 characters or fewer, counted on the text after `/goal `. A goal of that
   length ran on 2026-12-21 (`docs/research/2026-12-21-chain-probes.md` in the workstation repo), and no longer
   one has been tried.

## The `--settings` value

It holds three keys for this one session. `permissions.denyInsteadOfPrompting` turns a call that would wait on
a prompt into a refusal, so the session keeps working. `env.CLAUDE_TASK_SESSION` set to `1` makes
`claude-git-guard` deny every merge the session tries, so it can't merge. `worktree.baseRef` set to `fresh`
starts the worktree from the remote's default branch. Never set any of the three in `~/.claude/settings.json`:
the first would refuse every prompt in Geoff's own sessions, the second would stop his session merging, and
the third would change every other worktree.

## A send-back launch

"Send back" (`SKILL.md` "Merging") launches a fresh session on the branch of the task, `worktree-<name>`. The launch line starts its worktree from the default branch, and the old worktree still holds the branch, so the session Geoff is talking to frees it first.

1. Run `claude-task-close <r> <n> --send-back` as its own Bash call. It keeps the remote branch, and refuses when
   the worktree holds work the remote lacks. When it prints `nothing was removed`, remove nothing and tell Geoff what it printed. When a step is
   refused, run the steps it printed as "Merging" step 5 says.
2. Launch under the name of the task. The goal quotes what Geoff said, and it tells the session to fetch, to run
   `git checkout -B worktree-<name> origin/worktree-<name>` in its worktree, and to push only to that branch. The
   goal also tells it to refresh the `task-score` in the pull request body on every push, its `reviewedSha`
   included, so that the body matches the head the review read.

A chain's tick runs these steps itself, quoting the reason in the goal in place of Geoff's words
(`chains.md` "A tick" step 6). For a spec with the header line `Merge rule: deviation`, it does so at most twice
a task, when `claude-show-merge` exits 4 or the task's time clause ended. For any other spec it does so once, for a
task that timed out or a pull request that conflicts, and only when the merge terms cover the task.
