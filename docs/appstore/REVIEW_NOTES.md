# App Review notes and screen recording

WorkedEnough's first submission came back with **2.1 Information Needed**
(2026-11-13): Apple asked for a screen recording and for the sections below.
Doot sends both with the first submission and keeps them on every one after.

Paste the block under "Notes" into App Store Connect → App Review Information →
Notes (limit 4000 characters; this block is 3,138, recount after edits).
Attach the recording made from the script further down.

Steps marked **(confirm against the build)** describe features not built or
not checked yet (link titles in M5; search, notes and the appearance setting
in M6). In the Notes block, steps 3 (link title), 5 (note, search) and 6
(Fetch Link Titles, appearance) depend on them; the block carries no markers
because it is pasted as is. Fix the wording against the build before submitting.

**Order:** the site must be live first. Step 3 of the notes and steps 3 and 10
of the recording paste https://doot.amree.dev, and the privacy and support
URLs must load before submission.

## Notes

> SCREEN RECORDING
> Attached to this submission (recorded on a Mac running the latest macOS). It starts with launching the app and shows the full flow, including the one network request the app makes. The app has no accounts, no user-generated content shared with others, and no paid content.
>
> PURPOSE AND AUDIENCE
> Doot is a to-do list for people who work at a Mac all day and want to write a task down without leaving what they are doing. The problem it solves: tasks arrive in many apps (browsers, chat, mail, issue trackers) and are lost because noting them means switching apps. In Doot a global keyboard shortcut opens a small panel over any app; you type or paste the task, press Return, and are back where you were. Dates typed in words ("fri") become due dates, and a pasted link becomes a readable title.
>
> HOW TO USE IT (no login, no sample files needed)
> Doot is an ordinary Dock app with a main window. Closing the window does not quit it, so the shortcut keeps working; quit with Command-Q or the Dock menu.
> 1. Launch Doot. The main window opens on Today, empty at first.
> 2. Switch to another app (for example Safari) and press Option-Space. A small panel opens over that app. Type "Call the bank fri" and press Return. The panel closes and focus returns to Safari.
> 3. Press Option-Space again and paste a link (Command-V), for example https://doot.amree.dev. The task's title becomes the page's title. Press Return.
> 4. Switch back to Doot. "Call the bank" is under Upcoming (Command-3) with Friday's date; the link task is in the Inbox (Command-1). Command-2 shows Today.
> 5. Select a task with the arrow keys. Command-K marks it done, Shift-Command-K marks it in progress, Shift-Command-D sets a date. Return opens it to edit its title and note. Command-F searches every task by title, note or link.
> 6. Settings (Command-Comma) has the shortcut recorder, Launch at Login (off by default), Fetch Link Titles, and the appearance (light, dark or system).
> If Option-Space is already used on your Mac, record another shortcut in Settings, or add tasks in the main window with Command-N.
>
> EXTERNAL SERVICES
> None operated by the developer or any third party: no accounts, servers, analytics, advertising, payment or AI services. The app's only network use is this: when the user adds a link (pasted, or typed and followed by a space), the app downloads that one page's HTML from the link's website (a plain HTTPS GET with no cookies; redirects are followed; no images, icons or other subresources are loaded) and reads its title. Nothing is sent to the developer. If the browser already put the page title on the clipboard with the link, the app uses it and makes no request. The Settings switch "Fetch Link Titles" (also in the Doot menu) turns fetching off, after which the app requests nothing. This is why the app has the outgoing network entitlement. All tasks are stored locally on the Mac.
>
> REGIONAL DIFFERENCES
> None. The app works the same in all regions. Dates typed in words follow the Mac's language and region settings.
>
> REGULATED INDUSTRY / THIRD-PARTY MATERIAL
> Not applicable. The app is not in a regulated industry and contains no protected third-party material.

## Screen recording script

About 90 seconds, no voice-over needed. Record the whole screen with
⇧⌘5 → Record Entire Screen, on a fresh user account or after deleting
`~/Library/Containers/dev.amree.doot.mac` so the store is empty. Use the
TestFlight or archived build (sandboxed, signed), not a debug build. Have
Safari open on a neutral page (for example https://doot.amree.dev), and put
nothing from other companies' products on screen.

1. **Launch.** Start recording with Doot not running. Open it from
   /Applications or Launchpad. The window opens on Today, empty.
2. **Capture over another app.** Click Safari. Press ⌥Space; the panel opens
   over Safari. Type `Call the bank fri`; the date shows under the field
   ("Fri …"). Press Return. The panel closes and Safari is still in front.
3. **Paste a link.** In Safari, copy the address bar (⌘L, ⌘C). Press ⌥Space,
   press ⌘V. Wait for the title to change to the page's title. Press Return.
   **(confirm against the build)**
4. **Add another, keep going.** Press ⌥Space, type `Send invoice tomorrow`,
   press ⇧Return (the panel stays open), type `Book dentist`, press Return.
5. **The main window.** Click Doot in the Dock. ⌘1 Inbox (the link task and
   "Book dentist"), ⌘2 Today, ⌘3 Upcoming ("Call the bank" under its range,
   "Send invoice" tomorrow).
6. **Statuses and dates.** In Upcoming select "Call the bank", press ⇧⌘K
   (it moves to Today, In progress); ⌘2 to show it. Select "Book dentist" in
   the Inbox, press ⇧⌘D, type `mon`, Return. Press ⌘K on another task to mark
   it done, then ⌘4 to show Done.
7. **Notes.** Press Return on a task, add a line to its note, close it
   **(confirm against the build)**.
8. **Search.** ⌘F, type `bank`, ↓ to the result, Esc to leave the search.
   **(confirm against the build)**
9. **Settings.** ⌘, . Show the shortcut recorder, Launch at Login (off), and
   the appearance setting: switch to Dark and back **(confirm against the
   build)**. Turn **Fetch Link Titles** off. Close Settings.
10. **Offline title.** Press ⌥Space and paste a link Safari did not copy
    (type `https://doot.amree.dev/support` in TextEdit, select it, ⌘C): the
    title stays a host-and-path fallback, as nothing is fetched. A link
    copied from Safari's address bar can still get its title, because Safari
    puts the title on the clipboard with it; that needs no network. Press Esc.
    **(Confirm against the build** which route each paste takes.)
11. **Window closed, still running.** Press ⌘W; Doot stays in the Dock. Press
    ⌥Space over Safari, type `Still here`, Return. Click the Dock icon to
    reopen the window and show the task in the Inbox. Quit with ⌘Q. Stop
    recording.

Trim to the parts above, export as .mov or .mp4 under 500 MB, and attach it
in App Review Information.
