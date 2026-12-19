import Foundation

extension Timetable {
    /// A realistic week used on first launch and in widget previews.
    static var sample: Timetable {
        let math = Subject(name: "Mathematics", teacher: "Dr. Rivera", color: 0)
        let physics = Subject(name: "Physics", teacher: "Ms. Okafor", color: 1)
        let lit = Subject(name: "Literature", teacher: "Mr. Hale", color: 4)
        let chem = Subject(name: "Chemistry", teacher: "Dr. Lin", color: 6)
        let history = Subject(name: "History", teacher: "Ms. Novak", color: 5)
        let cs = Subject(name: "Computer Science", teacher: "Mr. Patel", color: 7)
        let art = Subject(name: "Design", teacher: "Ms. Moreau", color: 2)

        func t(_ h: Int, _ m: Int = 0) -> Int { h * 60 + m }
        func slot(_ s: Subject, _ day: Int, _ start: Int, _ end: Int, _ room: String) -> ClassSlot {
            ClassSlot(subjectID: s.id, weekday: day, start: start, end: end, room: room)
        }

        let slots: [ClassSlot] = [
            // Monday
            slot(math, 1, t(8, 30), t(10), "Room 204"),
            slot(lit, 1, t(10, 15), t(11, 45), "Room 112"),
            slot(cs, 1, t(13), t(14, 30), "Lab 2"),
            // Tuesday
            slot(physics, 2, t(9), t(10, 30), "Lab 1"),
            slot(math, 2, t(10, 45), t(12, 15), "Room 204"),
            slot(history, 2, t(13, 15), t(14, 30), "Room 301"),
            slot(art, 2, t(14, 45), t(16), "Studio"),
            // Wednesday
            slot(chem, 3, t(8, 30), t(10), "Lab 3"),
            slot(cs, 3, t(10, 15), t(11, 45), "Lab 2"),
            slot(lit, 3, t(13), t(14, 15), "Room 112"),
            // Thursday
            slot(math, 4, t(8, 30), t(10), "Room 204"),
            slot(physics, 4, t(10, 15), t(11, 45), "Lab 1"),
            slot(history, 4, t(13), t(14, 15), "Room 301"),
            slot(chem, 4, t(14, 30), t(15, 45), "Lab 3"),
            // Friday
            slot(cs, 5, t(9), t(10, 30), "Lab 2"),
            slot(art, 5, t(10, 45), t(12, 15), "Studio"),
            slot(lit, 5, t(13), t(14), "Room 112"),
        ]

        return Timetable(subjects: [math, physics, lit, chem, history, cs, art], slots: slots)
    }
}
