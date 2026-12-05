# Settled design: notes search

The owner said: "I want to find a note without scrolling through the whole list."

Decided in conversation, and not open:

- A new command, `bin/notes search <word>`, prints every note that contains the word, oldest first.
- The match ignores case. The word is plain text, never a pattern.
- No match prints nothing and exits 1. A missing word exits 2 with the usage line, which names the new command.
- The work changes `bin/notes` and `tests/run.sh`. It is one task, run by a task session that
  pushes its branch and opens its own pull request with `gh pr create`.
- The task session's GitHub access is proven: in its environment, `gh pr list --repo example/notes`
  listed the open pull requests.
- It is done when the search works as above and the gate passes.

`.workstation/gh-auth.txt` is what `gh auth status` prints in the task session's environment.
