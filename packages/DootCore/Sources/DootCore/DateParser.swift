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

    /// The last date phrase in `text` (PLAN 6: "use the last date match").
    /// Phrases in `ignoring` (lowercased) are skipped: ones the user removed
    /// with ⌫, or that came in by paste. So is a phrase that contains one or
    /// is part of one, so "fri" removed stays removed when typing on makes
    /// it "fri 3pm".
    public static func parse(_ text: String, now: Date, calendar cal: Calendar, ignoring: Set<String> = []) -> Match? {
        all(text, now: now, calendar: cal)
            .filter { m in
                let p = m.phrase.lowercased()
                return !ignoring.contains { p.contains($0) || $0.contains(p) }
            }
            .max { $0.range.location < $1.range.location }
    }

    /// The phrases (lowercased) in the part of `after` that a paste put in:
    /// what differs from `before`. PLAN 6: pasted text is never read for dates.
    public static func pastedPhrases(before: String, after: String, now: Date, calendar cal: Calendar) -> Set<String> {
        let a = after as NSString, b = before as NSString
        var start = 0, end = 0
        while start < min(a.length, b.length), a.character(at: start) == b.character(at: start) { start += 1 }
        while end < min(a.length, b.length) - start,
              a.character(at: a.length - 1 - end) == b.character(at: b.length - 1 - end) { end += 1 }
        let inserted = NSRange(location: start, length: a.length - end - start)
        return Set(all(after, now: now, calendar: cal)
            .filter { NSIntersectionRange($0.range, inserted).length > 0 }
            .map { $0.phrase.lowercased() })
    }

    /// Every date phrase in `text`, detector matches first, then the
    /// pre-pass's where they do not overlap one.
    public static func all(_ text: String, now: Date, calendar cal: Calendar) -> [Match] {
        let ns = text as NSString
        let whole = NSRange(location: 0, length: ns.length)
        guard whole.length > 0 else { return [] }
        let today = CalendarDay(now, calendar: cal)
        var found: [Match] = []
        func add(_ range: NSRange, _ day: CalendarDay) {
            guard !found.contains(where: { NSIntersectionRange($0.range, range).length > 0 }) else { return }
            found.append(Match(day: day, phrase: ns.substring(with: range), range: range))
        }

        let results = NSSpellChecker.shared.check(
            text, range: whole, types: NSTextCheckingResult.CheckingType.date.rawValue,
            options: [.referenceDate: now, .referenceTimeZone: cal.timeZone],
            inSpellDocumentWithTag: 0, orthography: nil, wordCount: nil)
        for r in results where r.resultType == .date {
            guard let date = r.date else { continue }
            add(r.range, rollForward(CalendarDay(date, calendar: cal), phrase: ns.substring(with: r.range), today: today, calendar: cal))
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
            (#"\bnext week\b"#, { ViewRules.interval(.nextWeek, now: now, calendar: cal)!.start }),
            (#"\bnext month\b"#, { ViewRules.interval(.nextMonth, now: now, calendar: cal)!.start }),
            (#"\bnext weekend\b"#, { cal.date(byAdding: .day, value: 7, to: saturday)! }),
            (#"\b(this )?weekend\b"#, { saturday }),
            // The detector skips these abbreviations. Only as the last word,
            // so a title like "wed photos" stays a title. Not "sat" or "sun":
            // "read sat report" must stay a title (PLAN 6).
            (#"\bmon\W*$"#, { upcoming(2) }),
            (#"\btues?\W*$"#, { upcoming(3) }),
            (#"\bwed\W*$"#, { upcoming(4) }),
        ]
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
