import SwiftUI
import SwiftData

struct TimetableView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\TimetableEntry.weekday), SortDescriptor(\TimetableEntry.period)])
    private var entries: [TimetableEntry]

    @State private var editing: TimetableEntry?
    @State private var isCreating = false

    var body: some View {
        List {
            ForEach(1...7, id: \.self) { weekday in
                let dayEntries = entries.filter { $0.weekday == weekday }
                if !dayEntries.isEmpty {
                    Section(DayMath.weekdayLong(weekday)) {
                        ForEach(dayEntries) { entry in
                            Button {
                                editing = entry
                            } label: {
                                row(entry)
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    context.delete(entry)
                                    try? context.save()
                                } label: {
                                    Label("Smazat", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }

            if entries.isEmpty {
                Section {
                    Text("Rozvrh je prázdný. Přidej první hodinu tlačítkem +.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Vyučovací hodiny")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isCreating = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat hodinu")
            }
        }
        .sheet(item: $editing) { entry in
            LessonEditor(entry: entry)
        }
        .sheet(isPresented: $isCreating) {
            LessonEditor(entry: nil)
        }
    }

    private func row(_ entry: TimetableEntry) -> some View {
        HStack(spacing: 12) {
            SubjectBadge(
                iconName: entry.iconName,
                color: Color.osa(entry.subjectName),
                size: 32
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.subjectName)
                    .foregroundStyle(.primary)
                HStack(spacing: 4) {
                    Text("\(entry.period). hodina")
                    if !entry.room.isEmpty {
                        Text("· \(entry.room)")
                    }
                    if entry.repeatWeeks > 1 {
                        Text("· \(Defaults.repeatTitle(entry.repeatWeeks).lowercased())")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if !entry.teacher.isEmpty {
                Text(entry.teacher)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

struct LessonEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let entry: TimetableEntry?

    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    @State private var weekday = DayMath.weekday(of: .now)
    @State private var period = 1
    @State private var repeatWeeks = 1
    @State private var customWeeks = 5
    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var teacher = ""
    @State private var teacherShort = ""
    @State private var room = ""
    @State private var iconName = "book.closed.fill"
    @State private var didLoad = false
    @State private var showNewSubjectAlert = false
    @State private var newSubjectName = ""

    private var periods: [Int] {
        bells.isEmpty ? [1] : bells.map(\.period)
    }

    private var isValid: Bool {
        !subjectName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var resolvedWeeks: Int {
        repeatWeeks == Defaults.customRepeatTag ? max(1, customWeeks) : repeatWeeks
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Zařazení") {
                    Picker("Den", selection: $weekday) {
                        ForEach(1...7, id: \.self) { day in
                            Text(DayMath.weekdayLong(day)).tag(day)
                        }
                    }
                    Picker("Hodina", selection: $period) {
                        ForEach(periods, id: \.self) { value in
                            Text("\(value). hodina").tag(value)
                        }
                    }
                    Picker("Opakování", selection: $repeatWeeks) {
                        ForEach(Defaults.repeatOptions, id: \.weeks) { option in
                            Text(option.title).tag(option.weeks)
                        }
                        Text("Vlastní…").tag(Defaults.customRepeatTag)
                    }
                    if repeatWeeks == Defaults.customRepeatTag {
                        Stepper("Každých \(customWeeks) týdnů", value: $customWeeks, in: 1...20)
                    }
                }

                Section("Předmět") {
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
                        applyTemplate(named: newValue)
                    }

                    Button {
                        showNewSubjectAlert = true
                    } label: {
                        Label("Nový předmět", systemImage: "plus.circle")
                    }

                    TextField("Zkratka předmětu", text: $subjectShort)
                        .textInputAutocapitalization(.characters)
                }

                Section("Učitel a místo") {
                    TextField("Učitel", text: $teacher)
                    TextField("Zkratka učitele", text: $teacherShort)
                        .textInputAutocapitalization(.characters)
                    TextField("Místnost", text: $room)
                }

                Section("Ikona") {
                    IconPickerGrid(selection: $iconName, icons: IconCatalog.subjects, suggestionText: subjectName)
                }
            }
            .navigationTitle(entry == nil ? "Nová hodina" : "Upravit hodinu")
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
            .alert("Nový předmět", isPresented: $showNewSubjectAlert) {
                TextField("Název", text: $newSubjectName)
                Button("Přidat") { createSubject() }
                Button("Zrušit", role: .cancel) { newSubjectName = "" }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let entry else {
            if let first = subjects.first, subjectName.isEmpty {
                subjectName = first.name
                applyTemplate(named: first.name)
            }
            return
        }
        weekday = entry.weekday
        period = entry.period
        let weeks = max(1, entry.repeatWeeks)
        repeatWeeks = Defaults.repeatOptions.contains { $0.weeks == weeks } ? weeks : Defaults.customRepeatTag
        customWeeks = weeks
        subjectName = entry.subjectName
        subjectShort = entry.subjectShort
        teacher = entry.teacher
        teacherShort = entry.teacherShort
        room = entry.room
        iconName = entry.iconName
    }

    /// Šablona z existujícího předmětu. Ostatní hodiny se tím nemění.
    private func applyTemplate(named name: String) {
        guard let template = subjects.first(where: {
            Palette.normalized($0.name) == Palette.normalized(name)
        }) else { return }
        subjectShort = template.shortName
        teacher = template.teacher
        teacherShort = template.teacherShort
        room = template.room
        iconName = template.iconName
    }

    private func createSubject() {
        let trimmed = newSubjectName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let subject = Subject(name: trimmed)
        context.insert(subject)
        try? context.save()
        subjectName = trimmed
        applyTemplate(named: trimmed)
        newSubjectName = ""
    }

    private func save() {
        let name = subjectName.trimmingCharacters(in: .whitespaces)
        if let entry {
            entry.weekday = weekday
            entry.period = period
            entry.repeatWeeks = resolvedWeeks
            entry.subjectName = name
            entry.subjectShort = subjectShort
            entry.teacher = teacher
            entry.teacherShort = teacherShort
            entry.room = room
            entry.iconName = iconName
        } else {
            let newEntry = TimetableEntry(
                weekday: weekday,
                period: period,
                subjectName: name,
                subjectShort: subjectShort,
                teacher: teacher,
                teacherShort: teacherShort,
                room: room,
                iconName: iconName,
                repeatWeeks: resolvedWeeks,
                anchorDate: DayMath.startOfWeek(.now)
            )
            context.insert(newEntry)
        }
        try? context.save()
        Haptics.success()
        dismiss()
    }
}
