# Chain details

The parts of a chain that `SKILL.md` "Chains" points to: the steps of a tick, a parent sent back or rejected, and
a restart. The rules of a chain stay in `SKILL.md`.

## A tick

Each tick runs these in order, then ends its turn. `<r>` is the repo as `owner/name`.

1. Read the spec's `Status:` line. Unless it reads `approved`, launch nothing and end the tick.
2. Find each chain task's session in `claude-sessions --all`, and on its exit 2 launch and merge nothing: the
   row with its `name` and the newest `startedAt` whose `cwd` is under the repo's checkout. Its `state` reads `done`, `failed`, `blocked`,
   `stopped`, or `working`. Print each `working` task's `ageMin` beside its clause, `clauseMin`. Read its
   branch from the row's `worktree`, or its `cwd` when that is null, with `git -C <worktree> branch
   --show-current`, its number `<n>` with `gh pr list --repo <r> --head <branch> --state all --json number`,
   then `gh pr view <n> --repo <r> --json number,isDraft,state,body,comments`.
3. A task is ready when its `state` is `done` or `blocked`, `isDraft` is `false`, the pull request `state` is
   `OPEN`, and its checks pass as `SKILL.md` "Merging" step 2 says, where a pending run makes the task wait
   and a failing check that the default branch's newest completed run shares doesn't block.
   The body's `task-score` comment, parsed as JSON since sessions write it with or without spaces, must read
   `"verdict":"accept"`, `"openFindings":0`, and `"unmet":0`.
4. In chain order, a ready task that `claude-waiting` prints as `tier show`, or that the spec's merge terms cover
   ("Merge terms"), and whose pull request has no `ask` row for its head commit, or with no `head`, in `${XDG_STATE_HOME:-~/.local/state}/claude-show-merge.jsonl` (a
   second run there posts another comment), goes to the script. The tick runs `claude-show-merge <r> <n> --spec
   <path> --task <name>` itself, with `--terms` added for a covered task that prints `tier ask`, and with the path
   and name from the body's `From spec <path>, task <name>.` line, and never
   `--dry-run` followed by `gh pr merge`: the allow rule covers only the script, and its checks make the call.
   On exit 0, which is merged, and on no other, run `SKILL.md` "Merging" step 4, then `claude-task-close <r> <n>` as its own
   call by step 5, then the repo pass skill's "After a merge", only when it has one.
   Exit 1 is an ask, and the pull request and its children wait for Geoff. Exit 2 is a failed read, and the next
   tick tries once more. Exit 3 is a wait, and the next tick tries again.
5. A task with no session launches at once with no parent, or once its parent has merged and so has every task
   its `Hold:` line names, when it has one. Its parent comes from its
   `Parent:` line in the spec on the default branch, or from the inline parent text of a spec approved before that
   line existed, and never from STATUS, whose task lists read like a serial order. Run checks 1 and 2 of
   `launching.md`, then read `claude -p "/usage" --model haiku < /dev/null`. `Current week (all models)`, and
   `Current week (Fable)` for a Fable task, must be under 85 percent or the start prompt's ceiling, and an
   unreadable one counts as over. Launch with `claude-task-launch` and `--tick` (`SKILL.md` "Launching a task").
   When one of its checks fails, it launches nothing this tick.
6. A task that isn't `working`, whose `apiError` is true and whose open draft pull request holds no resume
   comment, is resumed with this block, the stop only when `alive` is true:

   ```bash
   claude stop <id>
   claude --bg --resume <sessionId> "Continue toward the goal."
   ```

   The tick then comments `Resumed after an API error at <UTC time>.` A pull request with that comment is never
   resumed again, and the task's age, in place of `ageMin`, counts from that comment. A task still `working`
   whose `ageMin` is past its clause gets one bare `claude stop <id>`. A refused launch is a task session that
   is not `working` at the first tick after its launch, with no pull request, or a launch with no
   `claude-sessions` row by that tick. It is retried once, and a second failure stops the branch. Otherwise, a
   task not resumed this tick that reads `failed` or `stopped`, reads `done` or `blocked` with no pull request, or
   with an open one that is neither ready nor waiting on a pending run, ended with a draft or a short `task-score`,
   or whose pull request closed unmerged, stops its branch. The rest of the chain goes on.

   Two cases are sent back once before they stop a branch, when the spec's merge terms cover it
   ("Merge terms"). A task whose time clause ended, reading `stopped` or `failed`, or `done` or
   `blocked` with a draft pull request whose body holds no `## For Geoff` stop, is relaunched on its branch by
   `launching.md` "A send-back launch", with the remaining items in the pull request body as its goal. A ready
   pull request that GitHub calls conflicting is sent back the same way: the session merges the default branch
   into the branch, reruns the gate, has the new head reviewed again, refreshes the `task-score`, its
   `reviewedSha` included, and pushes only that branch. A pull request that comes back stopped, or conflicting
   again, stops its branch.
7. With no task working, none that can launch before Geoff merges an Ask parent, and no pull request that
   exited 2 or 3 at step 4 this tick, cancel the loop through `CronDelete` and write the sitting note: pull requests
   in merge order, each stop and why, each item under a pull request's `## Calls to check`, merged ones included, each task
   waiting on a merge, each usage figure, and the output of `claude-show-merge --report`. After Geoff merges, the
   session he is talking to asks him before it starts the chain again. On his yes, a chain session runs the STATUS launch prompt itself, and any
   other session runs `claude-as chain --tab <spec path>`.

   When every task of the spec has merged and its header has a `Next:` line, the session that merged the last
   task runs `claude-as chain --tab <path>` once on the spec that line names, and doesn't ask Geoff first. It does
   that only when that spec's `Status:` reads `approved`, and the sitting note says which it found.

## Merge terms

A spec may hold a `## Merge terms` section, approved with it, that gives Geoff's merge of the Ask tasks on its
`Covers:` line in advance (`writing-a-spec.md`). Each tick reads the section from the spec on the default branch, so
it survives a restart. No word typed in a session adds to it, and it never covers a pull request that changes an
Ask-only path.

A covered task merges only through `claude-show-merge --terms` at step 4. The flag answers the script's tier
question and no other, so the review, size, and body checks all still run. A pull request that fails one is an ask.

## A parent sent back or rejected

When Geoff sends a parent back, a fresh session launches on its branch with his words, by `launching.md` "A send-back launch", and its children wait
until it merges. A parent he rejects never merges, and step 6 stops its branch.

## A restart, a dead session, or a pause

A restart stops the tick's session and every task session. At the next sitting, `claude --resume` on the chain's
session restores the loop, or a new session runs the same launch prompt, since each tick rebuilds the chain from
GitHub and `claude-sessions`. Try the resume first, with the chain session's id from `claude-sessions --all`,
because it keeps the chain on its model and its loop (<https://code.claude.com/docs/en/scheduled-tasks>). A new
chain session starts with `claude-as chain`, and a session Geoff asks to recover a chain that was started any
other way tells him so before it arms the loop. Relaunching a `stopped` task is Geoff's call. Auto mode pauses after 3 blocks in a
row or 20 in all, which halts the chain. Whether a task session launched with `denyInsteadOfPrompting`
also pauses after 3 is unknown, because the probe of 2026-12-21 met no refusal. A fixed loop expires after 7 days,
and a goal holds 8,000 characters (`launching.md` check 6).

After a crash, find the cause first with `journalctl -b -1` and `sar -r -S -f /var/log/sa/sa<DD>`, where `<DD>` is
the day of the month. Then resume one session at a time. Before each resume, record the count that
`grep -c '"type":"tool_result"'` prints on the session's transcript, the file that
`find ~/.claude/projects -name '<sessionId>.jsonl'` prints. Resume the next session only after that count rises,
which shows the previous session's first command has finished. Relaunching stays Geoff's call.
