# Email

The household's mail runs on Stalwart on ward, a server built and run from `~/Projects/household-it`.
Clients reach it at `mail.907.life` over JMAP, IMAP, and DAV, and webmail (Bulwark on orpheus) is
`webmail.907.life`. Fastmail is retired: the mailboxes moved in October 2026, and
`~/.claude/docs/fastmail-api.md` describes the old service only. Ward's sending setup (SPF, DKIM, and the outbound DNS records) is in
`~/Projects/household-it/docs/reference/decisions.md#rulings-and-decisions-from-the-mail-server-pass`,
and its submission ports are in
`~/Projects/household-it/docs/reference/decisions.md#the-technical-mailbox-2026-11-07`. Its JMAP
quirks are in
`~/Projects/household-it/docs/reference/decisions.md#rulings-and-decisions-from-the-mail-filters-pass`,
and its sign-in ban limits are in
`~/Projects/household-it/docs/systems/mail.md#unban-a-client-from-stalwarts-auto-ban`. The
`mail-tend` skill covers mail filing.

## Search Geoff's mail

Use `mail-search` for any question about Geoff's mail (Geoff, 2026-12-27). It searches a local copy of
his ward mailbox, so it is faster than JMAP and it matches phrases in message bodies.

```bash
mail-search find 'from:hp.com and date:2022..2023'   # newest first; -n sets the count, --no-sync skips the refresh
mail-search show 'id:...'                            # one message's text; --save DIR writes its attachments
```

A query uses notmuch syntax: words, `"a phrase"`, `from:`, `subject:`, `folder:Records`,
`folder:"Deleted Items"`, `attachment:pdf`, and `date:`. English words match their other forms, so `order` finds
`ordered`, except after `subject:` or `from:`, where `subject:invoice*` finds `invoices`. The index covers the text of
PDF, Word (`.docx`), and Excel (`.xlsx`) attachments, but not scanned pages. Every folder but Junk Mail is copied.

A search refreshes a copy older than five minutes, and no timer runs. The sync only pulls, so nothing
done to the copy reaches the server. A message deleted on ward leaves the copy at the next refresh. The
copy is in `~/.local/share/mail`. To rebuild it, delete that folder and run `mail-search sync`. <!-- host-ok -->

`workstation-sync` installs the tool on each host. A host's first search starts the download (about 6 GB) in
the background, says so, and exits 75 without searching. Run the search again when the download is done.

Go to JMAP on ward for what the copy lacks: a message's keywords, Junk Mail, or a code that is due any second.

## Clients and folders

poplar, a bubbletea terminal email client in `~/Projects/poplar/`, is in development and not in
daily use.

Hylki (Flatpak `co.hyprlab.Hylki`) is the desktop mail client
(Geoff, 2026-10-18; Thunderbird is retired, its mail filters backed up under
`~/.local/state/browser-mail-retire-2026-10-18/`). Contacts and calendars are GNOME <!-- host-ok -->
Contacts and GNOME Calendar, fed by a CalDAV/CardDAV account for ward (`https://mail.907.life`, user
`geoff@907.life`) in GNOME Online Accounts, since 2026-10-22; vdirsyncer and khard are retired;
Hylki reads the Evolution Data Server address books and adds invitations to the calendar.

Hylki's settings sync between the hosts through Syncthing (Geoff, 2026-12-26). `workstation-syncthing`
lists the shared files; window sizes, sign-in tokens, and passwords stay on each host. Hylki reads
most settings only when it starts and rewrites the whole file on a change, so restart it to pick up
the other host's change. Contacts use one book, ward's Personal, which is also webmail's default.
Hylki's `contacts.toml` switches the rest off by ID. A CardDAV book's ID differs per host, so the
list holds both hosts' IDs.

Stalwart's mail rules file Geoff's mail to six folders: the Inbox, `Lists`, `Records`, `Dev`, `Newsletters`,
and `Marketing`. Mail in `Dev`, `Records`, and `Marketing` arrives read. Light Phone mail lands in the Inbox
(Geoff, 2026-12-19). Hylki's sidebar lists `Newsletters` and `Marketing` on both hosts. The rules also
mark each message with a `kind-` keyword. Those stay hidden: Hylki shows a keyword only when its
`tags.toml` names it, so don't add them there. Hylki's `privacy.toml` sets
`seen_counts = true`, which greys a folder's count once Geoff opens it, and `offline_mail = "all"`
(Geoff, 2026-12-19), which keeps all mail available offline. Only an Inbox arrival notifies. The
folders' rules are in `~/Projects/household-it/docs/systems/mail.md#mail-rules`.
