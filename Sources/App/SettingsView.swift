import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var confirmClear = false
    @State private var confirmSample = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Week") {
                Toggle("Show weekends", isOn: $model.timetable.settings.showWeekends)
                Picker("Day starts at", selection: $model.timetable.settings.dayStartHour) {
                    ForEach(0..<13, id: \.self) { Text(hourLabel($0)).tag($0) }
                }
                Picker("Day ends at", selection: $model.timetable.settings.dayEndHour) {
                    ForEach(12..<25, id: \.self) { Text(hourLabel($0)).tag($0) }
                }
            }

            Section("Widget") {
                LabeledContent("Add to desktop") {
                    Text("Right-click the desktop → Edit Widgets → search “Timetable Widget”")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("Data") {
                LabeledContent("Saved in") {
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([TimetableStore.fileURL])
                    } label: {
                        Text("~/Library/Application Support/Timetable Widget")
                            .truncationMode(.middle)
                    }
                    .buttonStyle(.link)
                }
                HStack {
                    Button("Export…", action: exportJSON)
                    Button("Import…", action: importJSON)
                    Spacer()
                    Button("Load Sample…") { confirmSample = true }
                    Button("Clear All…", role: .destructive) { confirmClear = true }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize()
        .confirmationDialog("Replace your timetable with the sample week?", isPresented: $confirmSample) {
            Button("Load Sample", role: .destructive) { model.loadSample() }
        } message: {
            Text("Your current subjects and classes will be replaced. Export first if you want a backup.")
        }
        .confirmationDialog("Delete every subject and class?", isPresented: $confirmClear) {
            Button("Clear All", role: .destructive) { model.clearAll() }
        } message: {
            Text("This can’t be undone. Export first if you want a backup.")
        }
        .alert("Something went wrong", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func hourLabel(_ hour: Int) -> String {
        Minutes.date((hour % 24) * 60, on: Date()).formatted(date: .omitted, time: .shortened)
    }

    private func exportJSON() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Timetable.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try model.exportTimetable(to: url) } catch { errorMessage = error.localizedDescription }
    }

    private func importJSON() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try model.importTimetable(from: url) } catch {
            errorMessage = "That file isn’t a Timetable export. (\(error.localizedDescription))"
        }
    }
}
