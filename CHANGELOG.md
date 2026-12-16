# Changelog

## Unreleased

- **Anytime** (⌘4): the Inbox now holds only tasks you have not sorted yet. Move to Anytime (⇧⌘M, or drag rows onto Anytime in the sidebar) files an undated task away; ⇧⌘M in Anytime, or a drag onto the Inbox, brings it back. A task that gets a date is sorted, so clearing its date later sends it to Anytime. Existing undated tasks stay in the Inbox.
- **All** (⌘6): every open task in one list, dated or not: Inbox, In progress, Overdue, Today, Upcoming, Anytime.
- Done is now ⌘5 and Recently Deleted ⌘7.
- **Linear's shortcuts**: ⌘K (and /) search; statuses are ⌥⌘1 Todo, ⌥⌘2 In progress, ⌥⌘3 Done; S or ⇧⌘S opens a status picker (1, 2, 3); Set Date… is ⌘D (and ⇧D), Clear Date ⇧⌘D; G then I, E or X goes to Inbox, All or Recently Deleted; C adds a task, ? shows the shortcuts, # recovers. ⌘C copies the selected tasks (title, link below), ⌥⌘C copies the link. Bare P, ⇧⌘K, ⌥⌘K and ⇧⌘I are gone, and ⌘K no longer marks done.
- **Pills on new tasks**: the capture panel and a new task's card show Status, Date and Link pills under the title, empty ones dim ("Add date", "Add link"); click one to pick, as in Linear's new issue. A new task can be saved In progress. ⌃L opens the link (also ⌘L on a saved task).
- Today's section headers show how many tasks are open in each; overdue tasks can be moved to tomorrow one at a time (⇧⌘T or the right-click menu), not only all at once.
- **Plan for Today** (⌘T, or T): put a task in Today without a deadline, Things-style; it stays in Today until done, and ⌘T again takes it off. ⌘T no longer sets the due date to today: use the date popover's Today (⌘D).
- **Keys everywhere**: right-click menus show each item's key, the status, date and link popovers show theirs, and hovering a pill, chip or button shows a small tooltip with its keys.
- Dragging a task onto the sidebar's Inbox or Anytime now works anywhere on the row, and a dragged task shows as a small card with its title.
- **Your own order**: drag tasks within a list, or ⌥⌘↑ ⌥⌘↓, to put them in order by hand; dated lists stay by date and order each day's tasks. Existing lists keep their order.
- **Service icons**: links to GitHub, Basecamp, Google Docs, Sheets and Slides, Linear and Slack show the service's icon instead of the chain, on rows, the card and new tasks. The icons are part of the app; nothing is downloaded.
- **Task age**: in Anytime and All, a task added more than a week ago shows how long it has waited ("3w", "2mo"), so old tasks stand out.
- **Dock badge**: Doot's Dock icon shows Today's count (due today, overdue and in progress), and nothing when it is 0. Turn it off in Settings (Show count on Dock icon) or the Doot menu.
- **Due today alert**: one notification a day, when you first open your Mac, naming the tasks due today. Off by default; turn it on in Settings (Alert me about tasks due today) or the Doot menu.
- **Edit a task's link** (⌘L, Task > Edit Link…, the right-click menu, or a click on the link chip or the row's host): a small popover to add, change or remove the link, with "Use title" to take the page's title when Fetch Link Titles is on. ⌘O still opens the link. An open task always shows its link and date chips ("Add link", "Add date" when empty).

## 1.0.0 (unreleased)

The first release.

- **Capture from anywhere**: ⌥Space (or a shortcut you record) opens a small panel over any app. Return saves, ⇧Return saves and keeps the panel open, Esc discards. Closing the window keeps Doot running.
- **Dates in plain words**: "fri", "tomorrow", "next week", "dec 20" in the title become the due date, shown as a removable chip. The date popover (⇧⌘D) has presets, a typed date and a calendar.
- **Links**: paste a link and the task gets the page's title, from the clipboard or one HTML-only fetch from the link's own site (no cookies, no subresources, local addresses never fetched). A link chip; ⌘O opens it. Settings > Fetch Link Titles turns fetching off.
- **Views**: Inbox, Today (In progress, Overdue with Reschedule, Today), Upcoming (this week to later) and Done. Every open task lives in exactly one, with sidebar counts; a task finished today stays in its view, ticked, until the day ends. ⌘1 to ⌘4, ⌘0.
- **Recently Deleted** (⌘5): deleted tasks wait 30 days with every field. ⌘⌫ recovers one; deleting one for good or emptying the view asks first and can't be undone.
- **Tasks**: three statuses (⌘K done, ⇧⌘K in progress), one plain-text note per task, open as a card with Return, undo and redo for every change in the main window except a permanent delete.
- **Search** (⌘F) over titles, notes and links, finished tasks included.
- **Mac basics**: every command in the menu bar, a Keyboard Shortcuts window (⌘/), Settings (shortcut, Launch at Login, Fetch Link Titles, Light / Dark / System).
- **Private**: sandboxed, local only, no account, no analytics.
