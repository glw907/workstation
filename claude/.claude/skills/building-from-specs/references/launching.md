# Launch checks

The checks `SKILL.md` "Launching a task" points to, and what the launch line's `--settings` value holds. The
session Geoff is talking to runs every check before a launch, because a session that meets one of them mid-run
can only end early.

## Before a launch

1. Every secret the task needs is in the store, checked by name.
2. Each repo whose CI the task needs can run CI today. `gh repo view <owner/repo> --json visibility` answers for
   a public repo. A CI run that starts no job is read from its annotation, never fixed as a failing test.
3. At a chain's start or a launch outside a chain, never at a tick, the default branch's CI passes and has
   headroom, or the spec waives the repo by name. One flaky run at a tick would stop every later launch with
   nobody there to read it. The newest completed run of each workflow passes unless its conclusion is
   `failure`, `timed_out`, or `startup_failure`:

   ```bash
   gh run list --repo <r> --branch <default> --status completed --limit 20 --json workflowName,conclusion \
     --jq 'group_by(.workflowName)[] | .[0] | "\(.workflowName) \(.conclusion)"'
   ```

   For each workflow file the goal waits on, no job took over 80 percent of its `timeout-minutes`, read from
   the workflow file's job, in any of its last ten completed runs:

   ```bash
   gh run list --repo <r> --workflow <file> --status completed --limit 10 --json databaseId --jq '.[].databaseId'
   gh api repos/<r>/actions/runs/<id>/jobs \
     --jq '.jobs[] | "\(.name) \(.conclusion) \((((.completed_at|fromdate) - (.started_at|fromdate))/60)|floor)"'
   ```

4. On pavilion, fewer than four sessions are working, a chain's tick included. `claude-sessions` lists them,
   and a row with a `parent` doesn't count, because it is a child of another session, such as an eval run. When
   `claude-sessions` exits 2, nothing launches.
5. `git status -sb` in the main checkout shows no `ahead`, since the task's worktree starts from the remote and
   would miss a local commit. At a chain's start Geoff pushes the commit or drops it. At a tick the launch goes
   on, and its goal tells the task session to leave the main checkout's local commits alone.
6. The goal's condition holds 4,000 characters or fewer, counted with `wc -m` on the text after `/goal `. A
   longer one opens a session that does nothing.

## The `--settings` value

It holds three keys for this one session. `permissions.denyInsteadOfPrompting` turns a call that would wait on
a prompt into a refusal, so the session keeps working. `env.CLAUDE_TASK_SESSION` set to `1` makes
`claude-git-guard` deny every merge the session tries, so it can't merge. `worktree.baseRef` set to `fresh`
starts the worktree from the remote's default branch. Never set any of the three in `~/.claude/settings.json`:
the first would refuse every prompt in Geoff's own sessions, the second would stop his session merging, and
the third would change every other worktree.

## A send-back launch

"Send back" (`SKILL.md` "Merging") launches a fresh session on the branch of the task, `worktree-<name>`. The launch line starts its worktree from the default branch, and the old worktree still holds the branch, so the session Geoff is talking to frees it first.

1. Run a bare `claude stop <id>` on the old session, as its own Bash call.
2. Check that the remote holds the reviewed head. In the old worktree, `git status --porcelain` prints nothing, and `git rev-parse HEAD` prints the commit that `git ls-remote --heads origin worktree-<name>` prints. If not, remove nothing and tell Geoff what the worktree holds.
3. Run `claude rm <id>`. Where it keeps the worktree or the local branch, remove each as "Merging" step 5 does. Keep the remote branch.
4. Launch under the name of the task. The goal quotes what Geoff said, and it tells the session to fetch, to run `git checkout -B worktree-<name> origin/worktree-<name>` in its worktree, and to push only to that branch. The goal also tells it to refresh the `task-score` and the `Reviewed <sha>` line
   in the pull request body on every push, so that the body matches the head the review read.

A chain's tick runs these steps itself for a task that timed out or a pull request that conflicts ("A tick" step 6),
quoting the reason in the goal in place of Geoff's words, and only under an advance word.
