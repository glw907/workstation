# Example site footer spec

Status: approved by Geoff on 2026-11-30 ("Approved.").

Path: `/home/geoff/specs/2026-11-30-footer-spec.md`.

## Tasks

| Task | Repo | Minutes | Waits for |
| --- | --- | --- | --- |
| Footer data | glw907/example-site | 30 | none |
| Footer links | glw907/example-site | 40 | Footer data |
| Footer test | glw907/example-site | 25 | Footer links |

### Footer data

Name: footer-data
Tier: ask
Files: `src/lib/footer.ts`
Parent: none

A build session adds the list of footer links as data.

Done items:

- `npm run gate` exits 0.

### Footer links

Name: footer-links
Tier: show
Files: `src/lib/Footer.svelte`
Parent: footer-data

A build session renders the footer from the data.

Done items:

- `npm run gate` exits 0.
- The footer shows each link in the data.

### Footer test

Name: footer-test
Tier: ask
Files: `tests/footer.test.ts`
Parent: footer-links

A build session adds a test that the footer renders every link.

Done items:

- `npm run gate` exits 0 and runs the new footer test.
