import Foundation

/// A concrete, dated instance of a weekly class slot.
struct ClassOccurrence: Identifiable, Hashable {
    let slot: ClassSlot
    let subject: Subject
    let start: Date
    let end: Date

    var id: String { "\(slot.id.uuidString)-\(Int(start.timeIntervalSince1970))" }
    var name: String { subject.name }
    var room: String { slot.room }

    func isLive(at now: Date) -> Bool { start <= now && now < end }

    func progress(at now: Date) -> Double {
        let total = end.timeIntervalSince(start)
        guard total > 0 else { return 0 }
        return min(1, max(0, now.timeIntervalSince(start) / total))
    }
}

extension Timetable {
    /// All classes on the calendar day containing `day`, sorted by start time.
    func occurrences(on day: Date, calendar: Calendar = .current) -> [ClassOccurrence] {
        let weekday = Weekday.iso(of: day, calendar: calendar)
        return slots
            .filter { $0.weekday == weekday && $0.end > $0.start }
            .compactMap { slot -> ClassOccurrence? in
                guard let subject = subject(slot.subjectID) else { return nil }
                return ClassOccurrence(
                    slot: slot,
                    subject: subject,
                    start: Minutes.date(slot.start, on: day, calendar: calendar),
                    end: Minutes.date(slot.end, on: day, calendar: calendar)
                )
            }
            .sorted { ($0.start, $0.end) < ($1.start, $1.end) }
    }

    /// Classes from the start of `date`'s day through the following `days` days.
    func occurrences(from date: Date, days: Int, calendar: Calendar = .current) -> [ClassOccurrence] {
        let first = calendar.startOfDay(for: date)
        return (0..<days).flatMap { offset -> [ClassOccurrence] in
            guard let day = calendar.date(byAdding: .day, value: offset, to: first) else { return [] }
            return occurrences(on: day, calendar: calendar)
        }
    }

    func current(at now: Date) -> ClassOccurrence? {
        occurrences(on: now).first { $0.isLive(at: now) }
    }

    /// The span of the week's classes, in minutes, rounded to whole hours (the Week widget's rows).
    var weekMinuteRange: ClosedRange<Int> {
        let lo = ((slots.map(\.start).min() ?? 8 * 60) / 60) * 60
        let hi = Int((Double(slots.map(\.end).max() ?? 17 * 60) / 60).rounded(.up)) * 60
        return lo...max(lo + 60, hi)
    }

    /// Whether the widgets show anything that changes minute by minute at `date`: a class in
    /// progress, a countdown to a class later that day ("in 25 min"), or the Week widget's
    /// "now" line during school hours. The rest of the time they only change when a class
    /// starts or ends, or at midnight, so they needn't be redrawn every minute.
    func changesEveryMinute(at date: Date, calendar: Calendar = .current) -> Bool {
        // The line moves every minute of school hours, and goes away the minute after.
        let hours = weekMinuteRange
        if visibleWeekdays.contains(Weekday.iso(of: date, calendar: calendar)),
           (hours.lowerBound...hours.upperBound + 1).contains(Minutes.of(date, calendar: calendar)) {
            return true
        }
        return occurrences(on: date, calendar: calendar).contains { occ in
            occ.start.addingTimeInterval(-4 * 3600) <= date && date < occ.end
        }
    }

    /// Classes that start after `now`, looking up to eight days ahead.
    func upcoming(after now: Date, limit: Int = 10) -> [ClassOccurrence] {
        Array(occurrences(from: now, days: 8).filter { $0.start > now }.prefix(limit))
    }
}

/// A snapshot of "where am I in my day" used by every widget.
struct DayAgenda {
    let now: Date
    let today: [ClassOccurrence]
    let current: ClassOccurrence?
    let upcoming: [ClassOccurrence]

    init(timetable: Timetable, now: Date) {
        self.now = now
        today = timetable.occurrences(on: now)
        current = today.first { $0.isLive(at: now) }
        upcoming = timetable.upcoming(after: now, limit: 8)
    }

    var next: ClassOccurrence? { upcoming.first }
    var remainingToday: [ClassOccurrence] { today.filter { $0.end > now } }
    var isDoneForToday: Bool { remainingToday.isEmpty }

    /// The class to feature: the live one, else the next one.
    var hero: ClassOccurrence? { current ?? next }

    /// The class after the featured one.
    var afterHero: ClassOccurrence? {
        current != nil ? upcoming.first : upcoming.dropFirst().first
    }
}

// MARK: - Formatting

enum Fmt {
    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    static func range(_ start: Date, _ end: Date) -> String {
        (start..<end).formatted(.interval.hour().minute())
    }

    /// "25 min", "1 h 10 min", "3 h".
    static func duration(_ seconds: TimeInterval) -> String {
        let mins = max(1, Int((seconds / 60).rounded(.up)))
        if mins < 60 { return "\(mins) min" }
        let h = mins / 60, m = mins % 60
        return m == 0 ? "\(h) h" : "\(h) h \(m) min"
    }

    /// When a class starts, relative to `now`: "in 25 min", "Tomorrow 8:30", "Mon 8:30".
    static func startsLabel(_ occ: ClassOccurrence, now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(occ.start, inSameDayAs: now) {
            let secs = occ.start.timeIntervalSince(now)
            return secs < 4 * 3600 ? "in \(duration(secs))" : "at \(time(occ.start))"
        }
        if isTomorrow(occ.start, from: now, calendar: calendar) {
            return "Tomorrow \(time(occ.start))"
        }
        return "\(Weekday.shortName(Weekday.iso(of: occ.start, calendar: calendar))) \(time(occ.start))"
    }

    /// A compact version for tight spots: "in 25 min", "at 10:45", "Tomorrow", "Mon".
    static func whenLabel(_ occ: ClassOccurrence, now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(occ.start, inSameDayAs: now) { return startsLabel(occ, now: now, calendar: calendar) }
        if isTomorrow(occ.start, from: now, calendar: calendar) { return "Tomorrow" }
        return Weekday.shortName(Weekday.iso(of: occ.start, calendar: calendar))
    }

    private static func isTomorrow(_ date: Date, from now: Date, calendar: Calendar) -> Bool {
        guard let t = calendar.date(byAdding: .day, value: 1, to: now) else { return false }
        return calendar.isDate(date, inSameDayAs: t)
    }
}
