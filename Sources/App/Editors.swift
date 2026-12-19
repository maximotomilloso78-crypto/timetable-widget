import SwiftUI

// MARK: - Class editor

struct ClassEditor: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ClassDraft
    @FocusState private var nameFocused: Bool

    init(draft: ClassDraft) {
        _draft = State(initialValue: draft)
    }

    private var subjects: [Subject] { model.timetable.subjects }

    private var isValid: Bool {
        let hasSubject = draft.subjectID != nil
            || !draft.newSubjectName.trimmingCharacters(in: .whitespaces).isEmpty
        return hasSubject && draft.end > draft.start && !draft.weekdays.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    Picker("Subject", selection: $draft.subjectID) {
                        ForEach(subjects) { s in
                            Text(s.name).tag(s.id as UUID?)
                        }
                        if !subjects.isEmpty { Divider() }
                        Text("New Subject…").tag(nil as UUID?)
                    }
                    if draft.subjectID == nil {
                        TextField("Name", text: $draft.newSubjectName, prompt: Text("e.g. Biology"))
                            .focused($nameFocused)
                    }
                    LabeledContent("Color") {
                        ColorSwatchPicker(selection: $draft.color)
                    }
                    TextField("Room", text: $draft.room, prompt: Text("Optional"))
                }

                Section {
                    LabeledContent(draft.isEditing ? "Day" : "Days") {
                        DayChips(selection: $draft.weekdays)
                    }
                    DatePicker("Starts", selection: startBinding, displayedComponents: .hourAndMinute)
                    DatePicker("Ends", selection: $draft.end.asTimeOfDay(), displayedComponents: .hourAndMinute)
                } footer: {
                    Group {
                        if draft.end > draft.start {
                            Text("\(Fmt.duration(TimeInterval((draft.end - draft.start) * 60)))"
                                + (draft.weekdays.count > 1 ? " · on \(draft.weekdays.count) days" : ""))
                        } else {
                            Text("The class must end after it starts.").foregroundStyle(.red)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)

            footer
        }
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(draft.isEditing ? "Edit Class" : "New Class")
        .onChange(of: draft.subjectID) { _, id in
            if let id, let s = model.timetable.subject(id) {
                draft.color = s.color
            } else {
                draft.color = model.nextFreeColor
                nameFocused = true
            }
        }
        .onAppear {
            if draft.subjectID == nil { nameFocused = true }
        }
    }

    /// Moving the start keeps the class length when it would otherwise end before it starts.
    private var startBinding: Binding<Date> {
        Binding(
            get: { Minutes.date(draft.start, on: Date()) },
            set: { newValue in
                let length = max(15, draft.end - draft.start)
                draft.start = Minutes.of(newValue)
                if draft.end <= draft.start {
                    draft.end = min(draft.start + length, 24 * 60 - 1)
                }
            }
        )
    }

    private var footer: some View {
        HStack {
            if let id = draft.editingSlotID {
                Button("Delete", role: .destructive) {
                    model.deleteSlot(id)
                    dismiss()
                }
            }
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button(draft.isEditing ? "Save" : "Add Class") {
                model.commit(draft)
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
            .disabled(!isValid)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 18)
        .padding(.top, 4)
    }
}

// MARK: - Subject editor

struct SubjectEditor: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft: SubjectDraft
    @State private var confirmDelete = false

    init(draft: SubjectDraft) {
        _draft = State(initialValue: draft)
    }

    private var classCount: Int { model.stats(for: draft.subject).classes }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    TextField("Name", text: $draft.subject.name, prompt: Text("e.g. Biology"))
                    TextField("Teacher", text: $draft.subject.teacher, prompt: Text("Optional"))
                    LabeledContent("Color") {
                        ColorSwatchPicker(selection: $draft.subject.color)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)

            HStack {
                if !draft.isNew {
                    Button("Delete", role: .destructive) { confirmDelete = true }
                }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(draft.isNew ? "Add Subject" : "Save") {
                    model.commit(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(draft.subject.name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 18)
            .padding(.top, 4)
        }
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .confirmationDialog(
            "Delete \(draft.subject.name)?",
            isPresented: $confirmDelete
        ) {
            Button("Delete Subject", role: .destructive) {
                model.deleteSubject(draft.subject.id)
                dismiss()
            }
        } message: {
            Text(classCount == 0
                 ? "This subject has no classes."
                 : "Its \(classCount) \(classCount == 1 ? "class" : "classes") will be removed from your timetable too.")
        }
    }
}
