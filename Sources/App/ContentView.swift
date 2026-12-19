import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var tab: Tab = .week

    enum Tab: String, CaseIterable, Identifiable {
        case week = "Week"
        case subjects = "Subjects"
        var id: String { rawValue }
    }

    var body: some View {
        Group {
            switch tab {
            case .week: WeekScreen()
            case .subjects: SubjectsScreen()
            }
        }
        .navigationTitle("Timetable")
        .navigationSubtitle(model.weeklySummary)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: $tab) {
                    ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 180)
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    if tab == .week { model.newClass() } else { model.newSubject() }
                } label: {
                    Label(tab == .week ? "New Class" : "New Subject", systemImage: "plus")
                }
                .help(tab == .week ? "New Class (⌘N)" : "New Subject (⇧⌘N)")

                SettingsLink {
                    Label("Settings", systemImage: "gearshape")
                }
                .help("Settings (⌘,)")
            }
        }
        .sheet(item: $model.classDraft) { draft in
            ClassEditor(draft: draft)
        }
        .sheet(item: $model.subjectDraft) { draft in
            SubjectEditor(draft: draft)
        }
        .alert(
            "Couldn’t save your timetable",
            isPresented: Binding(get: { model.saveError != nil }, set: { if !$0 { model.saveError = nil } })
        ) {
            Button("OK") { model.saveError = nil }
        } message: {
            Text(model.saveError ?? "")
        }
    }
}

// MARK: - Week

struct WeekScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        TimelineView(.everyMinute) { context in
            WeekGrid(
                timetable: model.timetable,
                now: context.date,
                onSelect: { model.edit($0) },
                onCreate: { day, minute in model.newClass(weekday: day, start: minute) },
                onDuplicate: { model.duplicate($0) },
                onDelete: { model.deleteSlot($0.id) }
            )
        }
        .overlay {
            if model.timetable.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "calendar.day.timeline.left")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("Your week is empty")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Double-click the grid or press ⌘N to add a class.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Button("Add a Class") { model.newClass() }
                        .controlSize(.large)
                        .padding(.top, 4)
                }
                .padding(28)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}

// MARK: - Subjects

struct SubjectsScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 210, maximum: 340), spacing: 14)], spacing: 14) {
                ForEach(model.timetable.subjects) { subject in
                    SubjectCard(subject: subject, stats: model.stats(for: subject))
                        .onTapGesture { model.edit(subject) }
                        .contextMenu {
                            Button("Edit…") { model.edit(subject) }
                            Button("Add Class…") {
                                model.newClass()
                                model.classDraft?.subjectID = subject.id
                                model.classDraft?.color = subject.color
                            }
                        }
                }
                AddSubjectCard { model.newSubject() }
            }
            .padding(22)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}

private struct SubjectCard: View {
    let subject: Subject
    let stats: (classes: Int, minutes: Int)
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Circle().fill(subject.tint).frame(width: 10, height: 10)
                Spacer()
                Text(stats.classes == 0 ? "No classes" : "\(stats.classes)× a week")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 18)
            Text(subject.name)
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(1)
            Text(subject.teacher.isEmpty ? " " : subject.teacher)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.top, 2)
            Capsule()
                .fill(subject.tint.opacity(0.9))
                .frame(height: 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .scaleEffect(x: barFraction, anchor: .leading)
                .padding(.top, 12)
            Text(stats.minutes == 0 ? " " : Fmt.duration(TimeInterval(stats.minutes * 60)) + " per week")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .padding(.top, 6)
        }
        .padding(16)
        .frame(height: 150)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.primary.opacity(hovering ? 0.06 : 0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06))
        )
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onHover { hovering = $0 }
    }

    /// Bar length: weekly hours relative to 8 h.
    private var barFraction: CGFloat {
        max(0.04, min(1, CGFloat(stats.minutes) / (8 * 60)))
    }
}

private struct AddSubjectCard: View {
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .medium))
                Text("New Subject")
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 150)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.primary.opacity(hovering ? 0.25 : 0.12), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
