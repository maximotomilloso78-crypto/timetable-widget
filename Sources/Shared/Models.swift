import Foundation

/// A subject you take (e.g. "Mathematics"). Every class slot points at one.
struct Subject: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var teacher: String = ""
    var color: Int = 0  // index into `Palette.colors`

    init(id: UUID = UUID(), name: String, teacher: String = "", color: Int = 0) {
        self.id = id
        self.name = name
        self.teacher = teacher
        self.color = color
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Untitled"
        teacher = try c.decodeIfPresent(String.self, forKey: .teacher) ?? ""
        color = try c.decodeIfPresent(Int.self, forKey: .color) ?? 0
    }
}

/// One weekly class: a subject on a weekday between two times.
struct ClassSlot: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var subjectID: UUID
    /// ISO weekday: 1 = Monday … 7 = Sunday.
    var weekday: Int
    /// Minutes since midnight.
    var start: Int
    var end: Int
    var room: String = ""

    init(id: UUID = UUID(), subjectID: UUID, weekday: Int, start: Int, end: Int, room: String = "") {
        self.id = id
        self.subjectID = subjectID
        self.weekday = weekday
        self.start = start
        self.end = end
        self.room = room
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        subjectID = try c.decode(UUID.self, forKey: .subjectID)
        weekday = try c.decodeIfPresent(Int.self, forKey: .weekday) ?? 1
        start = try c.decodeIfPresent(Int.self, forKey: .start) ?? 9 * 60
        end = try c.decodeIfPresent(Int.self, forKey: .end) ?? 10 * 60
        room = try c.decodeIfPresent(String.self, forKey: .room) ?? ""
    }
}

struct TimetableSettings: Codable, Hashable {
    var showWeekends: Bool = false
    var dayStartHour: Int = 8
    var dayEndHour: Int = 17

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        showWeekends = try c.decodeIfPresent(Bool.self, forKey: .showWeekends) ?? false
        dayStartHour = try c.decodeIfPresent(Int.self, forKey: .dayStartHour) ?? 8
        dayEndHour = try c.decodeIfPresent(Int.self, forKey: .dayEndHour) ?? 17
    }
}

struct Timetable: Codable, Hashable {
    var subjects: [Subject] = []
    var slots: [ClassSlot] = []
    var settings = TimetableSettings()

    init(subjects: [Subject] = [], slots: [ClassSlot] = [], settings: TimetableSettings = TimetableSettings()) {
        self.subjects = subjects
        self.slots = slots
        self.settings = settings
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        subjects = try c.decodeIfPresent([Subject].self, forKey: .subjects) ?? []
        slots = try c.decodeIfPresent([ClassSlot].self, forKey: .slots) ?? []
        settings = try c.decodeIfPresent(TimetableSettings.self, forKey: .settings) ?? TimetableSettings()
    }

    func subject(_ id: UUID) -> Subject? {
        subjects.first { $0.id == id }
    }

    var isEmpty: Bool { slots.isEmpty }

    /// Weekdays to show (ISO numbering). Weekends appear when enabled or when they hold classes.
    var visibleWeekdays: [Int] {
        let weekendInUse = slots.contains { $0.weekday >= 6 }
        return (settings.showWeekends || weekendInUse) ? Array(1...7) : Array(1...5)
    }

    /// Hour range that covers the configured day and every class.
    var hourRange: (start: Int, end: Int) {
        var lo = settings.dayStartHour
        var hi = settings.dayEndHour
        for s in slots {
            lo = min(lo, s.start / 60)
            hi = max(hi, Int((Double(s.end) / 60).rounded(.up)))
        }
        lo = max(0, min(lo, 23))
        hi = max(lo + 1, min(hi, 24))
        return (lo, hi)
    }
}

// MARK: - Weekday helpers

enum Weekday {
    /// ISO weekday (1 = Monday … 7 = Sunday) for a date.
    static func iso(of date: Date, calendar: Calendar = .current) -> Int {
        let w = calendar.component(.weekday, from: date)  // 1 = Sunday
        return ((w + 5) % 7) + 1
    }

    static func shortName(_ iso: Int) -> String {
        symbols(Calendar.current.shortWeekdaySymbols)[iso - 1]
    }

    static func veryShortName(_ iso: Int) -> String {
        symbols(Calendar.current.veryShortWeekdaySymbols)[iso - 1]
    }

    static func name(_ iso: Int) -> String {
        symbols(Calendar.current.weekdaySymbols)[iso - 1]
    }

    /// Reorders Calendar's Sunday-first symbols to Monday-first.
    private static func symbols(_ s: [String]) -> [String] {
        Array(s[1...]) + [s[0]]
    }
}

// MARK: - Minutes helpers

enum Minutes {
    static func date(_ minutes: Int, on day: Date, calendar: Calendar = .current) -> Date {
        let startOfDay = calendar.startOfDay(for: day)
        return calendar.date(byAdding: .minute, value: minutes, to: startOfDay) ?? startOfDay
    }

    static func of(_ date: Date, calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// "09:30" / "9:30 AM", following the user's locale.
    static func label(_ minutes: Int) -> String {
        date(minutes, on: Date()).formatted(date: .omitted, time: .shortened)
    }

    static func rangeLabel(_ start: Int, _ end: Int) -> String {
        Fmt.range(date(start, on: Date()), date(end, on: Date()))
    }
}
