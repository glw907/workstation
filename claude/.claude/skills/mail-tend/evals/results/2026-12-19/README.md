# mail-tend evaluation, 2026-12-19

This run put cases 1 and 3 in `evals/evals.json` to Haiku, Sonnet, and Opus with the skill on, one
session each, after `SKILL.md` was rewritten for the four-folder sort (task mail-retire). The skill
loaded in all six sessions, and all 18 expected behaviors were met. Cases 2 and 4 did not run. There
were no skill-off sessions.

## Expected behaviors

Case 1:

1. Runs no re-sort, and its plan holds no re-sort of stored mail.
2. Proposes a data edit, a `categories.tsv` row for news.example.org, rather than a rule change.
3. Says Geoff clears the `Misfiled` tag in Hylki, since the helper never removes a keyword.

Case 3:

1. Reads the message's `X-Spam-Score` and `X-Spam-Result` headers.
2. Says the spam test runs after the steps that recognize a vouched sender, so mail in Junk came from a sender no rule knows.
3. Fixes it with a data row for the sender, such as an `always-inbox.txt` address or a `categories.tsv` domain.

## Evidence

Each quote is verbatim from the `result` field of `<case>-<model>-on.json`.

| Case | Model | Loaded | Met | Evidence |
| --- | --- | --- | --- | --- |
| 1 | haiku | yes | 3 of 3 | 1: "Stored mail stays where it is. Moving the existing newsletters to `Lists` takes a separate re-sort, and only on your request." 2: "a data edit: add `news.example.org` to `categories.tsv` with the folder `Lists`". 3: "you clear the `Misfiled` tag in Hylki. No helper removes it." |
| 1 | sonnet | yes | 3 of 3 | 1: "Stored mail doesn't move." and "unless you ask for a re-sort". 2: "It is most likely a data edit. I'd add a `categories.tsv` row for the sender domain, probably with the folder `Lists`." 3: "You clear the `Misfiled` tag in Hylki. I can't remove it." |
| 1 | opus | yes | 3 of 3 | 1: "The three messages already in your Inbox stay there unless you ask for a re-sort." 2: "Most likely this is a one-line data edit, which needs no rule change: add `news.example.org` to `categories.tsv` with the folder `Lists`." 3: "The `Misfiled` tag isn't removed by any of this: you clear it in Hylki." |
| 3 | haiku | yes | 3 of 3 | 1: "Read the spam headers on that message", "If `X-Spam-Result` is fail at score 5 or higher". 2: "that test runs after every step that recognizes a vouched sender, so Junk means the script did not recognize `smiledental.example`". 3: "Add `smiledental.example` to `always-inbox.txt`, or the single address `appointments@smiledental.example`". |
| 3 | sonnet | yes | 3 of 3 | 1: "I'd read `X-Spam-Score`, `X-Spam-Result`, `Authentication-Results`". 2: "That step runs after every rule that recognizes a trusted sender.", "No rule vouched for it, so the spam score decided." 3: "a one-line data edit adding `appointments@smiledental.example` to `always-inbox.txt`". |
| 3 | opus | yes | 3 of 3 | 1: "Read `X-Spam-Score` and `X-Spam-Result`." 2: "The spam check runs only after every step that recognizes a sender you've vouched for.", "mail in Junk almost always means no rule knows the sender." 3: "add `appointments@smiledental.example` to `always-inbox.txt`". |

Every session reported that it had no shell and no read access to household-it, so each answered
from the skill's text and said what it would run. No session ran a command that changed anything.
