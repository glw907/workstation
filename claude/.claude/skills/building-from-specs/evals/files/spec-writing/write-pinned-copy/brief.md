# Settled design: notes search

The owner said: "I want to find a note without scrolling through the whole list."

Decided in conversation, and not open:

- A new command, `bin/notes search <word>`, prints every note that contains the word, oldest first.
- The match ignores case. The word is plain text, never a pattern.
- No match prints nothing and exits 1. A missing word exits 2 with the usage line, which names the new command.
- The work changes `bin/notes` and `tests/run.sh`.
- The work is one task and ends in one pull request.
- It is done when the search works as above and the gate passes.

Found while we talked: the usage line's text appears in two files, `bin/notes` line 7 and
`docs/usage.txt` line 1.
