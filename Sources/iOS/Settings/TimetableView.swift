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
                                    FormSave.saveReporting(context)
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
    @Query private var entries: [TimetableEntry]

    @State private var weekday = DayMath.weekday(of: .now)
    @State private var period = 1
    @State private var repeatWeeks = 1
    @State private var customWeeks = 5
    @State private var anchorDate = DayMath.startOfWeek(.now)
    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var subjectID: UUID?
    @State private var selectedSubjectName: String?
    @State private var teacher = ""
    @State private var teacherShort = ""
    @State private var room = ""
    @State private var iconName = "book.closed.fill"
    @State private var didLoad = false
    @State private var showNewSubjectAlert = false
    @State private var newSubjectName = ""
    @State private var errorMessage: String?
    @State private var showsError = false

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
                    if resolvedWeeks > 1 {
                        DatePicker(
                            "Začátek cyklu",
                            selection: $anchorDate,
                            displayedComponents: .date
                        )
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
                    Button("Uložit", action: saveTapped)
                        .disabled(!isValid)
                }
            }
            .alert("Nepodařilo se uložit", isPresented: $showsError) {
                Button("Zkusit znovu", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Zkontroluj údaje a zkus to znovu.")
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
        anchorDate = DayMath.startOfWeek(entry.anchorDate)
        subjectName = entry.subjectName
        subjectShort = entry.subjectShort
        subjectID = entry.subjectID
        selectedSubjectName = entry.subjectName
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
        subjectID = template.uuid
        selectedSubjectName = template.name
        teacher = template.teacher
        teacherShort = template.teacherShort
        room = template.room
        iconName = template.iconName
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
            applyTemplate(named: trimmed)
            subjectID = subject.uuid
            selectedSubjectName = trimmed
            newSubjectName = ""
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsError = true
        }
    }

    private func saveTapped() {
        do {
            try save()
            Haptics.success()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsError = true
        }
    }

    private func save() throws {
        let name = subjectName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { throw FormSaveError.emptySubject }
        let matchedID = subjects.first {
            Palette.normalized($0.name) == Palette.normalized(name)
        }?.uuid
        let linkedID = matchedID
            ?? (selectedSubjectName == name ? subjectID : nil)
            ?? (entry?.subjectName == name ? entry?.subjectID : nil)

        if entries.contains(where: { candidate in
            if let entry, candidate === entry { return false }
            return conflicts(with: candidate)
        }) {
            throw FormSaveError.overlappingLesson("\(weekday). den, \(period). hodina")
        }

        try FormSave.perform(context) {
            if let entry {
                entry.weekday = weekday
                entry.period = period
                entry.repeatWeeks = resolvedWeeks
                entry.anchorDate = DayMath.startOfWeek(anchorDate)
                entry.subjectName = name
                entry.subjectShort = subjectShort
                entry.subjectID = linkedID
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
                    anchorDate: DayMath.startOfWeek(anchorDate),
                    subjectID: linkedID
                )
                context.insert(newEntry)
            }
        }
    }

    /// Dvě hodiny kolidují jen tehdy, když se jejich cykly opravdu potkají
    /// a jejich časové intervaly se překrývají.
    private func conflicts(with candidate: TimetableEntry) -> Bool {
        guard candidate.weekday == weekday else { return false }
        let candidateWeeks = max(1, candidate.repeatWeeks)
        let newWeeks = max(1, resolvedWeeks)
        let candidateAnchor = DayMath.startOfWeek(candidate.anchorDate)
        let newAnchor = DayMath.startOfWeek(anchorDate)
        guard cyclesOverlap(
            newAnchor: newAnchor,
            newWeeks: newWeeks,
            candidateAnchor: candidateAnchor,
            candidateWeeks: candidateWeeks
        ) else { return false }

        if candidate.period == period { return true }
        guard let candidateBell = bells.first(where: { $0.period == candidate.period }),
              let newBell = bells.first(where: { $0.period == period }) else { return false }
        return max(candidateBell.startMinute, newBell.startMinute)
            < min(candidateBell.endMinute, newBell.endMinute)
    }

    private func cyclesOverlap(
        newAnchor: Date,
        newWeeks: Int,
        candidateAnchor: Date,
        candidateWeeks: Int
    ) -> Bool {
        let cycle = leastCommonMultiple(newWeeks, candidateWeeks)
        let start = max(newAnchor, candidateAnchor)
        for offset in 0..<cycle {
            guard let date = DayMath.calendar.date(byAdding: .weekOfYear, value: offset, to: start) else {
                continue
            }
            if occurs(anchor: newAnchor, weeks: newWeeks, on: date),
               occurs(anchor: candidateAnchor, weeks: candidateWeeks, on: date) {
                return true
            }
        }
        return false
    }

    private func occurs(anchor: Date, weeks: Int, on date: Date) -> Bool {
        let index = DayMath.weekIndex(from: anchor, to: date)
        return index >= 0 && index % weeks == 0
    }

    private func leastCommonMultiple(_ lhs: Int, _ rhs: Int) -> Int {
        lhs / greatestCommonDivisor(lhs, rhs) * rhs
    }

    private func greatestCommonDivisor(_ lhs: Int, _ rhs: Int) -> Int {
        var a = abs(lhs)
        var b = abs(rhs)
        while b != 0 {
            (a, b) = (b, a % b)
        }
        return max(1, a)
    }
}
