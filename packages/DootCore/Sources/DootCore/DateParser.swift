import AppKit

/// Natural-language dates (PLAN 6): "tomorrow", "fri", "next fri", "in 3 days",
/// "dec 24", "fri 3pm" (the time is dropped: deadlines are date only).
///
/// A small pre-pass handles what the system detector misses ("next week",
/// "next month", "weekend", a trailing "mon", "tue" or "wed"); the system's
/// data detectors do the rest. They are reached through `NSSpellChecker`
/// rather than `NSDataDetector`, because only the spell checker takes a
/// reference date (`NSTextCheckingReferenceDateKey`): `NSDataDetector`
/// always reads the real clock, so "tomorrow" could not be tested on a
/// pinned day (DECISIONS, M4). This is the one file in DootCore that
/// imports AppKit.
@MainActor
public enum DateParser {
    /// A date found in text: the day it means and the words that said it.
    public struct Match: Equatable, Sendable {
        public var day: CalendarDay
        /// The matched words as typed ("next fri").
        public var phrase: String
        /// Where they are, in UTF-16 offsets of the text.
        public var range: NSRange
    }

    /// Where the text comes from. A title (the capture panel) keeps words
    /// that are only probably dates; the date popover's field has no title
    /// to protect, so it reads everything the detector reads.
    public enum Mode: Sendable { case title, dateOnly }

    /// The last date phrase in `text` (PLAN 6: "use the last date match").
    /// A phrase overlapping a range in `ignoring` is skipped: one the user
    /// removed with ⌫, or text that came in by paste. Ranges, not words, so
    /// a removed "fri" stays removed as typing makes it "fri 3pm", and a
    /// removed "Friday" does not block a later "next friday".
    public static func parse(_ text: String, now: Date, calendar cal: Calendar, mode: Mode = .title,
                             ignoring: [NSRange] = []) -> Match? {
        all(text, now: now, calendar: cal, mode: mode)
            .filter { m in !ignoring.contains { NSIntersectionRange($0, m.range).length > 0 } }
            .max { $0.range.location < $1.range.location }
    }

    /// The one edit that turns `old` into `new`: where, how many UTF-16 units
    /// went, how many came. The common start and end are taken as untouched.
    public nonisolated static func edit(from old: String, to new: String) -> (location: Int, removed: Int, inserted: Int) {
        let a = old as NSString, b = new as NSString
        var start = 0, end = 0
        while start < min(a.length, b.length), a.character(at: start) == b.character(at: start) { start += 1 }
        while end < min(a.length, b.length) - start,
              a.character(at: a.length - 1 - end) == b.character(at: b.length - 1 - end) { end += 1 }
        return (start, a.length - end - start, b.length - end - start)
    }

    /// What a paste put in: the part of `after` that differs from `before`.
    public nonisolated static func pastedRange(before: String, after: String) -> NSRange {
        let e = edit(from: before, to: after)
        return NSRange(location: e.location, length: e.inserted)
    }

    /// Ignored ranges, moved through an edit of the text. Text typed before a
    /// range moves it; text typed after it (even right after) leaves it; an
    /// edit inside or across it stretches it over the edit.
    public nonisolated static func shift(_ ranges: [NSRange], from old: String, to new: String) -> [NSRange] {
        let e = edit(from: old, to: new)
        let delta = e.inserted - e.removed, editEnd = e.location + e.removed
        return ranges.compactMap { r in
            if e.location >= NSMaxRange(r) { return r }
            if editEnd <= r.location { return NSRange(location: r.location + delta, length: r.length) }
            let start = min(r.location, e.location), end = max(NSMaxRange(r), editEnd) + delta
            return end > start ? NSRange(location: start, length: end - start) : nil
        }
    }

    /// Every date phrase in `text`, detector matches first, then the
    /// pre-pass's where they do not overlap one. In a title, these are not
    /// dates (decided 2026-12-10, review M4): numbers with a slash, dash or
    /// dot ("24/7", "12/25", "1/2"); phrases that look back ("yesterday",
    /// "last tue"); a time on its own ("at 3pm", "9am"); a phrase followed
    /// by 's ("next week's sprint goals").
    public static func all(_ text: String, now: Date, calendar cal: Calendar, mode: Mode = .title) -> [Match] {
        let ns = text as NSString
        let whole = NSRange(location: 0, length: ns.length)
        guard whole.length > 0 else { return [] }
        let today = CalendarDay(now, calendar: cal)
        var found: [Match] = []
        // Words the detector read but a title keeps: nothing inside them is
        // read either ("last tue" does not leave a "tue").
        var kept: [NSRange] = []
        func add(_ range: NSRange, _ day: CalendarDay) {
            guard !(found.map(\.range) + kept).contains(where: { NSIntersectionRange($0, range).length > 0 }) else { return }
            guard mode == .dateOnly || isTitleDate(ns, range) else { return kept.append(range) }
            found.append(Match(day: day, phrase: ns.substring(with: range), range: range))
        }

        let results = NSSpellChecker.shared.check(
            text, range: whole, types: NSTextCheckingResult.CheckingType.date.rawValue,
            options: [.referenceDate: now, .referenceTimeZone: cal.timeZone],
            inSpellDocumentWithTag: 0, orthography: nil, wordCount: nil)
        for r in results where r.resultType == .date {
            guard let date = r.date else { continue }
            var range = r.range, d = CalendarDay(date, calendar: cal)
            // "1st of January next year", "dec 24 next year": the detector
            // stops before "next year"; take it in, as next year's date.
            let after = NSRange(location: NSMaxRange(range), length: ns.length - NSMaxRange(range))
            if let next = nextYear.firstMatch(in: text, range: after) {
                range.length += next.range.length
                d = CalendarDay(year: today.year + 1, month: d.month, day: d.day).valid(in: cal)
            } else {
                d = rollForward(d, phrase: ns.substring(with: range), today: today, calendar: cal)
            }
            add(range, d)
        }

        // "on the 3rd": the 3rd of this month, or of next month once past.
        // In a title only after "on" ("the 3rd attempt" stays a title).
        let ordinal = try! NSRegularExpression(
            pattern: mode == .title ? #"\bon (the (\d{1,2})(?:st|nd|rd|th))\b"# : #"\b(?:on )?(the (\d{1,2})(?:st|nd|rd|th))\b"#,
            options: .caseInsensitive)
        for m in ordinal.matches(in: text, range: whole) {
            guard let n = Int(ns.substring(with: m.range(at: 2))), (1...31).contains(n) else { continue }
            var month = (year: today.year, month: today.month)
            if n < today.day { month = month.month == 12 ? (month.year + 1, 1) : (month.year, month.month + 1) }
            add(m.range(at: 1), CalendarDay(year: month.year, month: month.month, day: n).valid(in: cal))
        }

        let start = cal.startOfDay(for: now)
        func day(_ d: Date) -> CalendarDay { CalendarDay(d, calendar: cal) }
        /// The next `weekday` (1 = Sunday) strictly after today, as the
        /// detector reads "thu" on a Thursday: a week on.
        func upcoming(_ weekday: Int, includingToday: Bool = false) -> Date {
            if includingToday, cal.component(.weekday, from: start) == weekday { return start }
            return cal.nextDate(after: start, matching: DateComponents(weekday: weekday), matchingPolicy: .nextTime)!
        }
        let saturday = upcoming(7, includingToday: true)
        let prePass: [(String, () -> Date)] = [
            (#"\bnext week\b"#, { ViewRules.period(.weekOfYear, offset: 1, now: now, calendar: cal).start }),
            (#"\bnext month\b"#, { ViewRules.period(.month, offset: 1, now: now, calendar: cal).start }),
            (#"\bnext weekend\b"#, { cal.date(byAdding: .day, value: 7, to: saturday)! }),
            (#"\b(this )?weekend\b"#, { saturday }),
        ] + (mode == .title ? [
            // The detector skips these abbreviations. In a title only as the
            // last word, so "wed photos" stays a title, and not "sat" or
            // "sun": "read sat report" must stay a title (PLAN 6).
            (#"\bmon\W*$"#, { upcoming(2) }),
            (#"\btues?\W*$"#, { upcoming(3) }),
            (#"\bwed\W*$"#, { upcoming(4) }),
        ] : [
            // The popover's field: anywhere, "sat" and "sun" too.
            (#"\bmon\b"#, { upcoming(2) }),
            (#"\btues?\b"#, { upcoming(3) }),
            (#"\bwed\b"#, { upcoming(4) }),
            (#"\bsat\b"#, { upcoming(7) }),
            (#"\bsun\b"#, { upcoming(1) }),
        ])
        for (pattern, date) in prePass {
            let re = try! NSRegularExpression(pattern: pattern, options: .caseInsensitive)
            for m in re.matches(in: text, range: whole) {
                // Trailing punctuation the `\W*$` took is not part of the phrase.
                var r = m.range
                while r.length > 0, let s = UnicodeScalar(ns.character(at: r.location + r.length - 1)),
                      !CharacterSet.alphanumerics.contains(s) { r.length -= 1 }
                add(r, day(date()))
            }
        }
        return found
    }

    /// " next year" right after a date phrase.
    nonisolated(unsafe) static let nextYear = try! NSRegularExpression(pattern: #"^\s+next year\b"#, options: .caseInsensitive)

    /// Whether a phrase in a title is read as a date (see `all`).
    static func isTitleDate(_ text: NSString, _ range: NSRange) -> Bool {
        let phrase = text.substring(with: range)
        func has(_ pattern: String, _ s: String = phrase) -> Bool {
            s.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
        }
        // A slash date with a four-digit year ("25/12/2026") is a date; the
        // short forms ("24/7", "12/25", "1/2") and other numbers are not.
        if has(#"^\d{1,2}/\d{1,2}/\d{4}$"#) { return true }
        if has(#"\d\s*[/.\-]\s*\d"#) || has(#"\b(yesterday|last|ago)\b"#) { return false }
        if has(#"['’]s$"#) || has(#"^['’]s\b"#, text.substring(from: NSMaxRange(range))) { return false }
        // A time on its own: nothing left once the times are taken out.
        let rest = phrase.replacingOccurrences(
            of: #"\b(at|noon|midnight)\b|\d{1,2}([:.]\d{2})?\s*(am|pm|a\.m\.|p\.m\.)?"#, with: "",
            options: [.regularExpression, .caseInsensitive])
        return rest.contains { $0.isLetter || $0.isNumber }
    }

    /// A month and day with no year that is already past ("dec 24" typed on
    /// 31 December) means next year's. A year typed, or a phrase that looks
    /// back ("yesterday", "last tue"), is left as it is.
    static func rollForward(_ day: CalendarDay, phrase: String, today: CalendarDay, calendar cal: Calendar) -> CalendarDay {
        guard day < today,
              phrase.range(of: #"\d{4}|\b(yesterday|last|ago)\b"#, options: [.regularExpression, .caseInsensitive]) == nil
        else { return day }
        return CalendarDay(year: day.year + 1, month: day.month, day: day.day).valid(in: cal)
    }

    /// The title a capture saves: `text` without the date phrase (and a "by",
    /// "on", "at" or "due" just before it), whitespace collapsed as `CaptureRules`
    /// does. If only the phrase was typed, the phrase stays as the title, so
    /// "tomorrow" alone does not save a blank task.
    public nonisolated static func title(_ text: String, removing match: Match?) -> String? {
        guard let match else { return CaptureRules.title(text) }
        let ns = text as NSString
        var before = ns.substring(to: match.range.location)
        if let r = before.range(of: #"\b(by|on|at|due)\s*$"#, options: [.regularExpression, .caseInsensitive]) {
            before.removeSubrange(r)
        }
        let after = ns.substring(from: NSMaxRange(match.range))
        return CaptureRules.title(before + " " + after) ?? CaptureRules.title(text)
    }

    /// The chip's text: "Fri 11 Dec". The year shows when the date is past or
    /// 11 months or more away, so "dec 9" rolled to next year says so.
    public nonisolated static func chipText(_ day: CalendarDay, now: Date, calendar cal: Calendar) -> String {
        let date = day.start(in: cal)
        let today = cal.startOfDay(for: now)
        let soon = date >= today && date < cal.date(byAdding: .month, value: 11, to: today)!
        return DateRules.format(date, soon ? "EEE d MMM" : "EEE d MMM yyyy", cal)
    }
}

extension CalendarDay {
    /// 29 February in a year without one becomes 28 February.
    func valid(in cal: Calendar) -> CalendarDay {
        var d = self
        while cal.date(from: DateComponents(year: d.year, month: d.month, day: d.day)).map({ CalendarDay($0, calendar: cal) }) != d {
            d = CalendarDay(year: d.year, month: d.month, day: d.day - 1)
        }
        return d
    }
}
