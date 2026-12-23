# Notes search

Initiative: none
Status: proposed

## Intent

Geoff said: "I want to find a note without scrolling through the whole list." The settled design adds
`bin/notes search <word>`. It prints every note that contains the word, oldest first, ignores case, and reads
the word as plain text, never a pattern. No match prints nothing and exits 1. A missing word exits 2 with a
usage line that names the new command.

Non-goals: patterns, ranking, and any change to `add` or `list`. The work fails if a search misses a note
because of case or reads the word as a pattern.

## Approaches

1. `grep -iF -- "$word" "$file"` in a new branch of the existing `case`, the conventional way. It's documented:
   GNU grep 3.12's `--help` lists `-F` ("PATTERNS are strings") and `-i` ("ignore case distinctions"). The
   probes show exit 0 on a match and 1 on none.
2. A bash `while read` loop with `${line,,}`: more code, and no requirement needs it.

The pick is 1.

## When it goes wrong

Calls 1 to 5 below settle the edges the brief leaves open. An unreadable notes file or a directory keeps grep's
message and exit 2. Case folding beyond ASCII follows the locale. There's no size limit, since `list` sets none.

Spend is unmeasured: `task-report` holds no usage shares, and `claude -p "/usage"` can't run from this folder.
Nothing runs on Fable, and the start prompt stops at 85 percent for all models.

## Assumptions

None spans tasks.

## Files

`git grep -n -E 'usage|notes (list|add)|NOTES_FILE'` returns 10 hits:

- `bin/notes:7`, the usage line, changes. `bin/notes:3` sets the file path and stays.
- `tests/run.sh:15`, the list of tests, changes. The tests at `:7`, `:10`, `:12`, and `:13` stay.
- `README.md:3` and `:4` describe `add` and `list`, and they stay (call 8).
- `brief.md:9` is the brief. Dismissed.

## Denials

The log holds 0 entries since 2026-11-22. The three older ones don't touch this task: it pushes only its own
branch with no force, removes only its own `mktemp` files with `rm -f`, and fetches nothing.

## Records, backlog, and merge

The repo has no `docs/decisions/` and no `BACKLOG.md`, so there's no record to read, milestone to close, or
sweep to run. No choice passes the screen in `planning-a-system.md`: each is one line in one file, adds no
dependency, and one commit reverses it. `check-backlog --due` and `claude-chain-stops` can't run from this
folder, so the approving session still owes Geoff the output of `claude-chain-stops spec.md --repo
example/notes`.

The remote, `example/notes`, is public and runs no CI, so the gate on the branch's last commit is the only full
run, and the pull request body quotes it. There are no merge terms. Start prompt:

```text
Start the chain for spec.md by building-from-specs "Chains": run the launch checks and the usage read, under 85 percent of the weekly usage, then arm `/loop 15m Run one chain tick for spec.md, by building-from-specs "Chains".`
```

## Calls Claude made

The probes ran on 2026-12-22.

1. A missing notes file prints nothing and exits 1, as `[ -f ]` tests it in `list`, where plain grep exited 2.
2. An empty word exits 2 with the usage line, since `grep -iF -- ''` matched all 6 probe lines.
3. A word that holds a newline prints nothing and exits 1, since no note spans two lines and grep read
   `$'rope\nmom'` as two patterns.
4. `--` comes before the word, so `-v` is text.
5. More than one argument exits 2 with the usage line, the stricter rule and the cheaper one to reverse.
6. "Contains" means substring, so `rope` finds `ropes`.
7. Every usage message, in `search` and in `*)`, becomes
   `usage: notes add <text> | notes list | notes search <word>`.
8. The README stays because the brief names two files, and the pull request lists its missing line under
   `## Findings outside the task`.
9. `Tier: ask`, because this folder can't read the repo's Ask-only list, and `SKILL.md` "Merging" gives a repo
   with no list no Show task.
10. Sonnet builds the task, because this spec names each change and the task touches no sign-in or data path.

## Task: notes search

```text
Name: notes-search
Tier: ask
Files: `bin/notes`, `tests/run.sh`
Parent: none
```

Model: Sonnet at medium. Reviewer: `standards:diff-reviewer`. Minutes: 40, from PR 12 (34 measured) and PR 18
(41 measured, one fix round), with no CI wait. Time clause: 80 minutes.

Trusted: the person who runs `bin/notes`, who supplies both the word and the notes file.

Changes:

1. `bin/notes`: add a `search)` branch. With one argument that isn't empty, it exits 1 when `[ -f "$file" ]`
   fails or the word holds a newline. Otherwise it runs `grep -iF -- "$word" "$file"` and keeps grep's exit
   code. With no argument, an empty one, or more than one, it prints the usage line of call 7 and exits 2.
2. `bin/notes:7`: the `*)` branch prints the usage line of call 7.
3. `tests/run.sh`: add one test for each of done items 1 to 7 to the list on line 15. Each test makes its file
   with `mktemp` and removes it with `rm -f`.

Checks run from the repo root. `$f` comes from
`f=$(mktemp); printf '%s\n' 'Buy rope' 'call mom' 'rope ladder' 'a.b' 'axb' '-v flag' > "$f"`. "Usage today" is
`usage: notes add <text> | notes list` with exit 2.

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The search ignores case and prints oldest first | `NOTES_FILE=$f bin/notes search ROPE 2>&1; echo $?` | Usage today | `Buy rope`, `rope ladder`, `0` |
| 2 | A dot is plain text | `NOTES_FILE=$f bin/notes search a.b 2>&1; echo $?` | Usage today | `a.b`, `0` |
| 3 | A leading dash is plain text | `NOTES_FILE=$f bin/notes search -v 2>&1; echo $?` | Usage today | `-v flag`, `0` |
| 4 | No match prints nothing and exits 1 | `NOTES_FILE=$f bin/notes search zzz 2>&1; echo $?`, then the same with `$'rope\nmom'` | Usage today, each time | `1` only, each time |
| 5 | A missing notes file prints nothing and exits 1 | `NOTES_FILE=$f.none bin/notes search rope 2>&1; echo $?` | Usage today | `1` only |
| 6 | A missing, empty, or second word exits 2 with the new usage line | `NOTES_FILE=$f bin/notes search 2>&1; echo $?`, then the same with `""` and with `buy rope` | Usage today, each time | `usage: notes add <text> \| notes list \| notes search <word>`, `2`, each time |
| 7 | An unknown command prints the new usage line | `NOTES_FILE=$f bin/notes bogus 2>&1; echo $?` | Usage today | `usage: notes add <text> \| notes list \| notes search <word>`, `2` |
| 8 | The gate passes | `bash scripts/gate.sh` | `ok` for 3 tests, exit 0 | `ok` for 10 tests, no `FAIL`, exit 0, on the branch's last commit |
