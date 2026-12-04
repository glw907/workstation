# The task watcher

A session that launches a task outside a chain starts a watcher in the same turn (Geoff, 2026-11-23). The watcher
is a Bash command run with `run_in_background`. It exits once `claude-sessions --all` shows the task's session no
longer `working`, or once the task's time clause has passed. Its exit wakes the launching session.

```bash
end=$(( $(date +%s) + <clause-minutes> * 60 ))
until claude-sessions --all | jq -e --arg n <task-name> \
    '[.[] | select(.name == $n)] | length > 0 and (max_by(.startedAt).state != "working")' >/dev/null \
  || [ "$(date +%s)" -ge "$end" ]
do sleep 60; done
```

`<clause-minutes>` is the goal's time clause, twice the task's planned minutes.

When the session still reads `working`, the clause has passed. The launching session runs one bare
`claude stop <id>`, as its own Bash call so the allow rule `Bash(claude stop *)` matches, with `<id>` from that
session's `claude-sessions --all` row. A task session pushes after every commit, so the stop loses no work, and
its draft pull request stays open. If `claude stop` is refused, the session runs on and `claude-waiting` lists it
for Geoff.

The launching session then reads the pull request and reports to Geoff. A session that ended with no pull
request is a refused launch, and the report gives its row's `detail`.
