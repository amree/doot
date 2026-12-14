# App Store listing

Everything App Store Connect asks for, ready to paste. Limits in brackets are
Apple's; the counts were checked with a script (characters, not bytes).
Screenshots: `docs/appstore/screenshots/1–7.png` (2880×1800, `make store-shots`
renders [shots.html](shots.html) from real window captures of the demo store). Review notes and the recording script:
[REVIEW_NOTES.md](REVIEW_NOTES.md).

## App information

| Field | Value |
|---|---|
| Name [30] | Doot: Quick Todo ("Doot" was taken; created 2026-12-11, App Apple ID 6845880843) |
| Subtitle [30] | Capture todos from anywhere |
| Primary category | Productivity |
| Secondary category | None |
| Privacy Policy URL | https://doot.amree.dev/privacy |
| Support URL | https://doot.amree.dev/support |
| Marketing URL | https://doot.amree.dev |
| Copyright | 2026 Amree Zaid |
| Price | Free (all territories) |
| Bundle ID | dev.amree.doot.mac |
| Minimum macOS | 27.0 |

Counts: name 16, subtitle 27, keywords 100, promotional text 145, description 2344 (as App Store Connect counts), What's New 394.

## Promotional text [170]

App Store Connect refuses `⌥` here ("invalid characters", 2026-12-11), so the listing spells it Option-Space.

Press Option-Space in any app, type "call the bank fri", press Return. Paste a link and it becomes a readable title. Your tasks stay on your Mac.

## Keywords [100]

todo,to-do,task,inbox,today,hotkey,quick entry,checklist,planner,keyboard,list,deadline,due,shortcut

## Description [4000]

Doot is a small to-do list for your Mac that you can reach from any app. Press a shortcut, type the task, press Return, and you are back where you were. No account, no sync, no subscription.

CAPTURE FROM ANYWHERE
Press Option-Space (or any shortcut you choose) and a small panel opens over whatever you are doing. Type the task and press Return. Shift-Return saves it and keeps the panel open for the next one. Esc throws it away.

DATES IN PLAIN WORDS
Type "fri", "tomorrow", "next week" or "dec 20" as part of the task and Doot reads it as the due date. The date shows under the field before you save, and you can remove it if Doot guessed wrong.

PASTE A LINK, GET A TITLE
Copy a link from your browser, chat or issue tracker and paste it into Doot. The task gets the page's title instead of a long address, and the link stays attached so you can open it later.

ONE PLACE FOR EVERY TASK
• Inbox: everything without a date
• Today: what is due, what is late, and what you have started
• Upcoming: the rest, by week and month, starting tomorrow
• Done: what you finished
• Recently Deleted: deleted tasks wait here for 30 days, so you can put one back
Every open task lives in exactly one of them, so nothing shows up twice.

TODO, IN PROGRESS, DONE
Three states and no more. Mark what you are working on, and it stays at the top of Today until it is done.

NOTES AND SEARCH
Add a note to any task. Search finds any task by its title, note or link, including finished ones, and shows each one's date.

MADE FOR THE KEYBOARD
Every command is in the menu bar, and nearly all have a shortcut. Move with the arrow keys, change a status with one key, set a date without touching the mouse. Light, dark, or follows the system.

YOUR TASKS STAY ON YOUR MAC
No account, no sign-up, no analytics, no tracking. Tasks are stored on your Mac and nowhere else.
To read the title of a link you add (pasted or typed), Doot downloads only that page's HTML from the link's website, following any redirects, with no cookies, and reads the title from it. It loads no images, icons or other files, and sends nothing to the developer or anyone else. When your browser copies a link it often copies the page's title too; Doot uses that, which needs no network. Turn off "Fetch Link Titles" in Settings and Doot fetches nothing at all.

Requires macOS 27 or later.

## Draft for 1.1 (not live; the 1.0 text above and below is what was submitted)

1.1 adds Anytime and All and changes what the Inbox means (DECISIONS 2026-12-14). Lines that must change before 1.1 is submitted:

- Description, ONE PLACE FOR EVERY TASK: "Inbox: everything without a date" is wrong. Inbox is now new tasks not yet sorted; add "Anytime: tasks with no date that you have sorted out of the Inbox" and "All: every open task in one list".
- "Every open task lives in exactly one of them, so nothing shows up twice": still true of Inbox, Today, Upcoming and Anytime, but All shows every open task again on purpose. Reword ("…exactly one of Inbox, Today, Upcoming and Anytime; All shows them together").
- What's New: "Inbox, Today, Upcoming, Done and Recently Deleted, every open task in exactly one" needs the same change; a 1.1 What's New replaces it.
- Shortcuts named anywhere: Done is `⌘5` (was `⌘4`), Recently Deleted `⌘7` (was `⌘5`), Anytime `⌘4`, All `⌘6`, Move to Anytime / Inbox `⇧⌘M`, Edit Link… `⌘L` (PASTE A LINK could mention editing a task's link and "Use title"). REVIEW_NOTES.md step 5 says "⌘4 to show Done" (now `⌘5`); shots.html's caption "Inbox for no date … Every task is in exactly one place" needs the same rewording.
- Keys (Linear round): anything naming ⌘K for Done, ⇧⌘K, ⌥⌘K, ⇧⌘D for Set Date or ⇧⌘I must change: Done ⌥⌘3, In progress ⌥⌘2, Todo ⌥⌘1, status picker S / ⇧⌘S, Set Date ⌘D, Clear Date ⇧⌘D, ⌘K searches. REVIEW_NOTES.md step 6 ("press ⇧⌘K", "press ⇧⌘D", "Press ⌘K … to mark it done", "⌘4 to show Done") needs all four rewritten for 1.1.
- Privacy (Description's last paragraph, App Privacy, REVIEW_NOTES.md line 39, web/privacy.html line 76): add that a link pasted into a task's link popover, or its Get Page Title button, also fetches that one page's HTML; opening the popover or typing in it never does.
- Store shots of the capture panel and the ⌘N card show the new pills row (Status, Add date, Add link): retake them for 1.1; the panel's description ("the date shows under the field") can mention the pills.
- Store shots: `scripts/store-shots.drive`'s card shots (light and dark card-note) now show the "Add link" chip, and a ⌘N card has no date or link placeholder chips; retake them for 1.1.
- Screenshots with GitHub, Linear, Basecamp or Slack links will show those services' icons (the demo seed has such links); that is fine for identification, but re-check the shots and mention nothing about the services in the text.
- ⌘T is Plan for Today in 1.1 (was Due Today): `web/index.html` lines 113 and 199 and any listing text naming ⌘T for Due Today change with 1.1.
- Screenshots: the sidebar now has Anytime and All; the seven shots show the 1.0 sidebar.
- The website, deployed only after 1.1 is approved (`make site` would also publish the already regenerated `web/shortcuts.html`): `web/index.html` lines 161–165 ("Everything without a date", Done `⌘4`, Recently Deleted `⌘5`; add Anytime `⌘4` and All `⌘6`) and `web/support.html` line 74 (Recently Deleted `⌘5`, now `⌘7`).

## What's New (1.0.0) [4000]

App Store Connect may not show this field for an app's first version; if it
does not, skip it (CHANGELOG.md keeps the list). 394 characters.

Doot's first release: a to-do list you can reach from any app.
• Press ⌥Space anywhere, type a task, press Return.
• Type dates in plain words: "fri", "tomorrow", "dec 20".
• Paste a link and get the page's title.
• Inbox, Today, Upcoming, Done and Recently Deleted, every open task in exactly one.
• Notes, search, and a shortcut for nearly everything.
Your tasks stay on your Mac. No account.

## App Privacy

Data collection: **Data Not Collected.** No tracking, no analytics or advertising SDKs.
The one network use: when the user adds a link (pasted or typed), the app downloads that page's
HTML only (redirects followed, no cookies, no subresources) to read its title;
nothing goes to the developer, and with the setting off nothing is fetched. The fetched page is used only to read
its title on the device, which is not "collection" under Apple's definition
(data transmitted off the device to the developer or partners).

## Age rating

Answer **None** / **No** to every question → **4+**.
- Unrestricted web access: No (the app shows a page's title, never the page)
- Gambling / contests: No
- User-generated content: No (tasks are private, never shared)

## Export compliance

`ITSAppUsesNonExemptEncryption = NO` in Info.plist (HTTPS only, through the
system), so no questions per build.

## App Review

- Sign-in required: **No**
- Contact: Amree Zaid, support@amree.dev (phone: fill in)
- Notes: paste the block in [REVIEW_NOTES.md](REVIEW_NOTES.md), and attach the
  screen recording described there.
