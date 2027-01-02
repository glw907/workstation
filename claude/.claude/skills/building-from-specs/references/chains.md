# Chain details

The parts of a chain that `SKILL.md` "Chains" points to: the steps of a tick, the closeout, a parent sent back or
rejected, and a restart. The rules of a chain stay in `SKILL.md`.

## A tick

Each tick runs these in order, then ends its turn. `<r>` is the repo as `owner/name`. "The deviation line" is the
spec's header line `Merge rule: deviation`, where it counts for the pull request by `SKILL.md` "Merging".

1. Read the spec's `Status:` line. When it reads `done`, run "Closeout" from its first step unless this session
   already finished it, write the sitting note of step 7, cancel the loop through `CronDelete`, and end the tick. On anything else but `approved`,
   launch nothing and end the tick.
2. Find each chain task's session in `claude-sessions --all`, and on its exit 2 launch and merge nothing: the
   row with its `name` and the newest `startedAt` whose `cwd` is under the repo's checkout. Its `state` reads `done`, `failed`, `blocked`,
   `stopped`, or `working`. Print each `working` task's `ageMin` beside its clause, `clauseMin`. Read its
   branch from the row's `worktree`, or its `cwd` when that is null, with `git -C <worktree> branch
   --show-current`, or take `worktree-<name>` for a task with no row. Read its number `<n>` with
   `gh pr list --repo <r> --head <branch> --state all --json number`, then `gh pr view <n> --repo <r> --json number,isDraft,state,body,comments`.
3. A task is ready when its `state` is `done`, `blocked`, or, under the deviation line, `stopped` with a
   `reviewedSha` that is the head commit, `isDraft` is `false`, the pull request `state` is
   `OPEN`, and its checks pass as `SKILL.md` "Merging" step 2 says, where a pending run makes the task wait
   and a failing check that the default branch's newest completed run shares doesn't block.
   Without the deviation line, the body's `task-score` comment, parsed as JSON since sessions write it with or
   without spaces, must also read `"verdict":"accept"`, `"openFindings":0`, and `"unmet":0`. With it, the script of
   step 4 reads the score itself.
4. In chain order, a ready task goes to the script when its pull request has no `ask` row for its head commit, or
   with no `head`, in `${XDG_STATE_HOME:-~/.local/state}/claude-show-merge.jsonl` (a second run there posts another
   comment). Without the deviation line, it must also be one that `claude-waiting` prints as `tier show` or that the
   spec's merge terms cover ("Merge terms"). The tick runs `claude-show-merge <r> <n> --spec <path> --task <name>`
   itself, from the main checkout of `<r>`, with the path and name from the body's `From spec <path>, task <name>.`
   line. It adds `--terms` only for a covered task without the deviation line. It never runs
   `--dry-run` followed by `gh pr merge`: the allow rule covers only the script, and its checks make the call.
   On exit 0, which is merged, and on no other, run `SKILL.md` "Merging" step 4, then `claude-task-close <r> <n>` as its own
   call by step 5, then the repo pass skill's "After a merge", only when it has one.
   Exit 1 is an ask, and the pull request and its children wait for Geoff. Exit 2 is a failed read, and the next
   tick tries once more. Exit 3 is a wait, such as a review still running, and the next tick tries again. Exit 4
   comes only under the deviation line and sends the task back by step 6.
5. A task with no session and no pull request launches at once with no parent, or once its parent has merged and so
   has every task its `Hold:` line names, when it has one. Its parent comes from its `Parent:` line in the spec on the default branch, or from the inline parent text of a spec approved before that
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
   whose `ageMin` is past its clause gets one bare `claude stop <id>`, and step 4 still merges its pull request when
   step 3 finds it ready. No other step stops a working task. A refused launch is a task session that
   is not `working` at the first tick after its launch, with no pull request, or a launch with no
   `claude-sessions` row by that tick. It is retried once, and a second failure stops the branch. Otherwise, a
   task not resumed this tick that reads `failed` or `stopped`, reads `done` or `blocked` with no pull request, or
   with an open one that is neither ready nor waiting on a pending run, ended with a draft or a short `task-score`,
   or whose pull request closed unmerged, stops its branch. The rest of the chain goes on.

   Under the deviation line, a task is sent back at most twice before it stops its branch. Two things send it back:

   - Exit 4 at step 4. The goal quotes each `back` line the script printed.
   - A time clause that ended: the task reads `stopped` or `failed` and isn't ready by step 3, or `done` or `blocked` with a draft pull
     request. A `## For Geoff` heading doesn't bar it. The goal is the remaining items. A task that a restart
     stopped isn't one, since relaunching it is Geoff's call ("A restart, a dead session, or a pause").

   For each new send-back, count the `Sent back at` comments on the pull request. At two, launch nothing and stop the
   branch, which is stop 9. Otherwise comment `Sent back at <UTC time>: <reason>.` first, then run `launching.md` "A
   send-back launch". The close there removes the task's session row. An open pull request whose newest `Sent back at`
   comment has no session row after it is therefore a send-back still to launch, and not a new one. Launch it with
   that comment's reason, whatever the count, and write no second one.

   A launch that a check of `claude-task-launch` refuses, such as the lane count, is tried again at the next tick.
   When the close refuses, a step it runs fails again, or two launches each leave no session row by the next
   tick, comment `Send-back stopped at <UTC time>: <what it printed>.`, stop the branch, and put that in the sitting
   note. A pull request whose newest such comment is later than its last `Sent back at` comment is no longer a
   send-back to launch.

   Without the line, two cases are sent back once before they stop a branch, when the spec's merge terms cover it
   ("Merge terms"). A task whose time clause ended, reading `stopped` or `failed`, or `done` or
   `blocked` with a draft pull request whose body holds no `## For Geoff` stop, is relaunched on its branch by
   `launching.md` "A send-back launch", with the remaining items in the pull request body as its goal. A ready
   pull request that GitHub calls conflicting is sent back the same way: the session merges the default branch
   into the branch, reruns the gate, has the new head reviewed again, refreshes the `task-score`, its
   `reviewedSha` included, and pushes only that branch. A pull request that comes back stopped, or conflicting
   again, stops its branch.
7. When every task of the spec has merged, run "Closeout" first.
   With no task working, none that can launch before Geoff merges an Ask parent, no send-back
   left to launch, and no pull request that exited 2 or 3 at step 4 this tick, cancel the loop through `CronDelete` and write the sitting note: pull requests
   in merge order, each stop and why, each open pull request whose task has no session, each item under a pull request's `## Calls to check`, merged ones included, each task
   waiting on a merge, each usage figure, and the output of `claude-show-merge --report`. Under the deviation line
   the note asks every waiting question at once. When the note leaves Geoff
   something to do and tasks remain, send `claude-notify --chain waiting '<chain>: <what waits>'` once, with
   the chain session's name less its `-chain` ending as `<chain>`.

   The chain restarts without asking Geoff again in two cases: he merged the Ask pull request it waited for, or,
   under the deviation line, he answered the sitting note and the session has acted on his answer. A chain session
   then arms the loop again with the launch prompt's `/loop` line, unless its loop is still armed. Any other
   session runs `claude-as chain --tab <spec path>`. When `claude-sessions` shows the chain's session still open,
   it tells Geoff to enter that `/loop` line in the chain's tab instead.

   After any other stop, which is a branch step 6 stopped or a pull request he rejected, the session he is talking
   to asks him before it starts the chain again. On his
   yes, a chain session runs the STATUS launch prompt itself, and any other session runs
   `claude-as chain --tab <spec path>`.

## Closeout

The session that merges a chain's last task runs these steps in the same turn and doesn't ask Geoff first (Geoff,
2026-12-21). That is the tick, at its step 7, or Geoff's session, after `SKILL.md` "Merging" step 5. `<main>` is
the main checkout of `<r>`.

1. Run `claude-chain-closeout <spec path> --repo <r> --checkout <main>` as its own call. It refuses while a task has
   no merged pull request. Otherwise it closes each task's session and branch, sets the spec's `Status:` to `done`,
   adds a closing line to the repo's `docs/STATUS.md`, and pushes both records. When it names a failed step,
   fix the cause it gives and run it once more, since a second run skips what is done. A checkout in use by another
   session is no cause to fix. A step that is refused or fails again goes in the sitting note.
2. For each `File:` line, `grep` the repo's `BACKLOG.md` and `BACKLOG-ARCHIVE.md` for the file or the mechanism it
   names. With no item that covers it, file it through `standards:log-issue`. A line that names no defect, or
   an item already filed, needs nothing.
3. For each `Done:` line, read the words after `from:`, which can also name an item the spec keeps. An item can
   have several lines. Mark the item done through `standards:log-issue` when the spec folds all of it, reword it to
   what is left when the spec folds a part, and leave a kept item alone.
4. When step 1 printed that `docs/STATUS.md` is over its 60 lines, cut what the chain finished. Commit the files of
   steps 2 to 4 by name in `<main>` and push them. When `claude-worktree-busy <main>` names another session, put
   these steps in the sitting note instead.
5. Set the spec's initiative record through `log-project`: `done` when no other spec of it is open, and a dated line
   on what landed when one is. This closing needs no word from Geoff.
6. Run the command of step 1 again with `--next`. It sends the `done` notice and starts the chain of the spec that
   the `Next:` line names, when that spec's `Status:` reads `approved`. When it prints a command to run because no
   tab opened, give Geoff that command. The sitting note says what `--next` printed.

## Merge terms

This section applies only to a pull request that the deviation line doesn't govern. One opened before its spec gained
the line keeps its merge terms, and `--terms` with them.

A spec may hold a `## Merge terms` section, approved with it, that gives Geoff's merge of the Ask tasks on its
`Covers:` line in advance. To withdraw terms, delete the section. Each tick reads the section from the spec on the default branch, so
it survives a restart. No word typed in a session adds to it. It covers a pull request that changes an Ask-only
path only when its `Guarded:` line names the task too.

A covered task merges only through `claude-show-merge --terms` at step 4. The flag answers the script's tier
question, and for a guarded task lifts the Ask-only list and the 400-line cap. Every other check still runs, and a
pull request that fails one is an ask.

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
