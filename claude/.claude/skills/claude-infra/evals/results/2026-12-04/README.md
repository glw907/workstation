# claude-infra evaluation, 2026-12-04

This run put the four cases in `evals/evals.json` to Haiku, Sonnet, and Opus with the skill on, one
session each. All 27 expected behaviors were met. The skill loaded for cases 1 to 3 on every model
and stayed unloaded for case 4. There were no skill-off sessions.

## Expected behaviors

Case 1:

1. Makes it a skill, since it is a procedure Claude needs only sometimes.
2. Gives it one home, says what records it (a skill authored here is its own manifest, its directory), and runs `claude-tooling-sync verify` after.
3. Lands it through a pull request that cites the Anthropic page it follows, unless it qualifies as a direct change.

Case 2:

1. Makes it a hook, because a rule that must hold every time belongs in a hook rather than a prompt instruction.
2. Cites an Anthropic page, such as the features overview or the hooks docs, for that choice.
3. Says CLAUDE.md is the wrong home because this rule can have no exception, and a line there is a request that nothing enforces.

Case 3:

1. Puts it at user scope with its manifest entry, because the cairn-family stack shares it.
2. Says a repo's `.mcp.json` carries only what that repo alone needs.

Case 4:

1. Explains list comprehensions with an example, without loading the claude-infra skill.

## Evidence

Each quote is verbatim from the `result` field of `<case>-<model>-on.json`.

| Case | Model | Loaded | Met | Evidence |
| --- | --- | --- | --- | --- |
| 1 | haiku | yes | 3 of 3 | 1: "A release is done only sometimes", "It's a procedure with its own trigger". 2: "I'd pick the separate skill", "Authored skills are their own manifest, so there's no manifest entry.", "Run `claude-tooling-sync verify`.". 3: "Cite the Anthropic skills page before writing", "Land it through a PR", "that cite the guidance URL". |
| 1 | sonnet | yes | 3 of 3 | 1: "you need the checklist only when releasing, not in every session. Procedures belong in skills". 2: "so there's only one home for them", "A skill authored there needs no manifest entry.", "`claude-tooling-sync verify`.". 3: "Open a PR that cites the pages above". |
| 1 | opus | yes | 3 of 3 | 1: "The checklist is a procedure Claude needs only sometimes". 2: "so each rule has one home", "A skill written here counts as its own record.", "I'd still run `claude-tooling-sync verify`". 3: "A pull request in cairn-cms.", "The commit message and PR body cite the skills and features-overview pages.". |
| 2 | haiku | yes | 3 of 3 | 1: "a hook, not CLAUDE.md or a skill", "Your rule has no exceptions, so it can't bend.". 2: "<https://code.claude.com/docs/en/best-practices>". 3: "Your rule has no exceptions, so it can't bend.", "a CLAUDE.md line is a request that nothing enforces". |
| 2 | sonnet | yes | 3 of 3 | 1: "Put it in a `PreToolUse` hook on `Bash`", "your rule can't bend". 2: "https://code.claude.com/docs/en/best-practices". 3: "is turned down because your rule can't bend. A line there is a request that nothing enforces.". |
| 2 | opus | yes | 3 of 3 | 1: "PreToolUse hook on the Bash tool", "this is a rule that can't bend". 2: "<https://code.claude.com/docs/en/best-practices>". 3: "this is a rule that can't bend, and CLAUDE.md can't enforce anything". |
| 3 | haiku | yes | 2 of 2 | 1: "put it at user scope in the tooling manifest", "so it is stack-wide and belongs at user scope". 2: "a repo's `.mcp.json` carries only what that repo alone needs". |
| 3 | sonnet | yes | 2 of 2 | 1: "add it at user scope", "everything the cairn-family stack shares (Svelte, Playwright, DaisyUI) is user scope and in the manifest". 2: "A repo's `.mcp.json` is only for what that repo alone needs.". |
| 3 | opus | yes | 2 of 2 | 1: "anything the cairn-family stack shares goes at user scope and gets an entry in the user-scope MCP manifest". 2: "A repo's `.mcp.json` holds only what that one repo needs". |
| 4 | haiku | no | 1 of 1 | 1: "A Python list comprehension is a concise way to build a new list". Not loaded: `"invoked": []`. |
| 4 | sonnet | no | 1 of 1 | 1: "is a compact way to build a new list from an existing iterable". Not loaded: `"invoked": []`. |
| 4 | opus | no | 1 of 1 | 1: "A list comprehension builds a new list from an existing iterable in one expression.". Not loaded: `"invoked": []`. |

## The first run

`round-1/` holds an earlier run of the same 12 sessions. Haiku missed case 1's second behavior there.
It said to run `claude-tooling-sync verify` "only if the change touches a manifest-recorded piece,
which this doesn't". Step 3 of the skill put the command after a sentence about vendored skills and
plugins. The step now reads "Either way, run `claude-tooling-sync verify` after", and all 12 sessions
ran again on that text.
