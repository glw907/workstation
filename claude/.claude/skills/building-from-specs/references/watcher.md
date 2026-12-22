# The task watcher

A session that launches a task outside a chain starts a watcher in the same turn (Geoff, 2026-11-23). The watcher
is this command, run with `run_in_background`. Its exit wakes the launching session.

```bash
claude-task-watch <task-name> <clause-minutes>
```

`<clause-minutes>` is the goal's time clause, twice the task's planned minutes. The script reads
`claude-sessions --all` every 60 seconds and stops no session.

- Exit 0 means the task's session is no longer `working`.
- Exit 3 means the clause passed first, and the script prints the session's id. The launching session runs one
  bare `claude stop <id>`, as its own Bash call so the allow rule `Bash(claude stop *)` matches. A task session
  pushes after every commit, so the stop loses no work, and its draft pull request stays open. If `claude stop`
  is refused, the session runs on and `claude-waiting` lists it for Geoff. With no id printed, no row had
  that name.

The launching session then reads the pull request and reports to Geoff. A session that ended with no pull
request is a refused launch, and the report gives its row's `detail`.
