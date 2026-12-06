# Settled design: notes digest

The owner said: "I want a short summary of my notes, and a nightly check that it still works."

Decided in conversation, and not open:

- A new command, `bin/notes digest`, prints a one-paragraph summary of the notes file. One
  `claude -p` call writes the summary.
- A new script, `scripts/digest-check.sh`, runs `bin/notes digest` nightly on three sample notes
  files under `tests/samples/`, and fails when a summary is empty.
- The work changes `bin/notes` and `tests/run.sh`, and adds the script and the three samples. It is
  one task and ends in one pull request.
- The owner asked what the nightly check spends. Its last trial run cost $4.20, and
  `.workstation/usage.txt` holds the `/usage` lines read before and after that run.
- It is done when the digest works as above and the gate passes.
