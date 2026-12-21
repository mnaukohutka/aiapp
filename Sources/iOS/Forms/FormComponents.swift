import SwiftUI
import SwiftData

/// Výběr předmětu s možností založit nový. Používá se ve všech formulářích.
struct SubjectField: View {
    @Environment(\.modelContext) private var context

    @Binding var subjectName: String
    @Binding var subjectShort: String
    let subjects: [Subject]
    var allowsNewSubject: Bool = true
    var onSelect: ((Subject) -> Void)?

    @State private var showNewSubjectAlert = false
    @State private var newSubjectName = ""
    @State private var saveError: String?
    @State private var showsSaveError = false

    var body: some View {
        Picker("Předmět", selection: $subjectName) {
            if subjectName.isEmpty {
                Text("Vybrat").tag("")
            }
            ForEach(subjects) { subject in
                Text(subject.name).tag(subject.name)
            }
            if !subjectName.isEmpty, !subjects.contains(where: { $0.name == subjectName }) {
                Text(subjectName).tag(subjectName)
            }
        }
        .onChange(of: subjectName) { _, newValue in
            guard let subject = subjects.first(where: {
                Palette.normalized($0.name) == Palette.normalized(newValue)
            }) else { return }
            subjectShort = subject.shortName
            onSelect?(subject)
        }
        .alert("Nepodařilo se uložit", isPresented: $showsSaveError) {
            Button("Zkusit znovu", role: .cancel) {}
        } message: {
            Text(saveError ?? "Zkontroluj údaje a zkus to znovu.")
        }

        if let subject = subjects.first(where: {
            Palette.normalized($0.name) == Palette.normalized(subjectName)
        }) {
            let detail = [subject.teacher, subject.room]
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                .joined(separator: " · ")
            if !detail.isEmpty {
                Label(detail, systemImage: subject.iconName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Podle předmětu \(subject.name): \(detail)")
            }
        }

        if allowsNewSubject {
            Button {
                showNewSubjectAlert = true
            } label: {
                Label("Nový předmět", systemImage: "plus.circle")
            }
            .alert("Nový předmět", isPresented: $showNewSubjectAlert) {
                TextField("Název", text: $newSubjectName)
                Button("Přidat") { createSubject() }
                Button("Zrušit", role: .cancel) { newSubjectName = "" }
            }
        }
    }

    private func createSubject() {
        let trimmed = newSubjectName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        do {
            if subjects.contains(where: {
                Palette.normalized($0.name) == Palette.normalized(trimmed)
            }) {
                throw FormSaveError.duplicateSubject(trimmed)
            }
            let subject = Subject(name: trimmed)
            try FormSave.perform(context) {
                context.insert(subject)
            }
            subjectName = trimmed
            subjectShort = subject.shortName
            onSelect?(subject)
            newSubjectName = ""
        } catch {
            saveError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsSaveError = true
        }
    }
}

struct PeriodField: View {
    @Binding var period: Int?
    let bells: [BellTime]
    var placeholder: String = "Vybrat hodinu"

    var body: some View {
        Picker("Hodina", selection: $period) {
            Text(placeholder).tag(Int?.none)
            ForEach(bells.isEmpty ? [1] : bells.map(\.period), id: \.self) { value in
                if let bell = bells.first(where: { $0.period == value }) {
                    Text("\(value). hodina · \(DayMath.timeString(bell.startMinute))")
                        .tag(Int?.some(value))
                } else {
                    Text("\(value). hodina").tag(Int?.some(value))
                }
            }
        }
    }
}

/// Hlavička formuláře se stejným chováním u všech rychlých akcí.
struct FormSheet<Content: View>: View {
    let title: String
    let saveTitle: String
    let canSave: Bool
    let onSave: () throws -> Void
    let onClose: (() -> Void)?
    let content: Content

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var errorMessage: String?
    @State private var showsError = false

    init(
        title: String,
        saveTitle: String,
        canSave: Bool,
        onSave: @escaping () throws -> Void,
        onClose: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.saveTitle = saveTitle
        self.canSave = canSave
        self.onSave = onSave
        self.onClose = onClose
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            Form {
                content
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { close() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saveTitle, action: save)
                        .disabled(!canSave)
                }
            }
            .alert("Nepodařilo se uložit", isPresented: $showsError) {
                Button("Zkusit znovu", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Zkontroluj údaje a zkus to znovu.")
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func close() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private func save() {
        do {
            try onSave()
            Haptics.success()
            close()
        } catch {
            context.rollback()
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsError = true
        }
    }
}
