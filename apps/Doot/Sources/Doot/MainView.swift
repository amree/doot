import DootCore
import SwiftData
import SwiftUI

struct MainView: View {
    @Bindable var model: ListModel
    @Query private var items: [TodoItem]
    @Environment(\.undoManager) private var undoManager
    @FocusState private var focus: Focus?

    enum Focus: Hashable { case sidebar, list, title(UUID) }

    private var menuState: MenuState { model.menuState }

    var body: some View {
        let sections = model.sections(from: items)
        let rows = sections.flatMap(\.items)
        NavigationSplitView {
            Sidebar(model: model, items: items, focus: $focus)
                .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            TaskList(model: model, sections: sections, focus: $focus)
                .navigationTitle(model.view.title)
                .navigationSubtitle(ViewRules.subtitle(
                    model.view, doneCount: items.filter { $0.status == .done }.count,
                    now: model.today, calendar: model.calendar))
                .toolbar {
                    ToolbarItem {
                        Button("New Task", systemImage: "plus") { model.newTask() }
                            .help("New task (⌘N)")
                    }
                }
        }
        .frame(minWidth: 640, minHeight: 400)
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
        // ⌘1–⌘4, ⌘} and ⌘{ put focus in the list (RESEARCH Part 2, 2). A
        // change made in the sidebar (arrows, a click) leaves focus there, so
        // ↑ ↓ keep moving through the views; → or Return enters the list.
        .onChange(of: model.view) { if focus != .sidebar { focus = .list } }
        .onChange(of: model.listFocusRequest) { focus = .list }
        // The popover closing gives focus back to the card's title or the list.
        // A new task's card takes its field back itself (NewTaskCard).
        .onChange(of: model.datePopoverID) { old, new in
            guard old != nil, new == nil else { return }
            if model.state.editor?.isNew == true { focus = nil } else { focus = model.editingID.map(Focus.title) ?? .list }
        }
        // Clicking away from the title keeps what was typed. Only for the row
        // that lost focus: ⌘N moves focus to a new row that must stay open.
        // The date popover takes focus from an open card without closing it.
        // A status or date change can move the open card to another section;
        // its field is rebuilt and takes focus again, so wait a moment and
        // close only if focus did not come back.
        .onChange(of: focus) { old, new in
            guard case .title(let id) = old, new != old else { return }
            Task {
                if new == nil { try? await Task.sleep(for: .milliseconds(150)) }
                if focus != .title(id), model.editingID == id, model.datePopoverID == nil { model.closeEditor() }
            }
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
    /// Space above a section header, and between it and its first row.
    static let aboveHeader: CGFloat = 20
    static let belowHeader: CGFloat = 6
    /// Added to the list's own 10 pt row inset, so the selection starts 20
    /// pt from the edges, under the title.
    static let listInset: CGFloat = 10
    /// Extra room under the title and subtitle.
    static let listTop: CGFloat = 6
}

/// Inbox | Today, Upcoming | Done: three groups separated by space, with
/// counts (canvas, "Proposal (Q19)" frames). Done has no count.
struct Sidebar: View {
    let model: ListModel
    let items: [TodoItem]
    var focus: FocusState<MainView.Focus?>.Binding

    var body: some View {
        let selection = Binding<ViewKind?>(get: { model.view }, set: { if let v = $0 { model.show(v) } })
        List(selection: selection) {
            Section { row(.inbox) }
            Section { row(.today); row(.upcoming) }
            Section { row(.done) }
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
            .badge(count ?? 0)
            .tag(kind)
            .accessibilityLabel(count.map { "\(kind.title), \($0) tasks" } ?? kind.title)
    }
}

extension ViewKind {
    var symbol: String {
        switch self {
        case .inbox: "tray"
        case .today: "sun.max"
        case .upcoming: "calendar"
        case .done: "checkmark.circle"
        }
    }
}

struct TaskList: View {
    @Bindable var model: ListModel
    let sections: [(section: ListSection, items: [TodoItem])]
    var focus: FocusState<MainView.Focus?>.Binding

    /// 32 pt rows with no padding above or below (PLAN 8.5).
    private let rowInsets = EdgeInsets(top: 0, leading: 2, bottom: 0, trailing: 8)

    var body: some View {
        let rows = sections.flatMap(\.items)
        // The open card is drawn without the selection highlight, so it reads
        // as a card; it stays selected in the model underneath.
        let selection = Binding(get: { model.editingID == nil ? model.selection : [] }, set: { model.selection = $0 })
        let dimmed = model.editingID != nil
        ScrollViewReader { proxy in
            List(selection: selection) {
                ForEach(sections, id: \.section.kind) { section, items in
                    if section.kind != .plain {
                        // No tag: not selectable, so arrows skip it.
                        SectionHeader(kind: section.kind, items: items, model: model)
                            .opacity(dimmed ? 0.4 : 1)
                            .listRowSeparator(.hidden)
                            .listRowInsets(rowInsets)
                    }
                    ForEach(items) { item in
                        TaskRow(item: item, section: section.kind, model: model, focus: focus)
                            .opacity(dimmed && model.editingID != item.id ? 0.4 : 1)
                            .tag(item.id)
                    }
                    .listRowSeparator(.hidden)
                    .listRowInsets(rowInsets)
                }
                if !rows.isEmpty, model.view != .done {
                    Button { model.newTask() } label: {
                        // Not tertiary: tertiary is under 4.5:1 (review M1).
                        Label("New task", systemImage: "plus").foregroundStyle(Color.metadata)
                    }
                    .buttonStyle(.plain)
                    .frame(height: Layout.row)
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
                let statuses = Set(model.allItems().filter { ids.contains($0.id) }.map(\.status))
                // Todo, In progress, Done with a check on the current one (PLAN 8.2).
                ForEach(Status.allCases, id: \.self) { status in
                    Toggle(isOn: Binding(get: { statuses == [status] }, set: { _ in model.setStatus(status, ids) })) {
                        Label(status.title, systemImage: status.symbol)
                    }
                }
                Divider()
                Button("Set Date…") { model.openDatePopover(ids.count == 1 ? ids.first : nil) }
                // Only when there is a link (RESEARCH Part 3: hide what does not apply).
                let links = model.allItems().filter { ids.contains($0.id) }.compactMap(\.url)
                if !links.isEmpty {
                    Button("Open Link") { Links.open(links) }
                }
                Divider()
                Button("Delete") {
                    model.selection = ids
                    model.deleteSelection()
                }
            } primaryAction: { ids in
                // Return and double-click open the row as a card.
                if ids.count == 1 { model.openTask(ids.first) }
            }
            // Bare keys: list only, never while a card or the popover is open,
            // never with a modifier other than Shift (RESEARCH Part 2, 3).
            // ← goes to the sidebar (RESEARCH Part 2, 2).
            .onKeyPress(.leftArrow) {
                guard ListKeys.leftGoesToSidebar(editing: model.editingID != nil, popover: model.datePopoverID != nil)
                else { return .ignored }
                focus.wrappedValue = .sidebar
                return .handled
            }
            .onKeyPress(keys: Set(ListKeys.keys.map { KeyEquivalent($0) })) { press in
                guard let command = ListKeys.command(press.key.character, shiftOnly: press.modifiers.subtracting(.shift).isEmpty,
                                                     editing: model.editingID != nil, popover: model.datePopoverID != nil)
                else { return .ignored }
                switch command {
                case .toggleDone: model.toggleDone()
                case .down: model.moveSelection(by: 1)
                case .up: model.moveSelection(by: -1)
                case .toggleInProgress: model.toggleInProgress()
                case .dueToday: model.dueToday()
                case .datePopover: model.openDatePopover()
                case .openLink: model.openLinks()
                }
                return .handled
            }
            // ⌫ reaches the list as deleteBackward, not as a key press.
            .onDeleteCommand { model.deleteSelection() }
            .overlay {
                // The List stays in the hierarchy so focus has somewhere to rest.
                if rows.isEmpty { EmptyState(model: model) }
            }
            // List is lazy: a row off screen is never built, so the new row's
            // field would never take focus. Scroll to the open row, and to a
            // single selected row so J and K keep it in view (RESEARCH Part 2, 7).
            .onChange(of: model.editingID) { if let id = $1 { proxy.scrollTo(id) } }
            // The popover hangs from a row, which must be built to show it.
            .onChange(of: model.datePopoverID) { if let id = $1 { proxy.scrollTo(id) } }
            .onChange(of: model.selection) { if $1.count == 1, let id = $1.first { proxy.scrollTo(id) } }
        }
    }
}

/// "In progress", "Overdue" with Reschedule, "Today", an Upcoming range with
/// its dates in grey ("Next Week  14 – 20 Dec"), or a Done day: a 17 pt day
/// number and the weekday. Then a hairline to the right edge (PLAN 9.1).
struct SectionHeader: View {
    let kind: ListSection.Kind
    let items: [TodoItem]
    let model: ListModel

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
            }
            Rectangle().fill(.separator).frame(height: 1).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
            if kind == .overdue, model.view == .today, late {
                Button("Reschedule") { model.rescheduleOverdue() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                    .help("Move every overdue task to today (⇧⌘R)")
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
        default: "Today"
        }
    }
}

struct TaskRow: View {
    let item: TodoItem
    let section: ListSection.Kind
    @Bindable var model: ListModel
    var focus: FocusState<MainView.Focus?>.Binding
    @State private var titleSelection: TextSelection?
    /// The title's selection when the main window last lost the keys.
    @State private var savedRange: NSRange?

    private func mainWindow(_ note: Notification) -> NSWindow? {
        (note.object as? NSWindow).flatMap { $0.identifier?.rawValue.hasPrefix("main") == true ? $0 : nil }
    }

    private var isOpen: Bool { model.editingID == item.id }

    var body: some View {
        Group {
            if isOpen, let draft = model.state.editor?.draft {
                NewTaskCard(item: item, draft: draft, model: model, glyph: glyph, popoverAnchor: popoverAnchor)
            } else if isOpen { card } else { row }
        }
        .modifier(RowAccessibility(item: item, model: model, isOpen: isOpen, due: dueText?.text))
    }

    private var dueText: (text: String, overdue: Bool)? {
        DateRules.rowDueText(model.due(item), status: item.status, section: section, view: model.view, now: model.today,
                             calendar: model.calendar, kept: model.state.isKeptInPlace(item.id))
    }

    private var glyph: some View {
        Button { model.toggleDone([item.id]) } label: {
            StatusGlyph(status: item.status)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -2)
        .help(item.status == .done ? "Mark as todo (Space)" : "Mark as done (Space)")
        .accessibilityHidden(true)
    }

    /// A closed row: glyph, title, then the host and due text on the right.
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
            Text(item.title)
                .strikethrough(done)
                .foregroundStyle(dim && !selected ? AnyShapeStyle(Color.metadata) : AnyShapeStyle(.primary))
                .lineLimit(1)
            Spacer(minLength: 8)
            if let url = item.url, let host = LinkRules.hostLabel(url) {
                Button { model.openLinks(item.id) } label: {
                    Label(host, systemImage: "link").labelStyle(.titleAndIcon).imageScale(.small)
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(grey)
                .help("Open link (⌘O)")
            }
            if let due = dueText {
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
                .help("Set date (⇧⌘D)")
            }
        }
        .frame(height: Layout.row)
        // The popover hangs from the right end of the row (canvas, Date popover).
        .overlay(alignment: .trailing) { popoverAnchor }
    }

    /// The open card (PLAN 8.2, canvas "Task open as a card"): the title field,
    /// then chips for status, date and link, and the ⌘↩ hint.
    private var card: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                glyph
                TextField("New task", text: $model.draft, selection: $titleSelection)
                    .textFieldStyle(.plain)
                    .focused(focus, equals: .title(item.id))
                    .onSubmit { model.closeEditor() }
                    .onExitCommand { model.cancelEditor() }
                    // Focus set in the same update that inserts the field is
                    // often dropped; set it once it is on screen, then put the
                    // cursor at the end instead of selecting the title.
                    .task {
                        focus.wrappedValue = .title(item.id)
                        await Task.yield()
                        titleSelection = TextSelection(insertionPoint: model.draft.endIndex)
                    }
                    // Back from the capture panel (or another app) the field
                    // came back with the cursor at the start, and typing went
                    // in front of the title (capture-over-card.drive). Keep the
                    // cursor where it was when the window lost the keys.
                    .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { note in
                        guard let window = mainWindow(note) else { return }
                        savedRange = (window.firstResponder as? NSTextView)?.selectedRange()
                    }
                    .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
                        guard let window = mainWindow(note) else { return }
                        let range = savedRange
                        DispatchQueue.main.async {
                            guard let editor = window.firstResponder as? NSTextView else { return }
                            let length = (editor.string as NSString).length
                            let r = range.map { NSRange(location: min($0.location, length), length: min($0.length, length - min($0.location, length))) }
                            editor.setSelectedRange(r ?? NSRange(location: length, length: 0))
                        }
                    }
            }
            .frame(height: 22)
            HStack(spacing: 8) {
                Menu {
                    ForEach(Status.allCases, id: \.self) { status in
                        Button(status.title, systemImage: status.symbol) { model.setStatus(status, [item.id]) }
                    }
                } label: {
                    Chip(text: item.status.title, symbol: item.status.symbol)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Status (⌘K, ⇧⌘K, ⌥⌘K)")
                Button { model.openDatePopover(item.id) } label: {
                    Chip(text: model.due(item).map { DateRules.relative($0, now: model.today, calendar: model.calendar) } ?? "No date",
                         symbol: "calendar")
                }
                .buttonStyle(.plain)
                .help("Set date (⇧⌘D)")
                .popover(isPresented: popoverBinding, arrowEdge: .bottom) { DatePopover(model: model) }
                if let url = item.url, let label = ListRules.linkChipLabel(url) {
                    Button { model.openLinks(item.id) } label: { Chip(text: label, symbol: "link") }
                        .buttonStyle(.plain)
                        .help("Open link (⌘O)")
                }
                Spacer()
                Text("⌘↩")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.metadata)
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.separator))
                    .help("Close (⌘↩ or Esc)")
            }
            .padding(.leading, 28)
        }
        .padding(.vertical, 8)
        .background {
            // 12 pt wider than the list on each side, radius 10 (canvas).
            // The shadow is kept small: the list clips each row, and a
            // larger one showed as a grey band cut off at the row's top.
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.card)
                .shadow(color: .black.opacity(0.14), radius: 5, y: 3)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator.opacity(0.6)))
                .padding(.horizontal, -12)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
    }

    private var popoverBinding: Binding<Bool> {
        Binding(get: { model.datePopoverID == item.id }, set: { if !$0, model.datePopoverID == item.id { model.datePopoverID = nil } })
    }

    private var popoverAnchor: some View {
        Color.clear.frame(width: 40, height: Layout.row)
            .popover(isPresented: popoverBinding, arrowEdge: .bottom) { DatePopover(model: model) }
    }
}

/// The card of a task made by ⌘N (user decision: inline, in the list): the
/// capture panel's own title field, chips row and key hints, drawn on the
/// card where the task will land. Return saves (a typed date wins over the
/// view's), ⇧Return saves and adds another, Esc discards.
struct NewTaskCard<Glyph: View, Anchor: View>: View {
    let item: TodoItem
    let draft: CaptureDraft
    let model: ListModel
    let glyph: Glyph
    let popoverAnchor: Anchor
    @State private var field = FieldRef()

    /// The field, to focus it and to tell whether it still has the keys.
    final class FieldRef {
        weak var field: NSTextField?

        var isEditing: Bool { field?.currentEditor() != nil }

        /// Focus once the field is in the window (the row may be built a
        /// moment later, after the list scrolls to it), cursor at the end.
        func focus(tries: Int = 20) {
            guard let field, let window = field.window else {
                if tries > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.focus(tries: tries - 1) } }
                return
            }
            window.makeFirstResponder(field)
            let end = (field.stringValue as NSString).length
            (field.currentEditor() as? NSTextView)?.setSelectedRange(NSRange(location: end, length: 0))
        }
    }

    var body: some View {
        let id = item.id
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                glyph
                DraftField(draft: draft, font: .preferredFont(forTextStyle: .body), actions: DraftFieldActions(
                    text: { model.draft = $0 },
                    paste: { model.pasteIntoDraft(before: $0, after: $1, clipboardTitle: $2) },
                    submit: { shift in shift ? model.addAnother() : model.closeEditor() },
                    cancel: { model.cancelEditor() },
                    removeChip: { model.removeDraftChip() },
                    endEditing: {
                        // Clicking away keeps what was typed; the date popover
                        // takes the keys without closing the card.
                        Task {
                            try? await Task.sleep(for: .milliseconds(150))
                            if model.editingID == id, model.datePopoverID == nil, !field.isEditing { model.closeEditor() }
                        }
                    }),
                    made: { f in
                        field.field = f
                        field.focus()
                    })
            }
            .frame(height: 22)
            DraftChips(draft: draft, removeDate: { model.removeDraftDate() }, removeLink: { model.removeDraftLink() })
                .frame(height: 22)
                .padding(.leading, 28)
            DraftHints(draft: draft, dismissAdded: { model.dismissAdded() })
                .padding(.leading, 28)
        }
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.card)
                .shadow(color: .black.opacity(0.14), radius: 5, y: 3)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator.opacity(0.6)))
                .padding(.horizontal, -12)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .overlay(alignment: .topTrailing) { popoverAnchor }
        .onChange(of: model.datePopoverID) { if $1 == nil { field.focus() } }
    }
}

/// A chip on the open card: fill, 12 pt medium text (PLAN 9.1).
struct Chip: View {
    let text: String
    let symbol: String

    var body: some View {
        Label(text, systemImage: symbol)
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
        let (title, symbol, line): (String, String, String) = switch model.view {
        case .inbox: ("Inbox is empty", "tray", "Tasks without a date land here.")
        case .today: ("Nothing due today", "sun.max", "Press ⌘N to add a task for today.")
        case .done: ("Nothing done yet", "checkmark.circle", "Completed tasks are listed here.")
        case .upcoming: ("Nothing upcoming", "calendar", "Tasks due from tomorrow on show here. Press ⌘N to add one for tomorrow.")
        }
        ContentUnavailableView {
            Label(title, systemImage: symbol)
        } description: {
            Text(line)
        } actions: {
            if model.view != .done {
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

    func body(content: Content) -> some View {
        if isOpen {
            content
        } else {
            let done = item.status == .done
            content
                .accessibilityElement(children: .combine)
                .accessibilityLabel(RowLabel.text(title: item.title, status: item.status, due: due, hasLink: item.url != nil))
                .accessibilityAction(named: done ? "Mark as todo" : "Mark as done") { model.toggleDone([item.id]) }
                .accessibilityAction(named: "Mark in progress") { model.toggleInProgress([item.id]) }
                .accessibilityAction(named: "Set date") { model.openDatePopover(item.id) }
                .accessibilityAction(named: "Delete") {
                    model.selection = [item.id]
                    model.deleteSelection()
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

    var body: some View {
        switch status {
        case .todo:
            Image(systemName: "circle").foregroundStyle(.tertiary)
        case .inProgress:
            Image(systemName: "circle.lefthalf.filled").foregroundStyle(.orange)
        case .done:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .green)
        }
    }
}

extension Color {
    /// Grey for host labels, Done titles and "+ New task": PLAN 9.1's
    /// secondary (#5C5C61 light, #AEAEB2 dark, 6.5:1 and 8.6:1). The system's
    /// secondaryLabelColor measured 3.9:1 on white, under the 4.5:1 text
    /// minimum. With Increase Contrast it becomes the label colour.
    static let metadata = Color(nsColor: NSColor(name: "metadata") { appearance in
        if NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast { return .labelColor }
        let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return dark ? NSColor(srgbRed: 0xAE / 255, green: 0xAE / 255, blue: 0xB2 / 255, alpha: 1)
            : NSColor(srgbRed: 0x5C / 255, green: 0x5C / 255, blue: 0x61 / 255, alpha: 1)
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
