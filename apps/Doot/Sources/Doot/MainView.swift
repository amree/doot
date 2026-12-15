import DootCore
import KeyboardShortcuts
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct MainView: View {
    /// The narrowest list that still shows a row's title beside its link
    /// and due text, and the window that holds it beside the sidebar.
    static let minListWidth: CGFloat = 440
    static let maxSidebarWidth: CGFloat = 220
    /// The widest sidebar beside the narrowest list (review fixes-1, 3).
    static let minWindowWidth: CGFloat = maxSidebarWidth + minListWidth

    @Bindable var model: ListModel
    @Query private var items: [TodoItem]
    @Environment(\.undoManager) private var undoManager
    @FocusState private var focus: Focus?
    /// The list's width, for the toolbar's search item (`SearchToolbar`).
    @State private var listWidth: Double = 1000
    /// ⌘F or the magnifying glass expanded the search field, until it loses focus.
    @State private var searchActive = false

    /// What SwiftUI focuses. A card's title and note are AppKit fields that
    /// focus themselves (`CardFields`).
    enum Focus: Hashable { case sidebar, list, search }

    private var menuState: MenuState { model.menuState }

    var body: some View {
        let sections = model.sections(from: items)
        let rows = sections.flatMap(\.items)
        NavigationSplitView {
            Sidebar(model: model, items: items, focus: $focus)
                // A cap, so a wide sidebar never squeezes the list below its minimum.
                .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: Self.maxSidebarWidth)
        } detail: {
            TaskList(model: model, sections: sections, focus: $focus)
                .navigationSplitViewColumnWidth(min: Self.minListWidth, ideal: 680)
                // The column minimum alone was not enforced (a 420 pt list seen).
                .frame(minWidth: Self.minListWidth)
                .onGeometryChange(for: Double.self) { $0.size.width } action: { listWidth = $0 }
                // While searching the results belong to no view (RESEARCH Part 4, 2).
                .navigationTitle(model.isSearching ? Search.title(in: model.view) : model.view.title)
                .navigationSubtitle(model.isSearching ? Search.countText(rows.count) : model.state.subtitle(items.map(\.record)))
                // The count, once typing pauses (RESEARCH Part 4, 5).
                .task(id: model.query) {
                    guard model.isSearching else { return }
                    try? await Task.sleep(for: .milliseconds(500))
                    if !Task.isCancelled { ListModel.announce(Search.countText(rows.count)) }
                }
                .toolbar {
                    // Recently Deleted's own action, as Notes and Photos put it in the view.
                    if model.view == .deleted, !model.isSearching {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Empty") { model.confirmEmpty() }
                                .disabled(model.count(.deleted, from: items) == 0)
                                .help(ShortcutMap.helpText("Empty Recently Deleted", .empty))
                                .accessibilityLabel("Empty Recently Deleted")
                        }
                        ToolbarSpacer(.fixed, placement: .primaryAction)
                    }
                    // Both trailing at every width: the field never goes to
                    // an overflow menu, which left + alone mid-toolbar.
                    ToolbarItem(placement: .primaryAction) {
                        Button("New Task", systemImage: "plus") { model.newTask() }
                            .help(ShortcutMap.helpText("New task", .newTask))
                    }
                    // Its own capsule: the field's focus ring cut into the + button's.
                    ToolbarSpacer(.fixed, placement: .primaryAction)
                    // RESEARCH Part 4's fallback: `.searchable`'s field never
                    // passed ↓ or Esc to SwiftUI on macOS 27 (drive spike), so
                    // the system search field, wrapped, whose delegate sees them.
                    // In a narrow window it is a button until ⌘F or a click
                    // (SearchToolbar, NSSearchToolbarItem's behaviour).
                    ToolbarItem(placement: .primaryAction) {
                        if SearchToolbar.showsField(listWidth: listWidth, query: model.query, active: searchActive) {
                            SearchField(model: model, focusOnMake: searchActive,
                                        toResults: { if !rows.isEmpty { focus = .list } },
                                        leave: { model.endSearch(); focus = .list },
                                        // Only with nothing typed: a state change as
                                        // focus went to the results lost the list's
                                        // Esc there (search.drive). A search left
                                        // from the results: onChange(isSearching).
                                        // Spaces are no search: cleared, so nothing holds it open.
                                        endEditing: {
                                            if Search.words(model.query).isEmpty {
                                                if !model.query.isEmpty { model.query = "" }
                                                searchActive = false
                                            }
                                        })
                                .frame(minWidth: SearchToolbar.narrowField, idealWidth: SearchToolbar.fieldWidth(listWidth: listWidth),
                                       maxWidth: SearchToolbar.fieldWidth(listWidth: listWidth))
                        } else {
                            Button("Search", systemImage: "magnifyingglass") { model.beginSearch() }
                                .help(ShortcutMap.helpText(Search.placeholder(in: model.view), .search))
                        }
                    }
                }
        }
        .frame(minWidth: Self.minWindowWidth, minHeight: 400)
        .focusedSceneValue(\.menuState, menuState)
        .onAppear {
            model.undoManager = undoManager
            focus = .list
        }
        // With the sidebar focusable too, focus set on appear was sometimes
        // dropped at launch (seen in the Xcode build); set it again once on screen.
        .task {
            try? await Task.sleep(for: .milliseconds(100))
            if focus == nil { focus = .list }
        }
        .onChange(of: undoManager) { model.undoManager = $1 }
        .onChange(of: rows.map(\.id), initial: true) { model.ensureSelection(in: $1) }
        // Closing the card hands focus back to the list, on the same row.
        .onChange(of: model.editingID) { if $1 == nil { focus = .list } }
        // ⌘1–⌘7, ⌘} and ⌘{ put focus in the list (RESEARCH Part 2, 2). A
        // change made in the sidebar (arrows, a click) leaves focus there, so
        // ↑ ↓ keep moving through the views; → or Return enters the list.
        .onChange(of: model.view) { if focus != .sidebar { focus = .list } }
        // ⌘C copies rows only while the list has the keys (`ListModel.copyRowsHere`).
        .onChange(of: focus, initial: true) { model.listHasFocus = $1 == .list }
        .onChange(of: model.listFocusRequest) { focus = .list }
        // `.search` matches no view: it takes SwiftUI's focus off the list
        // while the field has the keys, as before the narrow-window change.
        // A search ended from the results (Esc, a view key): the field,
        // unfocused and empty, collapses again in a narrow window.
        .onChange(of: model.isSearching) { _, searching in
            if !searching, !SearchField.hasFocus { searchActive = false }
        }
        .onChange(of: model.searchFocusRequest) {
            searchActive = true
            focus = .search
        }
        // The popover closing gives focus back to the list; an open card
        // takes its own field back (CardFields).
        .onChange(of: model.popoverID) { old, new in
            if old != nil, new == nil, model.editingID == nil { focus = .list }
        }
        // Closing the window keeps an open title too (quitting: AppDelegate).
        .onDisappear { model.closeEditor() }
    }
}

/// The list's rhythm (PLAN 8.5, user feedback 2026-12-10: "feels quite
/// tight"), the same in every view.
enum Layout {
    /// Row height.
    static let row: CGFloat = 32
    /// How far a sidebar row's drop target reaches above and below its
    /// label, so the whole row's height takes a drop (a sidebar row is
    /// about 32 pt high, its label about 20).
    static let sidebarDropSlack: CGFloat = 6
    /// Space above a section header, and between it and its first row.
    static let aboveHeader: CGFloat = 20
    static let belowHeader: CGFloat = 6
    /// Added to the list's own 10 pt row inset, so the selection starts 20
    /// pt from the edges, under the title.
    static let listInset: CGFloat = 10
    /// Extra room under the title and subtitle.
    static let listTop: CGFloat = 6
}

/// Inbox | Today, Upcoming, Anytime | Done, All, Recently Deleted: three
/// groups separated by space, in ⌘1–⌘7 order, with counts (canvas,
/// "Proposal (Q19)" frames; DECISIONS 2026-12-14). Done has no count; All
/// counts every open task; Recently Deleted everything in it (none shown at 0).
/// Rows dragged onto the Inbox or Anytime move there.
struct Sidebar: View {
    let model: ListModel
    let items: [TodoItem]
    var focus: FocusState<MainView.Focus?>.Binding
    /// The row a drag is over that will take it (Inbox, Anytime).
    @State private var dropTarget: ViewKind?

    var body: some View {
        // No row is selected during a search; picking one leaves it.
        let selection = Binding<ViewKind?>(get: { model.isSearching && !Search.keepsViewSelected(model.view) ? nil : model.view }, set: { if let v = $0 { model.show(v) } })
        List(selection: selection) {
            Section { row(.inbox) }
            Section { row(.today); row(.upcoming); row(.anytime) }
            Section { row(.done); row(.all); row(.deleted) }
        }
        .focused(focus, equals: .sidebar)
        .onKeyPress(keys: [.rightArrow, .return]) { _ in
            focus.wrappedValue = .list
            return .handled
        }
    }

    private func row(_ kind: ViewKind) -> some View {
        let count = model.count(kind, from: items)
        return Label(kind.title, systemImage: kind.symbol)
            // The drop target is the whole row, not its label (user report
            // 2026-12-15): the label fills the row's width, and its hit area
            // the row's height (padding taken back so the row keeps its size).
            // A drop on the List itself never arrives: the sidebar's outline
            // view under it takes drags first; a row's own target is above it.
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Layout.sidebarDropSlack)
            .contentShape(Rectangle())
            .onDrop(of: [.dootTasks], delegate: SidebarDropDelegate(kind: kind, model: model, target: $dropTarget))
            .padding(.vertical, -Layout.sidebarDropSlack)
            .badge(count ?? 0)
            // The drop highlight, behind the whole row.
            .listRowBackground(dropTarget == kind ? RoundedRectangle(cornerRadius: 6).fill(Color.accentColor.opacity(0.25))
                .padding(.horizontal, 10) : nil)
            .tag(kind)
            .accessibilityLabel(count.map { "\(kind.title), \($0) tasks" } ?? kind.title)
    }
}

/// Rows dragged over a sidebar row: the Inbox and Anytime light up and take
/// them (`ListState.move(_:to:)`) when the drop would move something; no
/// other row does (`DropRules.takesDrops`).
struct SidebarDropDelegate: DropDelegate {
    let kind: ViewKind
    let model: ListModel
    @Binding var target: ViewKind?

    private var accepts: Bool {
        DropRules.takesDrops(kind) && (model.draggingIDs.isEmpty || model.wouldMove(model.draggingIDs, to: kind))
    }

    func validateDrop(info: DropInfo) -> Bool { info.hasItemsConforming(to: [.dootTasks]) && accepts }

    func dropEntered(info: DropInfo) {
        model.dropLine = nil
        if accepts { target = kind }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        if accepts { target = kind } else if target == kind { target = nil }
        return DropProposal(operation: accepts ? .move : .forbidden)
    }

    func dropExited(info: DropInfo) { if target == kind { target = nil } }

    func performDrop(info: DropInfo) -> Bool {
        target = nil
        model.dropLine = nil
        guard accepts else { return false }
        // A drag from this window: its ids are known at once.
        if !model.draggingIDs.isEmpty {
            defer { model.draggingIDs = [] }
            return model.move(model.draggingIDs, to: kind)
        }
        for provider in info.itemProviders(for: [.dootTasks]) {
            _ = provider.loadTransferable(type: TaskDrag.self) { result in
                guard case .success(let drag) = result else { return }
                DispatchQueue.main.async { _ = model.move(Set(drag.ids), to: kind) }
            }
        }
        return true
    }
}

/// Where a reordering drop will land: above or below a row.
struct DropLine: Equatable {
    let id: UUID
    let before: Bool
}

/// A drag over a list row: a line above or below it shows where the rows
/// land (`DropRules`), and the drop reorders them in this section
/// (`ListState.reorder`, which keeps them among the same day's tasks).
struct RowDropDelegate: DropDelegate {
    let id: UUID
    let section: ListSection
    let model: ListModel
    /// The row's height as drawn (an open card is taller).
    let height: CGFloat
    @Binding var line: DropLine?

    /// The move, if it would reorder anything (a dry run: a drop onto
    /// another day or section shows no line and is refused).
    private func move(_ info: DropInfo) -> (from: IndexSet, to: Int)? {
        let dragged = section.ids.filter(model.draggingIDs.contains)
        guard model.state.canReorder, dragged.count == model.draggingIDs.count,
              let m = DropRules.move(dragged: dragged, onto: id, before: DropRules.before(y: Double(info.location.y), height: height),
                                     in: section.ids),
              model.wouldReorder(section.kind, from: m.from, to: m.to) else { return nil }
        return m
    }

    func validateDrop(info: DropInfo) -> Bool { info.hasItemsConforming(to: [.dootTasks]) }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        guard move(info) != nil else {
            if line?.id == id { line = nil }
            return DropProposal(operation: .forbidden)
        }
        line = DropLine(id: id, before: DropRules.before(y: Double(info.location.y), height: height))
        return DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) { if line?.id == id { line = nil } }

    func performDrop(info: DropInfo) -> Bool {
        defer {
            line = nil
            model.draggingIDs = []
        }
        guard let m = move(info) else { return false }
        model.reorder(section.kind, from: m.from, to: m.to)
        return true
    }
}

/// The drag preview (user decision 2026-12-15, Linear-style): the task's
/// status glyph and title in the list's 13 pt on a small card, at most
/// 280 pt wide; several tasks: the first title and "+N".
struct DragCard: View {
    let status: Status
    let title: String
    let count: Int

    var body: some View {
        HStack(spacing: 8) {
            StatusGlyph(status: status).frame(width: 16, height: 16)
            Text(title.isEmpty ? "New task" : title)
                .font(.body)
                .lineLimit(1)
                .truncationMode(.tail)
            if let badge = DropRules.previewBadge(count: count) {
                Text(badge)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(Capsule().fill(.quaternary))
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 28)
        .frame(maxWidth: 280, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.card).shadow(color: .black.opacity(0.18), radius: 4, y: 2))
    }
}

extension ViewKind {
    var symbol: String {
        switch self {
        case .inbox: "tray"
        case .today: "sun.max"
        case .upcoming: "calendar"
        case .anytime: "square.stack"
        case .done: "checkmark.circle"
        case .all: "list.bullet"
        case .deleted: "trash"
        }
    }
}

struct TaskList: View {
    @Bindable var model: ListModel
    let sections: [(section: ListSection, items: [TodoItem])]
    var focus: FocusState<MainView.Focus?>.Binding
    @Environment(\.openWindow) private var openWindow

    /// 32 pt rows with no padding above or below (PLAN 8.5).
    private let rowInsets = EdgeInsets(top: 0, leading: 2, bottom: 0, trailing: 8)

    var body: some View {
        let rows = sections.flatMap(\.items)
        let counts = model.headerCounts(sections.map(\.section))
        // The open card is drawn without the selection highlight, so it reads
        // as a card; it stays selected in the model underneath.
        let selection = Binding(get: { model.editingID == nil ? model.selection : [] }, set: { model.selection = $0 })
        let dimmed = model.editingID != nil
        ScrollViewReader { proxy in
            List(selection: selection) {
                ForEach(sections, id: \.section.kind) { section, items in
                    if section.kind != .plain {
                        // No tag: not selectable, so arrows skip it.
                        SectionHeader(kind: section.kind, items: items, model: model, count: counts[section.kind])
                            .opacity(dimmed ? 0.4 : 1)
                            .listRowSeparator(.hidden)
                            .listRowInsets(rowInsets)
                    }
                    ForEach(items) { item in
                        TaskRow(item: item, section: section.kind, model: model, focus: focus)
                            .opacity(dimmed && model.editingID != item.id ? 0.4 : 1)
                            .tag(item.id)
                            // A drag carries the selection if it starts in it,
                            // else this row (`ListState.dragged`), with a small
                            // card as its picture; it reorders within this
                            // section (the drop line) or goes to the sidebar's
                            // Inbox or Anytime. Not from Done or Recently Deleted.
                            .modifier(RowDrag(item: item, section: section, model: model, line: Binding(get: { model.dropLine }, set: { model.dropLine = $0 }),
                                              enabled: model.view != .done && model.view != .deleted))
                    }
                    .listRowSeparator(.hidden)
                    .listRowInsets(rowInsets)
                }
                if !rows.isEmpty, model.view != .done, model.view != .deleted, !model.isSearching {
                    NewTaskRow { model.newTask() }
                    .opacity(dimmed ? 0.4 : 1)
                    .listRowSeparator(.hidden)
                    .listRowInsets(rowInsets)
                }
            }
            .environment(\.defaultMinListRowHeight, Layout.row)
            // The selection is inset from the list's edges by the window's
            // content margin (20 pt, where the title starts), not 10 pt.
            .safeAreaPadding(.horizontal, Layout.listInset)
            // A little more room between the title and the first section.
            .contentMargins(.top, Layout.listTop, for: .scrollContent)
            .focused(focus, equals: .list)
            .contextMenu(forSelectionType: UUID.self) { ids in
                // Built from ShortcutMap's list, each item with the main
                // menu's chord, acting on the selection as the main menu does
                // (coordinator decision 2026-12-15: no bare keys here).
                ForEach(ShortcutMap.contextCommands(inRecentlyDeleted: model.view == .deleted), id: \.self) { command in
                    if command == .setDate || command == .delete || command == .editLink { Divider() }
                    ContextItem(command: command, ids: ids, model: model)
                }
            } primaryAction: { ids in
                // Return and double-click open the row as a card.
                if ids.count == 1 { model.openTask(ids.first) }
            }
            // Bare keys: list only, never while a card or the popover is open,
            // never with a modifier other than Shift (RESEARCH Part 2, 3).
            // ← goes to the sidebar (RESEARCH Part 2, 2).
            .onKeyPress(.leftArrow) {
                guard ListKeys.leftGoesToSidebar(editing: model.editingID != nil, popover: model.state.popoverOpen)
                else { return .ignored }
                focus.wrappedValue = .sidebar
                return .handled
            }
            // Every key press reaches `ListKeys`, which matches the typed
            // character (⇧D, ?, #) and keeps the G prefix; arrows and the
            // rest go on to the list.
            // ⌥⌘↑ ⌥⌘↓ are Move Up / Move Down (menu items). Off at a group's
            // edge, the key would reach the list and move the selection: it
            // stops here instead, so the selection never moves.
            .onKeyPress(keys: [.upArrow, .downArrow], phases: [.down, .repeat]) { press in
                press.modifiers.isSuperset(of: [.command, .option]) ? .handled : .ignored
            }
            // Held keys repeat: J and K keep moving, the others do not fire again.
            .onKeyPress(phases: [.down, .repeat]) { press in
                let other = !press.modifiers.isDisjoint(with: [.command, .option, .control])
                let code = NSApp.currentEvent.flatMap { $0.type == .keyDown ? $0.keyCode : nil }
                guard let command = model.keys.press(press.characters, keyCode: code, other: other,
                                                     isRepeat: press.phase == .repeat, editing: model.editingID != nil,
                                                     popover: model.state.popoverOpen, now: model.now())
                else { return .ignored }
                switch command {
                case .toggleDone: model.toggleDone()
                case .down: model.moveSelection(by: 1)
                case .up: model.moveSelection(by: -1)
                case .planToday: model.togglePlanToday()
                case .datePopover: model.openDatePopover()
                case .openLink: model.openLinks()
                case .statusPopover: model.openStatusPopover()
                case .newTask: model.newTask()
                case .search: model.beginSearch()
                case .shortcuts: openWindow(id: "shortcuts")
                case .recover: model.recover()
                case .show(let kind): model.showFromMenu(kind)
                case .prefix, .ignore: break
                }
                return .handled
            }
            // ⌫ reaches the list as deleteBackward, not as a key press.
            // In Recently Deleted it asks to Delete Immediately (`deleteKey`).
            .onDeleteCommand { model.deleteKey() }
            // Esc in the results: back to the view and its row (a card's
            // fields take Esc themselves while one is open).
            .onExitCommand { if model.isSearching, model.editingID == nil { model.endSearch() } }
            .overlay {
                // The List stays in the hierarchy so focus has somewhere to rest.
                if rows.isEmpty {
                    if model.isSearching { ContentUnavailableView.search(text: model.query) } else { EmptyState(model: model) }
                }
            }
            // List is lazy: a row off screen is never built, so the new row's
            // field would never take focus. Scroll to the open row, and to a
            // single selected row so J and K keep it in view (RESEARCH Part 2, 7).
            .onChange(of: model.editingID) { if let id = $1 { proxy.scrollTo(id) } }
            // The popover hangs from a row, which must be built to show it.
            .onChange(of: model.popoverID) { if let id = $1 { proxy.scrollTo(id) } }
            .onChange(of: model.selection) { if $1.count == 1, let id = $1.first { proxy.scrollTo(id) } }
        }
    }
}

/// "In progress", "Overdue" with Reschedule, "Today", an Upcoming range with
/// its dates in grey ("Next Week  14 – 20 Dec"), or a Done day: a 17 pt day
/// number and the weekday. Then a hairline to the right edge (PLAN 9.1).
/// "+ New task" at the end of a list: an action, not a task (user
/// feedback 2026-12-10). A gap above, 11 pt tertiary text and a small plus
/// at the section headers' edge, not in a task row's circle column.
struct NewTaskRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "plus").imageScale(.small)
                Text("New task")
            }
            .font(.subheadline)
            .foregroundStyle(Color.tertiaryText)
        }
        .buttonStyle(.plain)
        // 8 pt + the 24 pt frame's slack: about 15 pt of white between
        // the last row and the text (measured at 2x).
        .frame(height: 24)
        .padding(.top, 8)
    }
}

struct SectionHeader: View {
    let kind: ListSection.Kind
    let items: [TodoItem]
    let model: ListModel
    /// Its open count in Today (`ListModel.headerCounts`), else nil.
    var count: Int?

    var body: some View {
        let now = model.today, cal = model.calendar
        let late = items.contains { $0.status != .done && model.due($0).map { $0 < cal.startOfDay(for: now) } ?? false }
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            switch kind {
            case .day(let day):
                let header = DateRules.dayHeader(day, now: now, calendar: cal)
                Text(header.number).font(.title2.bold())
                    .foregroundStyle(late ? AnyShapeStyle(Color.overdue) : AnyShapeStyle(.primary))
                Text(header.weekday).font(.subheadline.weight(.semibold))
                    .foregroundStyle(late ? Color.overdue : Color.metadata)
            case .upcoming(let range):
                Text(range.title).font(.headline)
                if let dates = ViewRules.rangeLabel(range, now: now, calendar: cal) {
                    Text(dates).font(.subheadline).monospacedDigit().foregroundStyle(Color.metadata)
                }
            default:
                Text(title).font(.headline)
                    .foregroundStyle(kind == .overdue ? AnyShapeStyle(Color.overdue) : AnyShapeStyle(.primary))
                // Today's sections say how many are open (Fable workflow review).
                if let n = count {
                    Text("\(n)").font(.subheadline).monospacedDigit().foregroundStyle(Color.metadata)
                        .accessibilityLabel(n == 1 ? "1 task" : "\(n) tasks")
                }
            }
            Rectangle().fill(.separator).frame(height: 1).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
            if kind == .overdue, model.view == .today || model.view == .all, late {
                Button("Reschedule") { model.rescheduleOverdue() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                    .keyTooltip("Move every overdue task to today", .reschedule, in: model.editingID == nil ? .list : .field)
            }
        }
        .padding(.top, kind == .plain ? 0 : Layout.aboveHeader)
        .padding(.bottom, Layout.belowHeader)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var title: String {
        switch kind {
        case .inProgress: "In progress"
        case .overdue: "Overdue"
        case .done: "Done"
        case .view(let v): v.title
        default: "Today"
        }
    }
}

struct TaskRow: View {
    let item: TodoItem
    let section: ListSection.Kind
    @Bindable var model: ListModel
    var focus: FocusState<MainView.Focus?>.Binding
    @State private var fields = CardFields()
    @State private var titleX = DraftColumn.initial
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isOpen: Bool { model.editingID == item.id }

    var body: some View {
        Group {
            if isOpen, let draft = model.state.editor?.draft {
                NewTaskCard(item: item, draft: draft, model: model, glyph: glyph)
            } else if isOpen { card } else { row }
        }
        .modifier(RowAccessibility(item: item, model: model, isOpen: isOpen, due: dueText?.text, completed: section == .done,
                                   daysLeft: daysLeft))
    }

    /// Search results say where each task lives; a view's rows say less
    /// where the header says it (RESEARCH Part 4, 2).
    private var dueText: (text: String, overdue: Bool)? {
        // Recently Deleted (and a search in it) says how long the task is kept.
        if let left = daysLeft { return (RecentlyDeleted.daysLeftText(left), false) }
        if model.isSearching {
            return DateRules.searchRowText(model.due(item), status: item.status, completedAt: item.completedAt, section: section,
                                           leftInbox: item.leftInbox, planned: model.isPlanned(item),
                                           now: model.today, calendar: model.calendar)
        }
        return DateRules.rowDueText(model.due(item), status: item.status, section: section, view: model.view, now: model.today,
                                    calendar: model.calendar, kept: model.state.isKeptInPlace(item.id), planned: model.isPlanned(item))
    }

    private var daysLeft: Int? {
        item.deletedAt.map { RecentlyDeleted.daysLeft(deletedAt: $0, now: model.today, calendar: model.calendar) }
    }

    /// Completing: the check draws in, the title fades to grey and is struck
    /// through, the row stays (PLAN 8.2). None with Reduce Motion.
    private var completion: Animation? { reduceMotion ? nil : .easeOut(duration: 0.2) }

    private var glyph: some View {
        Button { model.toggleDone([item.id]) } label: {
            StatusGlyph(status: item.status)
                .contentTransition(.symbolEffect(.replace))
                .animation(completion, value: item.status)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -2)
        // A deleted task is read only until recovered.
        .disabled(item.deletedAt != nil)
        .keyTooltip(item.deletedAt != nil ? "Recover to change" : item.status == .done ? "Mark as todo" : "Mark as done",
                    item.deletedAt != nil ? .recover : .toggleDone, in: model.editingID == nil ? .list : .field)
        .accessibilityHidden(true)
    }

    /// The matched letters semibold, one `Text`, so VoiceOver reads the
    /// title as one run (RESEARCH Part 4, 5).
    private func highlighted(_ text: String, font: Font = .body) -> Text {
        guard model.isSearching else { return Text(text) }
        var a = AttributedString(text)
        for r in Search.ranges(of: Search.words(model.query), in: text) {
            if let ar = Range(NSRange(r, in: text), in: a) { a[ar].font = font.weight(.semibold) }
        }
        return Text(a)
    }

    /// A closed row: glyph, title, then the note glyph, host and due text on the right.
    private var row: some View {
        let done = item.status == .done
        // A selected row draws its text in the hierarchical `.primary` style,
        // which turns white on the accent fill (PLAN 9.1).
        let selected = model.selection.contains(item.id) && model.editingID == nil
        let grey = selected ? AnyShapeStyle(.primary) : AnyShapeStyle(Color.metadata)
        return HStack(spacing: 8) {
            glyph
            // A Done title is grey metadata, not tertiary (under 4.5:1); the
            // strikethrough says Done. A row started in Inbox or Upcoming and
            // kept in place is grey too, until it moves to Today.
            let dim = done || model.state.isKeptInPlace(item.id)
            highlighted(item.title)
                .strikethrough(done)
                .foregroundStyle(dim && !selected ? AnyShapeStyle(Color.metadata) : AnyShapeStyle(.primary))
                .lineLimit(1)
                .animation(completion, value: done)
            Spacer(minLength: 8)
            // A note shows as one small glyph, never its text (RESEARCH Part 5, 2).
            if !item.note.isEmpty {
                Image(systemName: "note.text")
                    .imageScale(.small)
                    .font(.subheadline)
                    .foregroundStyle(grey)
                    .help("Has a note")
            }
            if let url = item.url, let host = LinkRules.hostLabel(url) {
                // The property standard: the value on a row does what its
                // chip does, the link popover (⌘O still opens the link).
                Button { model.openLinkPopover(item.id) } label: {
                    Label { highlighted(host, font: .subheadline) } icon: { LinkIcon(url: url, size: 10) }
                        .labelStyle(.titleAndIcon).imageScale(.small)
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(grey)
                // Read only in Recently Deleted: drawn the same, does nothing.
                .disabled(daysLeft != nil)
                .keyTooltip(daysLeft != nil ? "Recover to edit the link" : "Edit link", daysLeft != nil ? .recover : .editLink,
                            in: model.editingID == nil ? .list : .field)
                .accessibilityLabel(LinkService.spoken(url, label: host))
            }
            TaskAgeText(item: item, model: model, style: grey)
            if let left = daysLeft {
                // Recently Deleted: how long it is kept, not a button (read only).
                Text(RecentlyDeleted.daysLeftText(left)).monospacedDigit()
                    .font(.subheadline)
                    .foregroundStyle(grey)
                    .help("Deleted for good in \(RecentlyDeleted.daysLeftText(left))")
            } else if let due = dueText {
                // Only overdue has a glyph, the flag (canvas, "Proposal (Q19)").
                Button { model.openDatePopover(item.id) } label: {
                    if due.overdue {
                        Label(due.text, systemImage: "flag").labelStyle(.titleAndIcon).imageScale(.small)
                    } else {
                        Text(due.text).monospacedDigit()
                    }
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(due.overdue && !selected ? AnyShapeStyle(Color.overdue) : grey)
                .keyTooltip("Set date", .setDate, in: model.editingID == nil ? .list : .field)
            }
        }
        .frame(height: Layout.row)
        // The popover hangs from the right end of the row (canvas, Date popover).
        .overlay(alignment: .trailing) { popoverAnchor }
        .overlay(alignment: .trailing) { linkAnchor }
        .overlay(alignment: .trailing) { statusAnchor }
    }

    /// The open card (PLAN 8.2, canvas "Task open with a note"): the title
    /// field, the note, then chips for status, date and link, and the ⌘↩ hint.
    private var card: some View {
        let id = item.id
        return DraftStack {
            HStack(spacing: 8) {
                glyph
                DraftField(text: model.draft, label: "Title", font: .preferredFont(forTextStyle: .body), actions: DraftFieldActions(
                    text: { model.draft = $0 },
                    paste: { _, after, _ in model.draft = after },
                    submit: { _ in model.closeEditor() },
                    cancel: { model.cancelEditor() },
                    removeChip: {},
                    endEditing: { CardFields.closeIfLeft(id, model, refocus: { fields.focusTitle() }) },
                    toNote: { fields.focusNote(atStart: $0) }),
                    made: { fields.field = $0; fields.focusTitle() })
                    .draftTitleX($titleX)
            }
            .frame(height: 22)
        } note: {
            DraftNote(text: model.note, font: .systemFont(ofSize: 13), actions: DraftNoteActions(
                text: { model.note = $0 },
                backToTitle: { fields.focusTitle() },
                cancel: { model.cancelEditor() },
                submit: { _ in model.closeEditor() },
                focus: { if !$0 { CardFields.closeIfLeft(id, model, refocus: { fields.focusTitle() }) } }),
                made: { fields.note = $0 })
                .padding(.leading, titleX)
        } chips: {
            HStack(spacing: 8) {
                // The status popover (the property standard; S, ⇧⌘S).
                Button { model.openStatusPopover(item.id) } label: {
                    Chip(text: item.status.title, symbol: item.status.symbol)
                }
                .buttonStyle(.plain)
                .keyTooltip("Status", .status, in: .field)
                .accessibilityLabel("Status, \(item.status.title)")
                .popover(isPresented: statusBinding, arrowEdge: .bottom) { StatusPopover(model: model) }
                Button { model.openDatePopover(item.id) } label: {
                    Chip(text: model.due(item).map { DateRules.relative($0, now: model.today, calendar: model.calendar) } ?? "Add date",
                         symbol: "calendar")
                }
                .buttonStyle(.plain)
                .keyTooltip("Set date", .setDate, in: .field)
                .accessibilityLabel("Date, \(model.due(item).map { DateRules.relative($0, now: model.today, calendar: model.calendar) } ?? "none")")
                .popover(isPresented: popoverBinding, arrowEdge: .bottom) { DatePopover(model: model) }
                // Always shown (the property standard): "Add link" when empty;
                // it opens the link popover, ⌘O opens the link itself.
                let link = ListRules.linkChipLabel(item.url)
                Button { model.openLinkPopover(item.id) } label: { Chip(text: link ?? "Add link", symbol: "link", linkURL: item.url) }
                    .buttonStyle(.plain)
                    .keyTooltip(link == nil ? "Add link" : "Edit link", .editLink, in: .field)
                    .accessibilityLabel(link.map { LinkService.spoken(item.url, label: $0) } ?? "Add link")
                    .popover(isPresented: linkBinding, arrowEdge: .bottom) { LinkPopover(model: model) }
                Spacer()
                Text("⌘↩")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.metadata)
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.separator))
                    .keyTooltip("Close", keys: ["⌘↩", "Esc"])
                    .accessibilityHidden(true)
            }
            .padding(.leading, titleX)
        }
        .padding(.vertical, DraftRhythm.cardPadding)
        .background { CardBackground() }
        // A click inside the card is not leaving it (`CardFocus`).
        .modifier(CardClicks(id: item.id, model: model, refocus: { fields.focusTitle() }))
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .onChange(of: model.popoverID) { if $1 == nil { fields.focusTitle() } }
    }

    private var statusBinding: Binding<Bool> {
        Binding(get: { model.statusPopoverID == item.id },
                set: { if !$0, model.statusPopoverID == item.id { model.statusPopoverID = nil } })
    }

    /// A closed row's status popover hangs from its right end, as the date's does.
    private var statusAnchor: some View {
        Color.clear.frame(width: 40, height: Layout.row)
            .popover(isPresented: statusBinding, arrowEdge: .bottom) { StatusPopover(model: model) }
    }

    private var linkBinding: Binding<Bool> {
        Binding(get: { model.linkPopoverID == item.id }, set: { if !$0, model.linkPopoverID == item.id { model.linkPopoverID = nil } })
    }

    /// A closed row's link popover hangs from its right end, by the host label.
    private var linkAnchor: some View {
        Color.clear.frame(width: 40, height: Layout.row)
            .popover(isPresented: linkBinding, arrowEdge: .bottom) { LinkPopover(model: model) }
    }

    private var popoverBinding: Binding<Bool> {
        Binding(get: { model.datePopoverID == item.id }, set: { if !$0, model.datePopoverID == item.id { model.datePopoverID = nil } })
    }

    private var popoverAnchor: some View {
        Color.clear.frame(width: 40, height: Layout.row)
            .popover(isPresented: popoverBinding, arrowEdge: .bottom) { DatePopover(model: model) }
    }
}

/// The open card's surface: 12 pt wider than the list on each side, radius
/// 10 (canvas). The shadow is kept small: the list clips each row, and a
/// larger one showed as a grey band cut off at the row's top.
struct CardBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(Color.card)
            .shadow(color: .black.opacity(0.14), radius: 5, y: 3)
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator.opacity(0.6)))
            .padding(.horizontal, -12)
    }
}

/// A card's title and note fields (AppKit), to focus them and to tell
/// whether the card still has the keys.
final class CardFields {
    weak var field: NSTextField?
    weak var note: NSTextView?

    /// Focus the title once it is in the window (the row may be built a
    /// moment later, after the list scrolls to it), cursor at the end.
    func focusTitle(tries: Int = 20) {
        guard let field, let window = field.window else {
            if tries > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.focusTitle(tries: tries - 1) } }
            return
        }
        if field.currentEditor() != nil, window.firstResponder === field.currentEditor() { return }
        window.makeFirstResponder(field)
        let end = (field.stringValue as NSString).length
        (field.currentEditor() as? NSTextView)?.setSelectedRange(NSRange(location: end, length: 0))
    }

    /// Cursor at the note's start (↓ from the title) or its end (Tab).
    func focusNote(atStart: Bool = false, tries: Int = 20) {
        guard let note, let window = note.window else {
            if tries > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.focusNote(atStart: atStart, tries: tries - 1) } }
            return
        }
        window.makeFirstResponder(note)
        note.setSelectedRange(NSRange(location: atStart ? 0 : (note.string as NSString).length, length: 0))
        // A long note scrolls to the cursor (review fixes-1, 1).
        note.scrollRangeToVisible(note.selectedRange())
    }

    /// Whether a card's title or note has the keys in the main window. A
    /// status or date change can rebuild the card in another section, so
    /// this asks the window, not one card's fields.
    static var cardHasKeys: Bool {
        let responder = (NSApp.keyWindow ?? NSApp.mainWindow)?.firstResponder
        return responder is DraftFieldEditor || responder is DraftNoteTextView
    }

    /// Focus left a card's field: clicking away keeps what was typed. Wait a
    /// moment (focus may be moving between the title and the note, or into
    /// a rebuilt card). Never under its own popover, and never after a click
    /// inside the card (its padding, a pill: the list took the keys), which
    /// puts the keys back in the title instead (`CardFocus`, user report
    /// 2026-12-14).
    static func closeIfLeft(_ id: UUID, _ model: ListModel, refocus: @escaping () -> Void) {
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            guard model.editingID == id else { return }
            let click = model.lastCardClick.flatMap { $0.id == id ? $0.at : nil }
            // Used once: a later click away is leaving.
            model.lastCardClick = nil
            if CardFocus.closes(cardHasKeys: cardHasKeys, popoverOpen: model.popoverID != nil, lastClickInside: click,
                                now: .now) {
                model.closeEditor()
            } else if !cardHasKeys, model.popoverID == nil {
                refocus()
            }
        }
    }
}

/// Marks a press anywhere on an open card (its padding, the pills, the chips
/// row), so the focus check knows the click stayed inside. The title and
/// note are AppKit fields and take their own clicks. After the press, if no
/// popover opened and no field has the keys, the title takes them back.
struct CardClicks: ViewModifier {
    let id: UUID
    let model: ListModel
    let refocus: () -> Void
    /// A press is under way: marked once, at mouse-down.
    @State private var pressed = false

    func body(content: Content) -> some View {
        content
            // The whole drawn card, with the background's 12 pt overhang each side.
            .padding(.horizontal, 12)
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    pressed = true
                    model.lastCardClick = (id, .now)
                }
                .onEnded { _ in
                    pressed = false
                    DispatchQueue.main.async {
                        if model.editingID == id, model.popoverID == nil, !CardFields.cardHasKeys { refocus() }
                    }
                })
            .padding(.horizontal, -12)
    }
}

/// The card of a task made by ⌘N (user decision: inline, in the list): the
/// capture panel's own title field, note, chips row and key hints, drawn on
/// the card where the task will land. Return saves (a typed date wins over
/// the view's), ⇧Return or ⇧⌘↩ saves and adds another, Esc discards.
struct NewTaskCard<Glyph: View>: View {
    let item: TodoItem
    let draft: CaptureDraft
    let model: ListModel
    let glyph: Glyph
    @State private var fields = CardFields()
    @State private var titleX = DraftColumn.initial

    var body: some View {
        let id = item.id
        DraftStack {
            HStack(spacing: 8) {
                glyph
                DraftField(draft: draft, font: .preferredFont(forTextStyle: .body), actions: DraftFieldActions(
                    text: { model.draft = $0 },
                    paste: { model.pasteIntoDraft(before: $0, after: $1, clipboardTitle: $2) },
                    submit: { shift in shift ? model.addAnother() : model.closeEditor() },
                    cancel: { model.cancelEditor() },
                    removeChip: { model.removeDraftChip() },
                    endEditing: { CardFields.closeIfLeft(id, model, refocus: { fields.focusTitle() }) },
                    toNote: { fields.focusNote(atStart: $0) }),
                    made: { f in
                        fields.field = f
                        fields.focusTitle()
                    })
                    .draftTitleX($titleX)
            }
            .frame(height: 22)
        } note: {
            DraftNote(text: draft.note, font: .systemFont(ofSize: 13), actions: DraftNoteActions(
                text: { model.note = $0 },
                backToTitle: { fields.focusTitle() },
                cancel: { model.cancelEditor() },
                submit: { shift in shift ? model.addAnother() : model.closeEditor() },
                focus: { focused in
                    model.setNoteFocused(focused)
                    if !focused { CardFields.closeIfLeft(id, model, refocus: { fields.focusTitle() }) }
                }),
                made: { fields.note = $0 })
                .padding(.leading, titleX)
        } chips: {
            // The pills (the property standard on a new task): each opens
            // the window's popover on this draft.
            DraftPills(draft: draft, tips: [.status: ("Status", ShortcutMap.keys(.status, in: .field)),
                                            .date: ("Date, or type one", ShortcutMap.keys(.setDate, in: .field)),
                                            .link: ("Link", ShortcutMap.keys(.editLink, in: .field))],
                       open: { pill in
                           switch pill {
                           case .status: model.openStatusPopover(id)
                           case .date: model.openDatePopover(id)
                           case .link: model.openLinkPopover(id)
                           }
                       },
                       // Each binding closes only its own popover: a late dismiss
                       // of one never closes the next one just opened.
                       shown: { pill in
                           switch pill {
                           case .status:
                               Binding(get: { model.statusPopoverID == id },
                                       set: { if !$0, model.statusPopoverID == id { model.statusPopoverID = nil } })
                           case .date:
                               Binding(get: { model.datePopoverID == id },
                                       set: { if !$0, model.datePopoverID == id { model.datePopoverID = nil } })
                           case .link:
                               Binding(get: { model.linkPopoverID == id },
                                       set: { if !$0, model.linkPopoverID == id { model.linkPopoverID = nil } })
                           }
                       },
                       removeDate: { model.removeDraftDate() }, removeLink: { model.removeDraftLink() },
                       statusPopover: { StatusPopover(model: model) }, datePopover: { DatePopover(model: model) },
                       linkPopover: { LinkPopover(model: model) })
                .frame(height: 24)
                .padding(.leading, titleX)
        } hints: {
            DraftHints(draft: draft, dismissAdded: { model.dismissAdded() })
                .padding(.leading, titleX)
        }
        .padding(.vertical, DraftRhythm.cardPadding)
        .background { CardBackground() }
        // A click inside the card is not leaving it (`CardFocus`).
        .modifier(CardClicks(id: item.id, model: model, refocus: { fields.focusTitle() }))
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        // The pills anchor the popovers (the row's own anchor is not drawn here).
        .onChange(of: model.popoverID) { if $1 == nil { fields.focusTitle() } }
        // ⇧Return opens the next new task in a new card: its title takes the keys.
        .onChange(of: model.editingID) { if $1 == id { fields.focusTitle() } }
    }
}

/// A chip on the open card: fill, 12 pt medium text (PLAN 9.1).
struct Chip: View {
    let text: String
    let symbol: String
    /// The link chip: the service's icon in place of the chain (`LinkIcon`).
    var linkURL: URL?

    var body: some View {
        Label {
            Text(text)
        } icon: {
            if linkURL != nil { LinkIcon(url: linkURL, size: 9) } else { Image(systemName: symbol) }
        }
            .labelStyle(.titleAndIcon)
            .imageScale(.small)
            .font(.caption.weight(.medium))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(Capsule().fill(.quaternary))
            .contentShape(Capsule())
    }
}

/// The empty state for each view (PLAN 9.2, frame 8; M6 polishes it).
struct EmptyState: View {
    let model: ListModel

    var body: some View {
        // Canvas "Empty Today": the capture shortcut as it is set now.
        let add = KeyboardShortcuts.getShortcut(for: .capture).map { "Press \($0) anywhere to add a task." }
            ?? "Press ⌘N to add a task."
        let (title, symbol, line): (String, String, String) = switch model.view {
        case .inbox: ("Inbox is empty", "tray", "New tasks land here until you sort them. \(add)")
        case .anytime: ("Nothing in Anytime", "square.stack",
                        "Tasks with no date that you moved out of the Inbox (⇧⌘M) show here. Press ⌘N to add one.")
        case .all: ("Nothing to do", "list.bullet", "Every open task shows here, dated or not. \(add)")
        case .today: ("Nothing due today", "sun.max", add)
        case .done: ("Nothing done yet", "checkmark.circle", "Completed tasks are listed here until you delete them.")
        case .upcoming: ("Nothing upcoming", "calendar", "Tasks due from tomorrow on show here. Press ⌘N to add one for tomorrow.")
        case .deleted: ("No recently deleted tasks", "trash",
                        "Deleted tasks wait here for \(RecentlyDeleted.days) days before they are deleted for good.")
        }
        ContentUnavailableView {
            Label(title, systemImage: symbol)
        } description: {
            Text(line)
        } actions: {
            if model.view != .done, model.view != .deleted {
                Button("New Task") { model.newTask() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

/// A closed row is one VoiceOver element ("Call the bank, to do, due today,
/// has link") with its actions. An open card is left alone so its title
/// field is reachable.
private struct RowAccessibility: ViewModifier {
    let item: TodoItem
    let model: ListModel
    let isOpen: Bool
    let due: String?
    /// `due` is the completion day (a Done search result).
    var completed = false
    /// In Recently Deleted.
    var daysLeft: Int?

    func body(content: Content) -> some View {
        if isOpen {
            content
        } else {
            let done = item.status == .done
            content
                .accessibilityElement(children: .combine)
                .accessibilityLabel(RowLabel.text(title: item.title, status: item.status, due: due, hasLink: item.url != nil,
                                                  hasNote: !item.note.isEmpty, completed: completed, daysLeft: daysLeft,
                                                  added: model.age(item)?.spoken))
                .accessibilityActions {
                    if daysLeft != nil {
                        Button("Recover") {
                            model.selection = [item.id]
                            model.recover()
                        }
                        Button("Delete immediately") {
                            model.selection = [item.id]
                            model.confirmDeleteImmediately()
                        }
                    } else {
                        Button(done ? "Mark as todo" : "Mark as done") { model.toggleDone([item.id]) }
                        Button("Mark in progress") { model.toggleInProgress([item.id]) }
                        Button("Set date") { model.openDatePopover(item.id) }
                        // Manual order by keyboard for VoiceOver too (⌥⌘↑ ⌥⌘↓).
                        Button("Move up") {
                            model.selection = [item.id]
                            model.shift(by: -1)
                        }
                        Button("Move down") {
                            model.selection = [item.id]
                            model.shift(by: 1)
                        }
                        Button(item.url == nil ? "Add link" : "Edit link") { model.openLinkPopover(item.id) }
                        if item.url != nil { Button("Open link") { model.openLinks(item.id) } }
                        Button("Delete") {
                            model.selection = [item.id]
                            model.deleteSelection()
                        }
                    }
                }
        }
    }
}

extension Status {
    /// The SF Symbol for menus and chips.
    var symbol: String {
        switch self {
        case .todo: "circle"
        case .inProgress: "circle.lefthalf.filled"
        case .done: "checkmark.circle.fill"
        }
    }
}

/// Three shapes, so status is never colour alone (PLAN 8.5).
struct StatusGlyph: View {
    let status: Status

    /// One `Image` whose symbol changes, so `.symbolEffect(.replace)` animates
    /// the change (three images would be a removal and an insertion).
    var body: some View {
        let (primary, secondary): (AnyShapeStyle, AnyShapeStyle) = switch status {
        case .todo: (AnyShapeStyle(.tertiary), AnyShapeStyle(.tertiary))
        case .inProgress: (AnyShapeStyle(.orange), AnyShapeStyle(.orange))
        case .done: (AnyShapeStyle(.white), AnyShapeStyle(.green))
        }
        Image(systemName: status.symbol)
            .symbolRenderingMode(status == .done ? .palette : .monochrome)
            .foregroundStyle(primary, secondary)
    }
}

extension NSColor {
    /// See `Color.metadata`; also the note's text in a card.
    static let metadata = NSColor(name: "metadata") { appearance in
        if NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast { return .labelColor }
        let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return dark ? NSColor(srgbRed: 0xAE / 255, green: 0xAE / 255, blue: 0xB2 / 255, alpha: 1)
            : NSColor(srgbRed: 0x5C / 255, green: 0x5C / 255, blue: 0x61 / 255, alpha: 1)
    }
}

extension Color {
    /// Grey for host labels and Done titles: PLAN 9.1's
    /// secondary (#5C5C61 light, #AEAEB2 dark, 6.5:1 and 8.6:1). The system's
    /// secondaryLabelColor measured 3.9:1 on white, under the 4.5:1 text
    /// minimum. With Increase Contrast it becomes the label colour.
    static let metadata = Color(nsColor: .metadata)

    /// "+ New task": quieter than `metadata`, still over 4.5:1 (the
    /// system's tertiary is 1.9:1): #6E6E73 on white 5.1:1, #8E8E93 on the
    /// dark list (#1F1F24) 5.0:1. With Increase Contrast, the label colour.
    static let tertiaryText = Color(nsColor: NSColor(name: "tertiaryText") { appearance in
        if NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast { return .labelColor }
        return appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0x8E / 255, green: 0x8E / 255, blue: 0x93 / 255, alpha: 1)
            : NSColor(srgbRed: 0x6E / 255, green: 0x6E / 255, blue: 0x73 / 255, alpha: 1)
    })

    /// The open card: white on the white list in light (lifted by its
    /// shadow), a raised grey in dark where a shadow does not show.
    static let card = Color(nsColor: NSColor(name: "card") { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255, alpha: 1) : .white
    })

    /// Overdue red, paired with a flag and "late", never alone. PLAN 9.1's
    /// #D92D20 light and #FF6B61 dark: systemRed is about 3.6:1 on white, under
    /// the 4.5:1 text minimum. With Increase Contrast, systemRed's own
    /// high-contrast variant.
    static let overdue = Color(nsColor: NSColor(name: "overdue") { appearance in
        if NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast { return .systemRed }
        let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return dark ? NSColor(srgbRed: 0xFF / 255, green: 0x6B / 255, blue: 0x61 / 255, alpha: 1)
            : NSColor(srgbRed: 0xD9 / 255, green: 0x2D / 255, blue: 0x20 / 255, alpha: 1)
    })
}

/// The toolbar's search field: `NSSearchField` (the look, the clear button,
/// the VoiceOver role), with ↓ and Return going into the results and Esc
/// leaving the search (RESEARCH Part 4, 3 and 7).
struct SearchField: NSViewRepresentable {
    let model: ListModel
    /// Made by ⌘F or a click in a narrow window: take focus at once.
    var focusOnMake = false
    /// ↓ or Return: focus to the results, if any.
    let toResults: () -> Void
    /// Esc: the view and row from before, focus in the list.
    let leave: () -> Void
    /// The field lost focus (a narrow window collapses it when empty).
    var endEditing: () -> Void = {}

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.sendsSearchStringImmediately = true
        field.sendsWholeSearchString = false
        field.delegate = context.coordinator
        context.coordinator.field = field
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        context.coordinator.owner = self
        // "Search Recently Deleted" there (review trash.md should-fix 2).
        let placeholder = Search.placeholder(in: model.view)
        if field.placeholderString != placeholder {
            field.placeholderString = placeholder
            field.setAccessibilityLabel(placeholder)
        }
        // ⌘1–⌘7, the sidebar and ⌘N clear the query in the model.
        if field.stringValue != model.query { field.stringValue = model.query }
        // ⌘F: focus the field with its text selected.
        if context.coordinator.focusRequest != model.searchFocusRequest {
            context.coordinator.focusRequest = model.searchFocusRequest
            Self.focus(field)
        }
    }

    /// The search field has the keys in the key window.
    static var hasFocus: Bool { (NSApp.keyWindow?.firstResponder as? NSTextView)?.delegate is NSSearchField }

    /// A field just made is in no window for a moment: retry, as
    /// `CardFields.focusTitle` does.
    static func focus(_ field: NSSearchField, tries: Int = 20) {
        DispatchQueue.main.asyncAfter(deadline: .now() + (tries == 20 ? 0 : 0.05)) {
            guard let window = field.window else {
                if tries > 0 { focus(field, tries: tries - 1) }
                return
            }
            window.makeFirstResponder(field)
            field.currentEditor()?.selectAll(nil)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(owner: self) }

    final class Coordinator: NSObject, NSSearchFieldDelegate {
        var owner: SearchField
        weak var field: NSSearchField?
        var focusRequest: Int

        init(owner: SearchField) {
            self.owner = owner
            // Made to be focused: the request that made it is still unmet.
            focusRequest = owner.focusOnMake ? owner.model.searchFocusRequest - 1 : owner.model.searchFocusRequest
        }

        func controlTextDidEndEditing(_ note: Notification) {
            owner.endEditing()
        }

        func controlTextDidChange(_ note: Notification) {
            owner.model.query = field?.stringValue ?? ""
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.insertNewline(_:)):
                owner.toResults()
            case #selector(NSResponder.cancelOperation(_:)):
                field?.stringValue = ""
                owner.leave()
            default:
                return false
            }
            return true
        }
    }
}

/// What a row drag carries: task ids, as Doot's own type
/// (`dev.amree.doot.mac.tasks`, declared in Info.plist), so other apps never
/// receive UUIDs and text dragged in from elsewhere is no drop.
struct TaskDrag: Codable, Transferable {
    let ids: [UUID]

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .dootTasks)
    }
}

extension UTType {
    nonisolated static let dootTasks = UTType(exportedAs: "dev.amree.doot.mac.tasks")
}


/// A row's drag and drop (manual order, the sidebar): the drag with its
/// card picture, a drop on it reorders, and the line where it will land.
struct RowDrag: ViewModifier {
    let item: TodoItem
    let section: ListSection
    let model: ListModel
    @Binding var line: DropLine?
    let enabled: Bool
    @State private var height = Layout.row
    @State private var width: CGFloat = 0
    /// Where the pointer was in the row when the drag began.
    @State private var grabX: CGFloat = 0

    func body(content: Content) -> some View {
        if enabled {
            content
                .onGeometryChange(for: CGSize.self) { $0.size } action: { height = $0.height; width = $0.width }
                .onContinuousHover { phase in
                    if case .active(let point) = phase { grabX = point.x }
                }
                .onDrag {
                    let ids = model.state.dragged(item.id)
                    model.draggingIDs = ids
                    model.dropLine = nil
                    let provider = NSItemProvider()
                    provider.register(TaskDrag(ids: Array(ids)))
                    return provider
                } preview: {
                    // The first of the dragged rows as they show, and +N.
                    let ids = model.state.dragged(item.id)
                    let first = model.rows().first { ids.contains($0.id) } ?? item
                    // AppKit places the preview where the row was, keeping the
                    // grab offset, and centres a smaller picture inside the row's
                    // frame: so the card sits far from the pointer (user report
                    // 2026-12-15). A row-sized clear picture with the card where
                    // the pointer grabbed keeps the card under the pointer.
                    let x = min(max(0, grabX - 24), max(0, width - 280))
                    ZStack(alignment: .leading) {
                        Color.clear.frame(width: max(width, 1), height: height)
                        DragCard(status: first.status, title: first.title, count: ids.count)
                            .offset(x: x)
                    }
                }
                .onDrop(of: [.dootTasks], delegate: RowDropDelegate(id: item.id, section: section, model: model, height: height,
                                                                   line: $line))
                .overlay(alignment: line?.before == false ? .bottom : .top) {
                    if line?.id == item.id {
                        Rectangle().fill(Color.accentColor).frame(height: 2).allowsHitTesting(false)
                    }
                }
        } else {
            content
        }
    }
}

/// One row context-menu item: its title for these rows, the main menu's
/// chord (`ShortcutMap.menuKey`), and the main menu's action on the rows
/// it was opened on (made the selection first). Hidden where it does not
/// apply (RESEARCH Part 3).
struct ContextItem: View {
    let command: ShortcutMap.Command
    let ids: Set<UUID>
    let model: ListModel

    private func run(_ action: () -> Void) {
        model.selection = ids
        action()
    }

    var body: some View {
        let items = model.allItems().filter { ids.contains($0.id) }
        switch command {
        case .markTodo, .markInProgress, .toggleDone:
            let status: Status = command == .markTodo ? .todo : command == .markInProgress ? .inProgress : .done
            Toggle(isOn: Binding(get: { Set(items.map(\.status)) == [status] }, set: { _ in run { model.setStatus(status) } })) {
                Label(status.title, systemImage: status.symbol)
            }
            .menuKey(command)
        case .setDate:
            Button("Set Date…") { run { model.openDatePopover() } }.menuKey(command)
        case .dueTomorrow:
            Button("Due Tomorrow") { run { model.dueTomorrow() } }.menuKey(command)
        case .planToday:
            // Off on Done rows; "Unplan" where it would not leave Today.
            Button(model.planTitle(ids)) { run { model.togglePlanToday() } }
                .menuKey(command)
                .disabled(!model.canPlan(ids))
        case .editLink:
            // One saved row (a ⌘N card's draft has its link pill).
            if items.count == 1, let item = items.first, !(model.editingID == item.id && model.state.editor?.isNew == true) {
                Button(item.url == nil ? "Add Link…" : "Edit Link…") { run { model.openLinkPopover() } }.menuKey(command)
            }
        case .openLink:
            if items.contains(where: { $0.url != nil }) {
                Button("Open Link") { run { model.openLinks() } }.menuKey(command)
            }
        case .move:
            if let dest = model.moveDestination(ids) {
                Button("Move to \(dest.title)") { run { model.move() } }.menuKey(command)
            }
        case .delete:
            Button("Delete") { run { model.deleteSelection() } }.menuKey(command)
        case .recover:
            Button("Recover") { run { model.recover() } }.menuKey(command)
        case .deleteImmediately:
            Button("Delete Immediately…") { run { model.confirmDeleteImmediately() } }.menuKey(command)
        default:
            EmptyView()
        }
    }
}
