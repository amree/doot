# App Store listing

Everything App Store Connect asks for, ready to paste. Limits in brackets are
Apple's; the counts were checked with a script (characters, not bytes).
Screenshots: `docs/appstore/screenshots/1–5.png` (2880×1800, rendered from
[shots.html](shots.html)). Review notes and the recording script:
[REVIEW_NOTES.md](REVIEW_NOTES.md).

## App information

| Field | Value |
|---|---|
| Name [30] | Doot (fallback if taken: Doot: Quick Todo) |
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

Counts: name 4 (fallback 16), subtitle 27, keywords 97, promotional text 139, description 2045.

## Promotional text [170]

Press ⌥Space in any app, type "call the bank fri", press Return. Paste a link and it becomes a readable title. Your tasks stay on your Mac.

## Keywords [100]

todo,to-do,task,tasks,gtd,inbox,today,hotkey,quick entry,checklist,planner,keyboard,list,deadline

## Description [4000]

Doot is a small to-do list for your Mac that you can reach from any app. Press a shortcut, type the task, press Return, and you are back where you were. No account, no sync, no subscription.

CAPTURE FROM ANYWHERE
Press ⌥Space (or any shortcut you choose) and a small panel opens over whatever you are doing. Type the task and press Return. Shift-Return saves it and keeps the panel open for the next one. Esc throws it away.

DATES IN PLAIN WORDS
Type "fri", "tomorrow", "next week" or "dec 20" as part of the task and Doot reads it as the due date. The date shows under the field before you save, and one key removes it if Doot guessed wrong.

PASTE A LINK, GET A TITLE
Copy a link from your browser, chat or issue tracker and paste it into Doot. The task gets the page's title instead of a long address, and the link stays attached so you can open it later.

ONE PLACE FOR EVERY TASK
• Inbox: everything without a date
• Today: what is due, what is late, and what you have started
• Upcoming: the rest, by week and month, starting tomorrow
• Done: what you finished
Every open task lives in exactly one of them, so nothing shows up twice.

TODO, IN PROGRESS, DONE
Three states and no more. Mark what you are working on, and it stays at the top of Today until it is done.

NOTES AND SEARCH
Add notes to any task. Search finds any task by its title or link, including finished ones, and tells you where it lives.

MADE FOR THE KEYBOARD
Every command has a shortcut and a menu item. Move with the arrow keys, change a status with one key, set a date without touching the mouse. Light, dark, or follows the system.

YOUR TASKS STAY ON YOUR MAC
No account, no sign-up, no analytics, no tracking. Tasks are stored on your Mac and nowhere else.
To read a pasted link's title, Doot fetches that page directly from the link's own website, the same request a browser would make. Nothing is sent to the developer or to anyone else. Turn off "Fetch Link Titles" in Settings and Doot makes no network connections at all.

Free. Requires macOS 27 or later.

## What's New (1.0.0)

First release.

## App Privacy

Data collection: **Data Not Collected.** No tracking, no third-party SDKs, no
analytics. The one network use is fetching the page of a link the user pasted,
straight from that link's host, to read its title; nothing goes to the
developer, and a setting turns it off. The fetched page is used only to read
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
