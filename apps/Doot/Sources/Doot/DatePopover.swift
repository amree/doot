import AppKit
import DootCore
import SwiftUI

/// The date popover (PLAN 8.1, canvas "Date popover"): a field, five presets
/// and the system calendar, all reachable from the keyboard (RESEARCH Part 2,
/// 2). The field is focused on open. What typing and the arrows pick is
/// `DatePopoverState`'s; this view keeps focus and the calendar. Esc closes
/// without a change.
struct DatePopover: View {
    let calendar: Calendar
    let pick: (Date?) -> Void
    let close: () -> Void
    /// Plan for Today (⌘T), a toggle, where the owner offers it (the window's
    /// tasks; not the capture panel's draft in 1.1).
    var plan: (() -> Void)?
    var planned = false
    @State private var text = ""
    @State private var state: DatePopoverState
    /// The calendar's day: the task's due day, else today. Set here, before
    /// the view exists, so no change fires on open: opened by a click, the
    /// current event is still that click, and the click-picks rule below
    /// would set the date and close the popover (review M2, should-fix 2).
    @State private var day: Date
    @FocusState private var focus: Field?

    /// The window's: the open card or the selection.
    init(model: ListModel) {
        let item = model.allItems().first { $0.id == model.datePopoverID }
        let due = model.state.editor?.draft.flatMap { d in d.pillDue.map { $0.start(in: model.calendar) } } ?? item.flatMap(model.due)
        self.init(due: due, today: model.today, calendar: model.calendar, pick: { model.pickDate($0) },
                  close: { model.datePopoverID = nil })
        // The window's tasks, a ⌘N card's draft too (its plan).
        plan = { model.togglePlanToday() }
        planned = model.menuState.planned
    }

    /// Any owner: the capture panel's draft too.
    init(due: Date?, today: Date, calendar: Calendar, pick: @escaping (Date?) -> Void, close: @escaping () -> Void) {
        (self.calendar, self.pick, self.close) = (calendar, pick, close)
        _day = State(initialValue: DatePopoverState.initialDay(due: due, today: today, calendar: calendar))
        _state = State(initialValue: DatePopoverState(today: today, calendar: calendar))
    }

    enum Field { case text, calendar }

    /// Arrow keys move the AppKit picker's date without updating the binding
    /// (seen with drive on macOS 27), so read the focused picker.
    private var pickerDay: Date {
        (NSApp.keyWindow?.firstResponder as? NSDatePicker)?.dateValue ?? day
    }

    var body: some View {
        let presets = state.presets
        let cal = calendar
        VStack(alignment: .leading, spacing: 0) {
            TextField("Type a date", text: $text)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .text)
                .overlay(alignment: .trailing) {
                    if let date = state.shown {
                        Text(DateRules.format(date, "EEE d MMM", cal))
                            .font(.subheadline).foregroundStyle(Color.metadata)
                            .padding(.trailing, 8)
                    }
                }
                .onChange(of: text) { state.type($1) }
                .onKeyPress(.downArrow) {
                    if state.down() { focus = .calendar }
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    state.up()
                    return .handled
                }
                .onSubmit {
                    switch state.submit() {
                    case .date(let date): pick(date)
                    case .beep: NSSound.beep()
                    }
                }
                .padding(10)

            ForEach(presets.indices, id: \.self) { i in
                let on = state.highlight == i
                HStack {
                    Text(presets[i].name)
                    Spacer()
                    Text(presets[i].hint).foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(Color.metadata))
                }
                .foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 6).fill(on ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear)))
                .contentShape(Rectangle())
                .onTapGesture { pick(presets[i].date) }
                .padding(.horizontal, 4)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { pick(presets[i].date) }
            }

            // The plan, beside the deadline (one deadline, one plan; DECISIONS 2026-12-15).
            if let plan {
                Button(action: plan) {
                    HStack {
                        Label(planned ? "Remove from Today" : "Plan for Today", systemImage: planned ? "sun.max.fill" : "sun.max")
                        Spacer()
                        KeyHint(keys: ["⌘T"])
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 14)
                .frame(height: 28)
                .accessibilityLabel(planned ? "Remove from Today" : "Plan for Today")
            }

            Divider().padding(.vertical, 6).padding(.horizontal, 10)

            // The system calendar. Arrows move the day; Return or a click picks it.
            DatePicker("Date", selection: $day, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .environment(\.calendar, cal)
                .focused($focus, equals: .calendar)
                .onKeyPress(.return) {
                    pick(pickerDay)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    // ↑ from the calendar's first week goes back to the presets.
                    guard DatePopoverState.upLeavesCalendar(day: pickerDay, calendar: cal) else { return .ignored }
                    focus = .text
                    state.backFromCalendar()
                    return .handled
                }
                .onChange(of: day) { old, new in
                    // A click on a day of the shown month picks at once; arrows only move.
                    let type = NSApp.currentEvent?.type
                    if DatePopoverState.clickPicks(old: old, new: new, isClick: type == .leftMouseUp || type == .leftMouseDown,
                                                   calendar: cal) {
                        pick(new)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            // The popover's keys (user request 2026-12-15).
            HStack(spacing: 12) {
                KeyHint(keys: ["↩"], label: "Set")
                KeyHint(keys: ["↓", "↑"], label: "Presets")
                KeyHint(keys: ["Esc"], label: "Close")
            }
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
        .frame(width: 260)
        .onExitCommand { close() }
        // ⌘T here too: the Task menu is off while the popover has the keys.
        .onKeyPress(characters: ["t"]) { press in
            guard let plan, press.modifiers == .command else { return .ignored }
            plan()
            return .handled
        }
        // Focus set as the popover appears is often dropped; set it once on screen.
        .task {
            await Task.yield()
            focus = .text
        }
    }
}
