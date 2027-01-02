---
name: building-from-specs
description: "Builds work from an approved spec by Claude Code's documented flow. A fresh session builds one task under /goal, a fresh subagent reviews the result against the spec, and the work ends in a pull request that merges when its checks pass or Geoff approves it. Use when writing a spec, launching or running a task session, reviewing a task's result, writing its pull request or report, merging a pull request, or deciding whether work is \"Light work\" or a change is small enough to land directly. Also use when a project file or a repo skill names pass-core, a pass, a plan, an executor, or a conductor."
---

# Building from specs

Work that neither "Light work" nor "Direct changes" covers runs in four steps, each one Claude Code's documented way
of doing it.

1. A spec is written and Geoff approves it. `references/writing-a-spec.md` says what a spec carries, and
   `references/planning-a-system.md` how its hard-to-reverse choices are found.
2. A fresh session builds each task under `/goal`. The goal is the task's written definition of done.
3. A fresh subagent reviews the result against the spec.
4. The work ends in a pull request. Geoff approves it in his terminal and the session he is talking to merges it,
   or `claude-show-merge` merges it without his word when every check passes ("Merging").

A spec is the approved design. A task is one independent piece of it that ends in one pull request. A step is
one piece of work inside a task. A goal is a task's done items. A session is one Claude Code conversation. Where
a project file or a repo skill says pass, plan, executor, or conductor, read task, spec, and session; no session
plays the conductor.

A repo's skill holds that repo's gate, CI watch, and checklists: `cairn-pass` for cairn-cms, `site-pass` for the
site repos, `dotfiles-pass` for the workstation repo. Read it before the first step of a task there.
`references/repo-files.md` lists the files every repo carries and what each one holds.

## Launching a task

The session Geoff is talking to launches each task, after the checks in `references/launching.md`.

A task starts from the default branch. A child launches only after its parent merges ("Chains").

Write the goal's condition to a scratch file, then launch with this script as its own Bash call. A tick adds
`--tick`.

```bash
claude-task-launch --name <task-name> --model <model> --effort <effort> --goal-file <file> \
  --spec <spec path> --repo <owner/repo>
```

It runs launch checks 3 to 6, then this line from the repo's main checkout, so that Claude Code makes the task's
worktree itself. A session that starts inside a worktree someone else made asks before it commits, and nobody is
there to answer. When the script's launch is refused, add `--print`, which launches nothing, and run the line it
prints from that checkout.

```bash
claude --bg --name <task-name> --model <model> --effort <effort> --permission-mode auto \
  --settings '{"permissions":{"denyInsteadOfPrompting":true},"env":{"CLAUDE_TASK_SESSION":"1"},"worktree":{"baseRef":"fresh"}}' \
  '/goal Load `building-from-specs` first. <condition>'
```

`references/launching.md` says what the `--settings` keys do and where they must never go. The script puts
``Load `building-from-specs` first.`` in front of the condition when the file leaves it out.

The condition names the spec's path and the task and lists the task's done items. A checker model reads only the
transcript after every turn, so the condition names only what a transcript can show, never a review verdict, a
route, or the session ending. It ends with this exit sentence, its time clause at twice the task's planned minutes:

```text
The goal is met when each item holds or is listed unmet with its reason in the pull request, and the pull
request is marked ready or is a draft that says what remains, or stop after 150 minutes.
```

The checker ends a run near the clause and is no hard timer. A session that launches a task outside a chain
starts a watcher in the same turn (Geoff, 2026-11-23). `references/watcher.md` has the command and the stop.

## A session at work

A task session reads, edits, tests, and commits without asking. It builds what its goal covers. Work it finds
beyond the goal goes to the backlog through `standards:log-issue` and is named in the pull request. A grant in a
spec authorizes a mechanism or a boundary, never more work.

It works in another repo or worktree by absolute path and `git -C`. It pushes only the branch it created, after
every commit, and opens a draft pull request on the first push.

Only a task's session writes on its branch while it runs. Another session reads that branch's state before it
writes there, and waits until the task session has ended.

A session that starts other sessions stops each one before it ends, pass or fail, except a chain session it
opened with `claude-as chain --tab`, which Geoff then talks to and which it never stops. A session it can't
trace to its own run it leaves alone and names in its report.

A failure gets a fix for its traced cause. A cause that returns gets one structural fix. No retry count ends a
task; only the time clause does.

A task that must touch a real account removes what its runs added before it ends and lists what it couldn't
remove.

A tidy of code the task touches, or a larger refactor, follows `references/tidying.md`.

## Chains

Each task's `Parent:` line names the task whose work it needs, or none. A child launches from the default branch
once its parent has merged. A task with no parent launches at the first tick, and two children of one parent run
side by side. A spec's `Status:` line reads `proposed` until Geoff approves it. The session he is talking to then
writes `Status: approved` with the date and his words, and commits it before it arms the loop.

A chain runs in a session of its own, never in the session that designed it, and Geoff is asked every time
before a session starts one (Geoff, 2026-12-10), except the approved spec a finished chain's `Next:` line names
(Geoff, 2026-12-21) and a chain that only waited for him to merge an Ask pull request or to answer its sitting note under
the deviation rule (`references/chains.md` "A tick" step 7).

Geoff starts a chain in the session he talks to, from the repo's main checkout and without the launch line's
`--settings` (this session is the one that merges). He starts it with `claude-as chain`, or the session that
approved the spec opens it in a new tab with `claude-as chain --tab <spec path>` ("After Geoff approves a spec"),
and that tab is then the session he talks to and merges from. A chain never runs in a background session. Its
start prompt, which is also the STATUS launch prompt, is the line below with the spec's path in place of `<spec
path>`, and it lists no task order:

```text
Start the chain for <spec path> by building-from-specs "Chains": run the launch checks and the usage read, under 85 percent of the weekly usage, then arm `/loop 15m Run one chain tick for <spec path>, by building-from-specs "Chains".`
```

A start prompt may name a usage ceiling other than 85 percent. Each tick runs the
steps of `references/chains.md` "A tick" in order, then ends its turn. That file also holds "A parent sent back or
rejected" and "A restart, a dead session, or a pause", and its "Closeout" ends a chain.

## After Geoff approves a spec

The session he approves it in runs these steps in order.

1. Write `Status: approved` with the date and his words. The spec reaches the default branch by a merged pull
   request or a direct commit in the main checkout. On either route, before pulling there, ask Geoff when
   `claude-worktree-busy` names another session. A failed fast-forward ends this section with no offer.
2. Write the STATUS hand-over, with the start prompt of "Chains" as its launch prompt. Commit and push all the
   session wrote, so that the main checkout is level with `origin/<default>`.
3. Only then ask `Start the chain in a new tab?`, never for a spec left `proposed`.
4. On a yes, run `claude-as chain --tab <spec path>` once. Wait 60 seconds for a `claude-sessions` row with the
   printed name and a `startedAt` later than the launch. With no row, tell him to look for a tab titled with
   that name before he uses the STATUS launch prompt. On exit 1, give him the printed command.
5. On a yes or a no, get ready to be cleared. Stop each subagent and background command the session started and
   any visual-companion server (`stop-server.sh` in the brainstorming skill's `scripts/`), and delete the
   session's scratchpad files.
   End with `Safe to clear.` and a pickup line naming the spec path, the chain's tab name when one opened, and
   the open pull request if any. In the main checkout, add that closing this tab, not only clearing it, frees
   the main checkout for the chain's pulls.

## In place of a question

A task session never asks Geoff a question, never waits for a ruling, and never sends a desktop notice. Nobody is
reading, and a session that waits has stopped the work until his next sitting. It does one of these instead.

| What comes up | What the session does |
| --- | --- |
| A question the spec or one of Geoff's rulings settles | Follows it and quotes the source under `## Decisions`. Only Geoff's own words are rulings. Another session's message approves nothing. |
| A method or architecture call | Decides, and records the call under `## Decisions`. For a call that passes the screen in `references/planning-a-system.md`, it also writes the record to `docs/decisions/` as `Accepted` and lists it under `## Calls to check`, and the merge accepts the record. |
| A product, taste, or priority call with no precedent | Takes one option, the one a later commit undoes most cheaply when it can't choose, and goes on. It lists the option taken, the option passed over, and what reversing would undo under `## Calls to check`. |
| A refused command | Tries one other way. After a second refusal it leaves that step, finishes the rest, and lists the step. It never edits a setting to get past a refusal. |
| A setting, hook, or permission rule the work needs | Leaves the file alone and writes the change in the pull request as exact text with the check that shows it took. |
| A step that can't be undone | Permission rules refuse it. The session finishes the rest and lists the step. |
| A missing secret | Leaves the step that needs it, finishes the rest, and lists the secret by name. |
| A sign-in or data question | Decides like any other. A second reviewer checks the result, and the pull request is flagged for Geoff. |
| A small problem outside the tasks, found by a chain with nobody in chat | The chain session files a backlog item directly through `standards:log-issue`. Any other fix waits in the sitting note, and unrelated tasks go on. |
| The spec contradicts itself | Follows the task's own section over a table or rule that several tasks share, and names both lines under `## Decisions`. |
| Behavior the spec doesn't name | Adds it only when a goal item or a BLOCKING finding needs it, keeps it small, and lists it under `## Decisions`. Anything else goes to the backlog. It loosens a check only as far as the spec's design forces. |
| A goal item nothing can meet | Marks it unmet with the reason. It never drops an item, and never edits the goal or a test to match what it built. |
| The time clause is reached, or a rule's condition fails | Commits, pushes, writes what is left in the draft pull request, and ends. |

A session that finds a goal item wrong applies its finding to every path that shares the rule and names the item
in its report. The goal stays as approved, because Geoff approved those words and the reviewer reads against them.

## Gates and review

The repo's gate passes before the pull request is marked ready, and CI carries the whole suites. A pull request
with a red gate or check is never ready, unless the default branch shares every red. If the goal needs green CI,
the session waits on CI before it writes its report.

A red is shared in two cases:

- A goal item, the gate's included, is shared when every failing test, leg, or line in it also fails on
  `origin/main`. To check, run `git worktree add --detach "$CLAUDE_JOB_DIR/tmp/main" origin/main`, run the item's
  command there with `env -C "$CLAUDE_JOB_DIR/tmp/main"`, then remove that worktree with no force flag. Leave a
  shared item out of `unmet`, count it in `unmetOnMain`, and list it with both outputs under
  `## Findings outside the task`.
- A failing CI check is shared as "Merging" step 2 says.

Before the review dispatch, the session runs the built-in `simplify` skill on the branch against the default
branch, as in `/simplify the committed changes on this branch against main, then commit your fixes`. `simplify`
commits its fixes in their own commit (<https://code.claude.com/docs/en/commands>).

Before the pull request is marked ready, the task session dispatches a fresh subagent to review the whole branch
against the task's goal. The brief gives the spec's path, the task's name, and the branch's commit range, and
nothing about how the work went. A task that takes outside input says in its spec who is trusted, and the brief
quotes that line. The reviewer checks that every requirement is built, reports each gap that affects
correctness, and skips style.

- `standards:diff-reviewer` reads every task.
- `standards:web-auth-security-reviewer` also reads sign-in and data work.
- `standards:visual-verifier` also reads rendered UI.

A fix verdict gets one second read, and the final verdict goes in the `task-score` as the builder's report. The
review names the commit it read, and a product commit after that needs a new review before the session ends. BLOCKING findings still open after the second read go under
`## For Geoff`, and the rest stay in the body. The session fixes a BLOCKING finding even when the fix
adds small behavior the spec didn't name. It leaves one unfixed, under `## For Geoff`, only when the fix would meet
stops 1 to 5 of "The deviation rule".

Every claim that something works quotes the check that proves it, run on the final commit, in the environment
where it will run, inside the window the claim names. That holds in a report and in a closed follow-up.

A task is finished by its pull request, its checks, and its review verdict, never by its last message.

## The pull request

The body follows `~/.claude/docs/voice/written-for-people.md` and holds at most 500 words outside the folded goal
items. Its title says what is true now. Its first paragraph is the whole report made small and ends on whether
anything waits for Geoff. After that come:

1. What landed.
2. Each goal item, word for word, with its evidence, in one `<details>` section.
3. The review verdict and the count of open findings, and the sign-in or data verdict when there is one.
   `openFindings` counts only BLOCKING findings in the task's files, and a finding with no such label counts.
   Other findings in its files stay in the body, unfiled, and findings in other files go under
   `## Findings outside the task`.
4. `## Decisions`: each call the session made, with its source.
5. `## Planning misses`: each thing the spec should have said, one line each, opening with its class in brackets
   (`[mechanism]`, `[file-list]`, `[permission]`, `[design-gap]`, `[stale-fact]`, `[owner-call]`, `[no-answer]`,
   `[conflict]`, `[estimate]`, or `[ambiguous]`) and naming the line of `references/writing-a-spec.md` it would
   change. Leave the heading out when there is none.
6. `## Calls to check`: each provisional product, taste, or priority call and each decision record, one line each
   with what reversing it would undo. It stops no merge, and a chain's sitting note lists its items. Leave the
   heading out when there is none.
7. `## For Geoff`: each open BLOCKING finding, each step left, and each unmet goal item. Whether to merge is never an
   item here. A finding the spec bars from the backlog goes under `## Findings outside the task`, beside the
   review findings that heading already holds, and ends in `(barred)`, so that the closeout
   doesn't file it. Leave the heading out when nothing waits.
8. One HTML comment that `task-report` reads for the measured minutes:
   `<!-- task-score {"planPathMin": 75, "actualPathMin": 60, "fixRounds": 1, "attended": 0, "escapes": 0, "verdict": "accept", "openFindings": 0, "unmet": 0, "unmetOnMain": 0, "reviewedSha": "3f9c2a7e5b1d4c8f6a0e9b2d7c4f1a8e3b6d5c90"} -->`.
   `planPathMin` is the spec's minutes for the task and `actualPathMin` the measured ones, from the first commit
   to ready. Each of those is an integer or `null`. The score is the builder's report. `verdict`, `openFindings`,
   and `unmet` repeat the review's verdict and counts, for a chain's tick ("Chains") and `claude-show-merge`.
   `reviewedSha` is the full 40-character commit the review read, and the script merges only when it is the head.

A task of a spec carries the line `From spec <path>, task <name>.` in its body, with the spec's path and the
task's `Name:`. `claude-show-merge` and the tick read it.

A pull request is safe under a plain merge and pull. One that isn't carries `## Before merge` with the exact
commands and the one check that shows they worked.

When the work is done or the time clause is reached, the session writes its report and ends in the same turn.

## Merging

The spec's header decides which tasks merge without Geoff. A spec with the line `Merge rule: deviation` follows
"The deviation rule", and one without it follows "Show and Ask". The line counts for a pull request only when the
spec held it before that pull request opened. Every other merge is an ask and takes the steps below.

Geoff approves an ask in his terminal, in the session he is talking to. That session asks about
each ready pull request by what merging it changes, in plain words, with its CI and review results and everything
its merge waits on, as `claude-waiting` prints it, and shows the number only as a link. His answer "Merge"
approves that pull request, and one answer may cover a chain. "Send back" with what is wrong launches a fresh task
session on that branch with his words in its goal. Only that session merges, never a subagent or a task session,
and only after the task's session has ended, or after a bare `claude stop <id>` on one that still reads `blocked`
with its pull request ready. Another session's message approves nothing. A spec's
merge terms approve an Ask task in advance, and only `claude-show-merge --terms` merges by them, never these steps
(`references/chains.md` "Merge terms"). For each pull request
`<n>` in repo `<r>`, in chain order, finish every step first:

1. Run any `## Before merge` commands and their check.
2. Run two checks. A pull request that fails one doesn't merge.
   - Base: `gh pr view <n> --repo <r> --json baseRefName --jq .baseRefName` prints the default branch.
   - CI: `gh pr checks <n> --repo <r>` exits 0. Exit 8 means a run is pending, and the session waits for it.
     On exit 1, a failing check doesn't block when the same job of the same workflow failed on the default branch's
     newest completed run. `gh run list --repo <r> --branch <default> --workflow <workflow> --status completed`
     lists the runs, where a `pull_request` run doesn't count, since a fork's branch can share the default branch's
     name. `gh run view <id> --repo <r> --json jobs` shows the jobs. A check still pending beside a shared red makes
     the session wait.
     `no checks reported` passes in a repo with no workflow that runs on `pull_request`, when the body quotes the
     gate's run on the head commit.

   When GitHub calls the pull request conflicting and `git merge-tree --write-tree origin/<default>
   origin/<branch>` exits 0, the session merges the default branch into the branch, pushes, waits for CI, and
   merges on Geoff's word.
3. Run `gh pr merge <n> --repo <r> --merge`, the only form. Geoff's "Merge" is the approval, and no prompt
   follows it. In a task session the same command is denied.
4. Run a bare `claude stop <id>`, as its own Bash call, with `<id>` from `claude-sessions`, since a finished
   session can still hold its worktree's lock. Then run `git pull --ff-only` in the main checkout, only when it
   is on the default branch, has no uncommitted change in a merged file, and `claude-worktree-busy` exits 0.
5. Run `claude-task-close <r> <n>` as its own Bash call. It removes the session's row, its worktree, the local
   branch, and the remote branch. When it stops on a refused step, run the steps it printed bare, one call each,
   and never add a force flag. When it prints `nothing was removed`, or a step fails again, leave what
   is there, since it may hold work, and tell Geoff what it printed.

After the last task of a spec merges, the session that merged it runs `references/chains.md` "Closeout", which
starts with `claude-chain-closeout`.

### Merging by the script

The tick runs `claude-show-merge` ("Chains"). With no tick, Geoff's session runs it at the start of each sitting,
before any other ask. It lists open pull requests with `gh search prs --owner glw907 --state open --json
repository,number,body` and takes, in chain order, each ready one of a spec that has no `ask` row for its head
commit, or with no `head`, in the record (`references/chains.md` "A tick" step 4). Under "Show and Ask" it takes only
those that `claude-waiting` prints as `tier show`, and, with `--terms`, those whose task the merge terms cover. It
runs the script from that repo's main checkout, then shows him `claude-show-merge --report` in plain words, each
merge with its undo.

On exit 0 only, it runs steps 4 and 5, and the repo pass skill's "After a merge" when it has one. Exit 1 is an ask.
Exit 2 waits for the next sitting, and so does exit 3 under "Show and Ask". Under "The deviation rule", it runs the
script again later in the sitting on exit 3, since the first run only starts the review. On exit 4 it launches the
send-back itself, with the count and the comment of `references/chains.md` "A tick" step 6.

"Revert" from Geoff undoes a merge made without his word. His session runs step 4's pull in the main checkout, then
`git revert -m 1 <merge sha>` there, and lands it by "Direct changes". It then runs the repo pass skill's "After a
merge" when it has one. A revert that conflicts, or a pull that step 4's conditions stop, becomes an ask.

### The deviation rule

Approving the spec approves its merges (Geoff, 2026-12-27: "Only where the build has substantially deviated from
the spec."). `claude-show-merge` runs its checks, starts its own reviewer on the head commit, and merges on that
verdict unless one of these ten stops applies. The reviewer finds stops 1 to 5, and the script finds the rest.

| Stop | It applies when |
| --- | --- |
| 1. An addition that needs its own decision | The build adds something a user or caller can observe that the spec neither asks for nor implies, and it is a feature in its own right, such as a new screen, command, or API operation. |
| 2. Possible data loss | It can lose or damage stored data, or leave that data without a working backup, in a way the spec doesn't describe. |
| 3. Publishing | It publishes, deploys, changes live data, or does something that can't be undone, and the task has no `Publishes:` line that says so. |
| 4. Access and secrets | It changes who can sign in, who can see or change something, or who can read a secret, and the spec doesn't describe that. |
| 5. The checks that judge it | It weakens, skips, or deletes an assertion, a gate, or a CI check, or edits a gate, CI, merge, or launch script, and the spec neither names that nor forces it. The spec forces a change when the build it describes can't pass without it and the change gives up no more than that needs. New or stronger tests never count. |
| 6. A stop the spec declares | The task has a `Wait:` line. |
| 7. A step only Geoff can do | The pull request has a `## Before merge` section. `## For Geoff` alone stops nothing. |
| 8. A file that always waits | The diff touches a settings file, a guard hook, or the merge or launch script, even when the spec names it. |
| 9. Two send-backs spent | The task was sent back twice and still can't merge. |
| 10. No verdict | The reviewer returned no verdict in three tries. |

Small additions merge, and so does a change to a check that the spec forces (Geoff, 2027-01-01). A limit, a refusal,
a message, and a fix for a review finding are small additions. `claude-show-merge --report` lists each one as
`Not in the spec`, and the sitting note carries that list.

Tiers, merge terms, the Ask-only lists, and the 400-line cap stop nothing here. A failed check that is no stop, such
as red CI, still makes the pull request an ask. A build that contradicts the spec, an unfinished goal item, a failed
review or open finding in the `task-score`, or a file the default branch also changed sends the task back
(`references/chains.md` "A tick" step 6). A spec change Geoff approves after the pull request opened counts once the
spec's header holds an `Amended:` line with the date and his words. No session briefs the script's
reviewer or writes its verdict, because the verdict has to come from outside the build.

### Show and Ask

A Show task of a spec Geoff approved merges with no word from him when `claude-show-merge` passes every check
(Ship/Show/Ask, Wilsenach, <https://www.martinfowler.com/articles/ship-show-ask.html>). A task with no `Tier:`
line is Show when no path it changes is on its repo's Ask-only list. With no `Tier:` line, a task that its
spec's `Stops:` line names is Ask. `Tier: ask` makes a task Ask whatever it changes. A repo with no list has no
Show task, and in a spec first committed before 2026-12-21 a missing line means Ask. A Show pull request that
changes more than 400 lines, added plus deleted, is an ask. `claude-show-merge --ask-only <r>` prints the repo's Ask-only globs.

## Light work

Work takes no spec or review subagent when all three hold (Geoff, 2026-12-21):

1. It's for Geoff's machines, accounts, or household.
2. Geoff is in the session while it runs.
3. It doesn't change who can sign in or read a secret.

Claude names the lane when the work starts, and Geoff can overrule it. Read `references/light-work.md` before the
first step: it holds the edge cases and the steps. "Direct changes" says how a change to a repo lands.

## Direct changes

Work Geoff agrees to in the session lands on the default branch with no spec, pull request, or review, in as many
commits as it needs (Geoff, 2026-12-27). A revert he asks for lands the same way. These conditions hold:

1. The repo's gate passes, once, on the commit that is pushed.
2. The work isn't spec-sized. Spec-sized work is work a fresh session builds unattended, or a design Geoff wants
   to approve first. Claude says which it is when the work starts, and he can overrule it.
3. It doesn't change who can sign in or read a secret. That is full work and gets its security review.
4. His go-ahead covers publishing where a push publishes. Every push to `main` publishes in ecxc-ski, 907-life,
   aksailingclub-org, and cairn-pub. In cairn-cms, a push to a path that `.github/workflows/catalog.yml` lists does.

A direct change may touch a path that runs unattended work. `settings.json`, a hook, and a permission rule keep
tighter limits. One commit that changes only wording lands directly, and so does one allow rule that Geoff asked
for and that names its command. `references/light-work.md` says which other changes to them are light, and the rest
are full work.

Outside a spec's task, a pull request needs one of three reasons, stated ahead of the command:

```bash
CLAUDE_PR_REASON=<spec|github-tests|geoff> gh pr create
```

- `spec`: Geoff approves a spec in it.
- `github-tests`: the change needs tests that only GitHub can run.
- `geoff`: he asked for a pull request.

A repo whose GitHub rules require a pull request (only `glw907/standards` today) needs no reason. For small work
there, and for `github-tests`, Claude merges it itself with `gh pr merge <n> --repo <r> --merge` once its checks
pass.

When every changed file is Markdown that the repo's `.vale.ini` covers, and the repo's gate checks that
Markdown with Vale alone, the gate for the commit is `vale` on those files with no errors (Geoff, 2026-12-13).
A warning inside quoted words may stay. A gate with its own docs leg, such as household-it's, still runs.

## Records

A repo's `docs/STATUS.md` and an initiative's `STATUS.md` are written in the present tense and hold 60 lines or
fewer. The session Geoff is talking to keeps them, and a task session leaves them alone, because two sessions
writing one file collide. Status files, backlog lines, spec documents, hand-overs, and a chain's closeout are
committed straight to the default branch, with or without Geoff in the session. The gate and publishing conditions
of "Direct changes" don't apply to them.

## Models

Every dispatch names a model and an effort, picked by the work. Opus runs at medium unless this section says high.
A spec is written in a subagent that the session Geoff talks to dispatches with every settled decision in its
brief. That session checks the returned spec against the conversation, then dispatches the readers. Opus at high
writes the spec, since Anthropic starts most work on Opus
(<https://platform.claude.com/docs/en/about-claude/models/choosing-a-model>). Fable at high writes it only when the
spec settles an architecture decision, a use Anthropic names for Fable
(<https://code.claude.com/docs/en/model-config>). The brainstorm says which kind a spec is when it plays the design
back, and Geoff may overrule it (Geoff, 2026-12-06). A fresh reader of a spec or a design runs on Opus at high. A
second, short read runs on the model that builds the tasks and reports only what it could not build from. No
reader, reviewer, or builder runs on Fable unless a repo record names it, except the brainstorm's reader. When
`Current week (Fable)` reads 85 percent or more, Opus writes every spec. A repo record that names a model for a
spec overrides these defaults, along with any Fable read it names (Geoff, 2026-12-05).

A brainstorm runs on Opus at high in a session launched with `claude-as brainstorm`. At two points, before it
recommends an approach and before it briefs the spec writer, it dispatches one `general-purpose` subagent with
`model: fable` and `effort: high`. The brief carries Geoff's request and rulings so far in his words, the options
or the settled design, and the evidence paths, and tells the reader to edit, create, and commit nothing. The
reader returns what is wrong or missing, most serious first. When `Current week (Fable)` reads 85 percent or more,
the reader runs on Opus at high. A brainstorm in a session launched any other way tells Geoff so once and
continues.

A task is built on Sonnet at medium when its spec names each change the task makes and the task touches no
sign-in or data path. Any other task is built on Opus.

Review runs on Opus at the effort its agent pins: `medium`, or `high` for the auth and security reviewer.
Reads, searches, and mechanical edits run on Sonnet. `haiku` reads and never decides. `xhigh` and `max` are for
work where a gain has been measured.
