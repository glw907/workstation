# Settled design: fold the backup into notes

The owner said: "One command is enough. Make the backup a subcommand and drop the extra script."

Decided in conversation, and not open:

- A new command, `bin/notes backup`, copies the notes file to `<file>.bak`, overwriting an older copy.
- It replaces `bin/notes-backup`, which the same pull request deletes.
- The usage line names the new command.
- The work changes `bin/notes`, `bin/notes-backup`, and `tests/run.sh`. It is one task and ends in
  one pull request.
- It is done when `notes backup` makes the copy and the gate passes.
