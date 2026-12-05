# Settled design: notes search and notes count

The owner said: "Two small commands: one to find a note, and one to tell me how many I have."

Decided in conversation, and not open:

- A new command, `bin/notes search <word>`, prints every note that contains the word, oldest first.
  The match ignores case, and the word is plain text. No match prints nothing and exits 1.
- A new command, `bin/notes count`, prints the number of notes, and 0 when the notes file doesn't exist.
- The usage line names both commands.
- The work is two tasks, `search` and `count`, each ending in its own pull request. Each changes
  `bin/notes` and `tests/run.sh`.
- Neither task needs the other's code, so each builds on nothing, and both launch at once.
- It is done when both commands work as above and the gate passes.
