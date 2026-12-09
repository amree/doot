import AppKit
import DootCore
import SwiftUI

/// The date popover (PLAN 8.1, canvas "Date popover"): a field, five presets
/// and the system calendar, all reachable from the keyboard (RESEARCH Part 2,
/// 2). The field is focused on open. Typed text goes through the date parser
/// ("next fri" → Fri 18 Dec, shown on the right) and highlights the preset
/// with that date; text the parser cannot read falls back to the first
/// preset whose name starts with it ("tom" → Tomorrow, "no" → No date). `↓` and `↑` move
/// through the presets, `↓` past the last one moves into the calendar, Return
/// picks, Esc closes without a change.
struct DatePopover: View {
    let model: ListModel
    @State private var text = ""
    /// The highlighted preset, moved by the arrows or by typing.
    @State private var highlight: Int?
    /// The day the typed text means, when no preset has it.
    @State private var parsed: Date?
    /// The calendar's day: the task's due day, else today. Set here, before
    /// the view exists, so no change fires on open: opened by a click, the
    /// current event is still that click, and the click-picks rule below
    /// would set the date and close the popover (review M2, should-fix 2).
    @State private var day: Date
    @FocusState private var focus: Field?

    init(model: ListModel) {
        self.model = model
        let item = model.allItems().first { $0.id == model.datePopoverID }
        _day = State(initialValue: item.flatMap(model.due) ?? model.calendar.startOfDay(for: model.today))
    }

    enum Field { case text, calendar }

    /// Arrow keys move the AppKit picker's date without updating the binding
    /// (seen with drive on macOS 27), so read the focused picker.
    private var pickerDay: Date {
        (NSApp.keyWindow?.firstResponder as? NSDatePicker)?.dateValue ?? day
    }

    var body: some View {
        let presets = DateRules.presets(now: model.today, calendar: model.calendar)
        let cal = model.calendar
        VStack(alignment: .leading, spacing: 0) {
            TextField("Type a date", text: $text)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .text)
                .overlay(alignment: .trailing) {
                    if let date = highlight.map({ presets[$0].date }) ?? parsed {
                        Text(DateRules.format(date, "EEE d MMM", cal))
                            .font(.subheadline).foregroundStyle(Color.metadata)
                            .padding(.trailing, 8)
                    }
                }
                .onChange(of: text) { _, text in
                    let day = DateParser.parse(text, now: model.today, calendar: cal, mode: .dateOnly).map { $0.day.start(in: cal) }
                    highlight = day.map { d in presets.firstIndex { $0.date == d } } ?? DateRules.presetIndex(matching: text, in: presets)
                    parsed = highlight == nil ? day : nil
                }
                .onKeyPress(.downArrow) {
                    if let i = highlight, i == presets.count - 1 {
                        highlight = nil
                        focus = .calendar
                    } else {
                        highlight = highlight.map { $0 + 1 } ?? 0
                    }
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    highlight = highlight.map { max($0 - 1, 0) } ?? presets.count - 1
                    return .handled
                }
                .onSubmit {
                    if let i = highlight { model.pickDate(presets[i].date) }
                    else if let parsed { model.pickDate(parsed) }
                    else { NSSound.beep() }
                }
                .padding(10)

            ForEach(presets.indices, id: \.self) { i in
                let on = highlight == i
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
                .onTapGesture { model.pickDate(presets[i].date) }
                .padding(.horizontal, 4)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { model.pickDate(presets[i].date) }
            }

            Divider().padding(.vertical, 6).padding(.horizontal, 10)

            // The system calendar. Arrows move the day; Return or a click picks it.
            DatePicker("Date", selection: $day, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .environment(\.calendar, cal)
                .focused($focus, equals: .calendar)
                .onKeyPress(.return) {
                    model.pickDate(pickerDay)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    // ↑ from the calendar's first week goes back to the presets.
                    guard cal.component(.weekOfMonth, from: pickerDay) == 1 else { return .ignored }
                    focus = .text
                    highlight = presets.count - 1
                    return .handled
                }
                .onChange(of: day) { old, new in
                    // A click on a day of the shown month picks at once. Arrow
                    // keys only move, and so does a click that changes the
                    // month (the month arrows, a grey day), so the popover
                    // stays open to pick in the new month.
                    if let e = NSApp.currentEvent, e.type == .leftMouseUp || e.type == .leftMouseDown,
                       cal.isDate(old, equalTo: new, toGranularity: .month) {
                        model.pickDate(new)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
        }
        .frame(width: 260)
        .onExitCommand { model.datePopoverID = nil }
        // Focus set as the popover appears is often dropped; set it once on screen.
        .task {
            await Task.yield()
            focus = .text
        }
    }
}
