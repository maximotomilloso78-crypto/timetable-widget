import SwiftUI
import WidgetKit

/// What the class editor sheet is working on.
struct ClassDraft: Identifiable {
    let id = UUID()
    var editingSlotID: UUID?
    /// `nil` means "create a new subject" using `newSubjectName`.
    var subjectID: UUID?
    var newSubjectName = ""
    var color = 0
    var weekdays: Set<Int>
    var start: Int
    var end: Int
    var room = ""

    var isEditing: Bool { editingSlotID != nil }
}

/// What the subject editor sheet is working on.
struct SubjectDraft: Identifiable {
    let id = UUID()
    var subject: Subject
    var isNew: Bool
}

@MainActor
final class AppModel: ObservableObject {
    @Published var timetable: Timetable {
        didSet {
            if timetable != oldValue { persist() }
        }
    }
    @Published var classDraft: ClassDraft?
    @Published var subjectDraft: SubjectDraft?
    @Published var saveError: String?

    init() {
        if let saved = TimetableStore.load() {
            timetable = saved
        } else {
            timetable = .sample
            persist()
        }
        // Refresh the widgets on every launch, so they pick up a newly installed
        // version of the app straight away.
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func persist() {
        do {
            try TimetableStore.save(timetable)
            saveError = nil
        } catch {
            saveError = error.localizedDescription
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Classes

    func newClass(weekday: Int? = nil, start: Int? = nil) {
        let day = weekday ?? min(Weekday.iso(of: Date()), timetable.visibleWeekdays.last ?? 5)
        let s = start ?? 9 * 60
        let first = timetable.subjects.first
        classDraft = ClassDraft(
            editingSlotID: nil,
            subjectID: first?.id,
            color: first?.color ?? nextFreeColor,
            weekdays: [day],
            start: s,
            end: min(s + 60, 24 * 60 - 1)
        )
    }

    func edit(_ slot: ClassSlot) {
        classDraft = ClassDraft(
            editingSlotID: slot.id,
            subjectID: slot.subjectID,
            color: timetable.subject(slot.subjectID)?.color ?? 0,
            weekdays: [slot.weekday],
            start: slot.start,
            end: slot.end,
            room: slot.room
        )
    }

    func duplicate(_ slot: ClassSlot) {
        edit(slot)
        classDraft?.editingSlotID = nil
    }

    func commit(_ draft: ClassDraft) {
        var t = timetable
        let subjectID: UUID
        if let id = draft.subjectID, let i = t.subjects.firstIndex(where: { $0.id == id }) {
            t.subjects[i].color = draft.color
            subjectID = id
        } else {
            let name = draft.newSubjectName.trimmingCharacters(in: .whitespacesAndNewlines)
            let subject = Subject(name: name.isEmpty ? "Untitled" : name, color: draft.color)
            t.subjects.append(subject)
            subjectID = subject.id
        }

        let room = draft.room.trimmingCharacters(in: .whitespacesAndNewlines)
        var days = draft.weekdays.sorted()
        if let editing = draft.editingSlotID, let i = t.slots.firstIndex(where: { $0.id == editing }), !days.isEmpty {
            t.slots[i].subjectID = subjectID
            t.slots[i].weekday = days.removeFirst()
            t.slots[i].start = draft.start
            t.slots[i].end = draft.end
            t.slots[i].room = room
        }
        for day in days {
            t.slots.append(ClassSlot(subjectID: subjectID, weekday: day, start: draft.start, end: draft.end, room: room))
        }
        timetable = t
    }

    func deleteSlot(_ id: UUID) {
        timetable.slots.removeAll { $0.id == id }
    }

    // MARK: Subjects

    var nextFreeColor: Int {
        let used = Set(timetable.subjects.map(\.color))
        return Palette.swatches.indices.first { !used.contains($0) } ?? timetable.subjects.count % Palette.swatches.count
    }

    func newSubject() {
        subjectDraft = SubjectDraft(subject: Subject(name: "", color: nextFreeColor), isNew: true)
    }

    func edit(_ subject: Subject) {
        subjectDraft = SubjectDraft(subject: subject, isNew: false)
    }

    func commit(_ draft: SubjectDraft) {
        var subject = draft.subject
        subject.name = subject.name.trimmingCharacters(in: .whitespacesAndNewlines)
        subject.teacher = subject.teacher.trimmingCharacters(in: .whitespacesAndNewlines)
        if let i = timetable.subjects.firstIndex(where: { $0.id == subject.id }) {
            timetable.subjects[i] = subject
        } else {
            timetable.subjects.append(subject)
        }
    }

    func deleteSubject(_ id: UUID) {
        var t = timetable
        t.subjects.removeAll { $0.id == id }
        t.slots.removeAll { $0.subjectID == id }
        timetable = t
    }

    func stats(for subject: Subject) -> (classes: Int, minutes: Int) {
        let slots = timetable.slots.filter { $0.subjectID == subject.id }
        return (slots.count, slots.reduce(0) { $0 + max(0, $1.end - $1.start) })
    }

    var weeklySummary: String {
        let minutes = timetable.slots.reduce(0) { $0 + max(0, $1.end - $1.start) }
        let n = timetable.slots.count
        guard n > 0 else { return "No classes yet" }
        return "\(n) \(n == 1 ? "class" : "classes") · \(Fmt.duration(TimeInterval(minutes * 60))) a week"
    }

    // MARK: Data

    func loadSample() { timetable = .sample }

    func clearAll() {
        timetable = Timetable(settings: timetable.settings)
    }

    func importTimetable(from url: URL) throws {
        timetable = try TimetableStore.decode(Data(contentsOf: url))
    }

    func exportTimetable(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(timetable).write(to: url, options: .atomic)
    }
}
