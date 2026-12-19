import Foundation

/// Reads and writes the timetable as JSON in
/// `~/Library/Application Support/Timetable Widget/timetable.json`.
///
/// The widget runs sandboxed, so it reaches this file through a read-only
/// sandbox exception (see Resources/Widget.entitlements). Both processes
/// resolve the *real* home folder, because inside the sandbox
/// `NSHomeDirectory()` points at the widget's container.
enum TimetableStore {
    static let folderName = "Timetable Widget"
    static let fileName = "timetable.json"

    static var realHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    static var directory: URL {
        realHome.appendingPathComponent("Library/Application Support/\(folderName)", isDirectory: true)
    }

    static var fileURL: URL {
        directory.appendingPathComponent(fileName)
    }

    static func load() -> Timetable? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(Timetable.self, from: data)
    }

    static func save(_ timetable: Timetable) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(timetable)
        try data.write(to: fileURL, options: .atomic)
    }

    static func decode(_ data: Data) throws -> Timetable {
        try JSONDecoder().decode(Timetable.self, from: data)
    }
}
