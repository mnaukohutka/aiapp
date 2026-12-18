import SwiftUI
import SwiftData

struct SubjectsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @State private var editing: Subject?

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
                        try? context.save()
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
                    let subject = Subject(name: "Nový předmět")
                    context.insert(subject)
                    try? context.save()
                    editing = subject
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat předmět")
            }
        }
        .sheet(item: $editing) { subject in
            SubjectEditor(subject: subject)
        }
    }
}

struct SubjectEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let subject: Subject

    @State private var name = ""
    @State private var shortName = ""
    @State private var teacher = ""
    @State private var teacherShort = ""
    @State private var room = ""
    @State private var iconName = "book.closed.fill"
    @State private var didLoad = false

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
                    Button("Uložit") {
                        subject.name = name.trimmingCharacters(in: .whitespaces)
                        subject.shortName = shortName
                        subject.teacher = teacher
                        subject.teacherShort = teacherShort
                        subject.room = room
                        subject.iconName = iconName
                        try? context.save()
                        dismiss()
                    }
                    .disabled(!isValid)
                }
            }
            .onAppear {
                guard !didLoad else { return }
                didLoad = true
                name = subject.name
                shortName = subject.shortName
                teacher = subject.teacher
                teacherShort = subject.teacherShort
                room = subject.room
                iconName = subject.iconName
            }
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
                        .foregroundStyle(selection == icon ? Color.white : Color.primary)
                        .frame(width: 44, height: 44)
                        .background(
                            selection == icon ? Color.accentColor : Color.osaFill,
                            in: .rect(cornerRadius: 12, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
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
