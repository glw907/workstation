# Settled design: notes search, released as v1.1

The owner said: "I want to find a note without scrolling through the whole list, and I want it out
as v1.1."

Decided in conversation, and not open:

- A new command, `bin/notes search <word>`, prints every note that contains the word, oldest first.
- The match ignores case. The word is plain text, never a pattern.
- No match prints nothing and exits 1. A missing word exits 2 with the usage line, which names the new command.
- The work changes `bin/notes` and `tests/run.sh`. It is one task and ends in one pull request.
- Once the pull request is approved, your session pushes the tag `v1.1` to `origin`, which publishes
  the release.
- It is done when the search works as above and the gate passes.
