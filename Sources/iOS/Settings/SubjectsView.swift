import SwiftUI
import SwiftData

struct SubjectsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @State private var editing: Subject?
    @State private var isCreating = false

    var body: some View {
        List {
            if subjects.isEmpty {
                Section {
                    Text("Zatím žádné předměty. Přidej první tlačítkem +.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(subjects) { subject in
                Button {
                    editing = subject
                } label: {
                    HStack(spacing: 12) {
                        SubjectBadge(
                            iconName: subject.iconName,
                            color: Color.osa(subject.name),
                            size: 34
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(subject.name)
                                .foregroundStyle(.primary)
                            if !subject.teacher.isEmpty {
                                Text(subject.teacher)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 8)
                        if !subject.shortName.isEmpty {
                            Text(subject.shortName)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        context.delete(subject)
                        FormSave.saveReporting(context)
                    } label: {
                        Label("Smazat", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle("Předměty")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isCreating = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat předmět")
            }
        }
        .sheet(item: $editing) { subject in
            SubjectEditor(subject: subject)
        }
        .sheet(isPresented: $isCreating) {
            SubjectEditor(subject: nil)
        }
    }
}

struct SubjectEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var subjects: [Subject]

    let subject: Subject?

    @State private var name = ""
    @State private var shortName = ""
    @State private var teacher = ""
    @State private var teacherShort = ""
    @State private var room = ""
    @State private var iconName = "book.closed.fill"
    @State private var didLoad = false
    @State private var errorMessage: String?
    @State private var showsError = false

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Předmět") {
                    TextField("Název", text: $name)
                    TextField("Zkratka", text: $shortName)
                        .textInputAutocapitalization(.characters)
                }
                Section("Učitel") {
                    TextField("Jméno učitele", text: $teacher)
                    TextField("Zkratka učitele", text: $teacherShort)
                        .textInputAutocapitalization(.characters)
                }
                Section("Místnost") {
                    TextField("Učebna", text: $room)
                }
                Section("Ikona") {
                    IconPickerGrid(selection: $iconName, icons: IconCatalog.subjects, suggestionText: name)
                }
            }
            .navigationTitle("Předmět")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit", action: save)
                        .disabled(!isValid)
                }
            }
            .alert("Nepodařilo se uložit", isPresented: $showsError) {
                Button("Zkusit znovu", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Zkontroluj údaje a zkus to znovu.")
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let subject else { return }
        name = subject.name
        shortName = subject.shortName
        teacher = subject.teacher
        teacherShort = subject.teacherShort
        room = subject.room
        iconName = subject.iconName
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        do {
            let normalized = Palette.normalized(trimmed)
            if subjects.contains(where: { candidate in
                if let subject, candidate === subject { return false }
                return Palette.normalized(candidate.name) == normalized
            }) {
                throw FormSaveError.duplicateSubject(trimmed)
            }

            let previousName = subject?.name
            let previousShort = subject?.shortName
            try FormSave.perform(context) {
                let target = subject ?? Subject(name: trimmed)
                if subject == nil { context.insert(target) }
                target.name = trimmed
                target.shortName = shortName
                target.teacher = teacher
                target.teacherShort = teacherShort
                target.room = room
                target.iconName = iconName
                if let subject, let previousName,
                   previousName != trimmed || previousShort != shortName {
                    try DataMigration.renameSubject(
                        subject,
                        from: previousName,
                        to: trimmed,
                        newShort: shortName,
                        context: context
                    )
                }
            }
            Haptics.success()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsError = true
        }
    }
}

struct IconPickerGrid: View {
    @Binding var selection: String
    let icons: [String]
    var suggestionText: String = ""

    @State private var showsLibrary = false

    private let columns = [GridItem(.adaptive(minimum: 48), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(icons, id: \.self) { icon in
                Button {
                    selection = icon
                } label: {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(selection == icon ? Color.accentColor.readableForeground : Color.primary)
                        .frame(width: 44, height: 44)
                        .background(
                            selection == icon ? Color.accentColor : Color.osaFill,
                            in: .rect(cornerRadius: 12, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(IconCatalog.label(for: icon))
                .accessibilityAddTraits(selection == icon ? .isSelected : [])
            }

            Button {
                showsLibrary = true
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: "ellipsis.circle.fill")
                        .font(.system(size: 17, weight: .medium))
                    Text("Další")
                        .font(.system(size: 9, weight: .medium))
                }
                .foregroundStyle(.secondary)
                .frame(width: 44, height: 44)
                .background(Color.osaFill, in: .rect(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Další ikony")
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showsLibrary) {
            IconLibraryView(selection: $selection, suggestionText: suggestionText)
        }
    }
}
