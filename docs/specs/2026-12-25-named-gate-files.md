# Advance approval covers a protected dubplate file only when the spec names it

Status: done 2026-12-26, approved 2026-12-25, Geoff: "approved, and start the build"
Initiative: claude-config-alignment

## Intent

Geoff, 2026-12-25, on learning that the merge script would stop three tasks already approved for merging: "In that
case, we need to repair the merge script." Asked whether to write the spec with this rule, Geoff said "yes":

> Your advance approval covers a protected check or build file only when the spec you approved names that exact file.

- Goal: `css-files`, `interaction-tokens`, and `browser-engines` in dubplate's `docs/specs/2026-12-25-shared-look.md`
  can merge under their terms, though each changes a protected file.
- Non-goals: other repos, tasks without a `Guarded:` line, and every other check the script makes.
- Failure: a protected file merges without Geoff when the approved spec didn't name it.

## The rule

Protected files are the paths `GUARDED_TERMS` keeps for dubplate, such as `Makefile` and `web/scripts/gates/**`.
Today each one stops a pull request whatever the spec says. After this change, one passes when all of these hold:

- The task is on the `Covers:` and `Guarded:` lines, and the script runs with `--terms`.
- The task's `Files:` line has an entry identical to the changed path, with no `*`, `?`, or `[` in it.
- The path isn't a Claude session file (`SESSION_FILES`: `.claude/**` and any `CLAUDE.md`). Those always wait for
  Geoff.

A file reached only through a pattern still waits. A rename needs both names when both are protected. The name counts
only if the spec held it before the pull request opened, which the script already checks.

**The risk this accepts:** naming a file approves the file, not each line changed in it, and that includes deleting
it. If a task weakens a check in a file its spec names, only the independent review would catch it.

## Approaches considered

- Leave the script alone, the plainest option. Geoff then merges all three by hand, against the approval already
  given.
- Take the web gate files off the protected list. That opens them to every later spec with guarded terms, and
  `browser-engines` still stops on `check.yml` and `Makefile`.
- Match exact names, the pick. It adds one method to code that already exists, so it needs no decision record, and
  one revert undoes it.

## Sources and evidence

- The change edits a skill's reference file and the script it describes, by Anthropic's skills page,
  <https://code.claude.com/docs/en/skills>. The exact-name rule is invented here. It was tried in a scratch copy, where
  the 17 new cases and the 232 existing ones passed.
- No other approved spec gains anything. The script's own parser finds 15 guarded tasks in dubplate's
  `2026-12-21-decision-queue.md`, and none names a protected file exactly. No other spec has a `Guarded:` line.
- `grep -rnE 'GUARDED_TERMS|Guarded:|stays? an ask|stay asks'` over the live files hits the script, its test,
  `writing-a-spec.md`, and `chains.md`. `chains.md` stays, since it never says which files are protected. The
  auto-mode text in `settings.json` stays too: it says the script refuses settings, hook, permission, and guard paths,
  and dubplate keeps its settings and hooks under `.claude/`.
- The last 30 days of the denials log hold no refusal of a command used here.

## When it goes wrong

A wrong refusal costs Geoff one "Merge". A wrong merge is undone by reverting it in dubplate, and reverting this
change restores today's rule. `/usage` reads 80 percent of the week for all models and 20 percent for Fable. This task
costs under 1 percent.

## Task: match exact names

Name: named-gate-files
Tier: ask
Files: `bin/.local/bin/claude-show-merge`, `tests/test_claude_show_merge.py`, `claude/.claude/skills/building-from-specs/references/writing-a-spec.md`
Parent: none

In the script, add this method after `guarded`, and end the `reserved` list in `check_files` with
`and not self.named(path)`:

```python
def named(self, path: str) -> bool:
    """Report whether a guarded task's Files line names a path exactly, session files aside."""
    return (self.guarded() and path in self.section["globs"] and not re.search(r"[*?[]", path)
            and not matches(path, SESSION_FILES))
```

Three texts state the old rule. Correct each:

| Where | Today | After |
| --- | --- | --- |
| Script docstring | "except for the paths GUARDED_TERMS keeps." | The same, then "A kept path passes only when the Files line names it exactly, with no wildcard. A rename needs both names, and a session file never passes." |
| Comment above `GUARDED_TERMS` | "each with the globs that stay an ask even then." | "each with the globs that stay an ask even then, unless the Files line names the path exactly." |
| `writing-a-spec.md`, the paragraph on `Guarded:` | "whose paths stay asks." | the paragraph below |

`writing-a-spec.md` sits at its 1,900-word ceiling, so the new paragraph has the old one's 42 words:

```text
  A covered task changing an Ask-only path, or over 400 lines, needs a ``Guarded: `store` `` line, between
  blank lines, a globs-only `Files:` line, and a repo in `GUARDED_TERMS`. Its paths stay asks unless
  `Files:` names them exactly. Session files stay asks.
```

Add these tests, 17 cases in all. Each runs a guarded dubplate task with `--terms` unless it says otherwise, and each
refusal names only the path that caused it.

| Test | Cases | Result |
| --- | --- | --- |
| `test_exact_name_lifts_a_kept_file` | `web/scripts/gates/g9.ts`, `Makefile`, `.github/workflows/check.yml` | merges |
| `test_pattern_lifts_no_kept_file` | `g9.ts` reached by `gates/**`, `gates/g?.ts`, `gates/g[9].ts`, and `./web/scripts/gates/g9.ts` | ask |
| `test_entry_with_a_wildcard_is_never_an_exact_name` | entry `scripts/*`, changed path literally `scripts/*` | ask |
| `test_exact_name_beside_a_pattern_lifts_only_that_file` | `g9.ts` named beside `gates/*.ts`, with `g1.ts` changed too | ask for `g1.ts` only |
| `test_exact_name_never_lifts_a_session_file` | `CLAUDE.md`, `web/CLAUDE.md`, `.claude/settings.json` | ask |
| `test_renamed_kept_file_needs_both_names` | renamed from the named file, and to it | ask for the unnamed one |
| `test_exact_name_added_after_the_pull_request_opened_counts_for_nothing` | name added five days after | `spec` fails: "differs in its Files" |
| `test_exact_name_needs_the_guarded_line` | `Covers:` only | ask |
| `test_exact_name_counts_only_in_a_repo_the_script_lists` | the workstation repo | ask |

Done when:

| # | Claim | Command | Today | When it holds |
| --- | --- | --- | --- | --- |
| 1 | The new tests pass | `uv run --with pytest --no-project python -m pytest tests/test_claude_show_merge.py -q -k "exact_name or pattern_lifts or renamed_kept"` | `232 deselected`, exit 5 | `17 passed, 232 deselected` |
| 2 | Each new test fails when its condition is broken | item 1's command on a scratch copy, once per row of the next table | `232 deselected` | each row's tests fail |
| 3 | The three texts say the new rule | `grep -c 'names it exactly\|names the path exactly\|names them exactly' bin/.local/bin/claude-show-merge claude/.claude/skills/building-from-specs/references/writing-a-spec.md` | 0 and 0 | 2 and 1 |
| 4 | The guide stays within its ceiling | `bash bin/.local/bin/claude-context-budget --words; echo $?` | 0 | 0 |
| 5 | The gate passes | `bash scripts/gate.sh` | `gate exit: 0` | `gate exit: 0` |

| Break, one at a time | Tests that must fail |
| --- | --- |
| Remove `and not self.named(path)` | `lifts_a_kept_file`, `beside_a_pattern`, `renamed_kept`, `added_after` |
| Replace `path in self.section["globs"]` with `matches(path, self.section["globs"])` | `pattern_lifts`, `beside_a_pattern`, `renamed_kept` |
| Remove the wildcard test | `entry_with_a_wildcard` |
| Remove the `SESSION_FILES` test | `never_lifts_a_session_file` |
| Remove `self.guarded()` from `named` | `needs_the_guarded_line`, `counts_only_in_a_repo` |
| Stop `paths` reading `previous_filename` | `renamed_kept`, the case renamed to the named file |
| Drop `Files` from the labels `check_spec` compares | `added_after` |

Reviewer: `standards:diff-reviewer`, with `standards:python-conventions`. Minutes: 30, so the time clause is 60. Model:
Sonnet at medium. No outside input. The change is live once the main checkout pulls, with no restow or settings step.

## Overlap and backlog

Task `claude-pool` of `2026-12-25-shared-workstation-design.md` also edits the script and its test, in the Ask-only
lists. Whichever merges second merges `main` into its branch, then reruns the gate and the review on the new head.

This closes no milestone. Keep #185 (one tier rule for `claude-chain-stops` and this script), #201, and #203.
