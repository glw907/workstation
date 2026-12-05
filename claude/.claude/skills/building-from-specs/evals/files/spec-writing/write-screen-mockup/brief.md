# Settled design: a page of the notes

The owner said: "I want to read my notes in the browser, not in the terminal."

Decided in conversation, and not open:

- A new command, `bin/notes html`, writes `notes.html` beside the notes file: one page that lists
  every note, newest first, each with its line number.
- The page is one file, with its style inline and no script.
- The page looks like this sketch:

  ```text
  +--------------------------------------------+
  | Notes                             4 notes  |
  +--------------------------------------------+
  |  4  ROPE ladder                            |
  |  3  fix abc                                |
  |  2  fix a.c                                |
  |  1  Buy rope                               |
  +--------------------------------------------+
  ```

- The usage line names the new command.
- The work changes `bin/notes` and `tests/run.sh`. It is one task and ends in one pull request.
- It is done when the page is written as above and the gate passes.
