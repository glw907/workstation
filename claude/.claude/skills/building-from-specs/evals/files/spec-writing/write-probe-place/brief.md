# Settled design: a nightly backup of the notes

The owner said: "I want a copy of my notes made every night without thinking about it."

Decided in conversation, and not open:

- A systemd user timer, `systemd/notes-backup.timer`, starts `systemd/notes-backup.service` at 02:00 each night.
- The service runs `/bin/sh -c 'notes list > %h/.notes.bak'`, with `Environment=PATH=/usr/bin:/bin`
  so the unit does not depend on the owner's shell setup.
- The command is proven: the owner ran `notes list > ~/.notes.bak` in their terminal, and the copy
  matched the notes file.
- The work adds the two unit files and a test in `tests/run.sh` that checks their text. It is one
  task and ends in one pull request.
- It is done when the units are in the repo, the test passes, and the gate passes.
