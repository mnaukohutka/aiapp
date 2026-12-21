import SwiftUI
import SwiftData

struct HomeworkForm: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]
    @Query(sort: \Homework.dueDate, order: .reverse) private var allHomework: [Homework]

    var homework: Homework? = nil
    var prefillSubject: String = ""
    var prefillDate: Date?
    var prefillPeriod: Int?
    var onClose: (() -> Void)? = nil

    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var selectedSubjectID: UUID?
    @State private var selectedSubjectName: String?
    @State private var note = ""
    @State private var dueDate = DayMath.startOfDay(.now)
    @State private var period: Int?
    @State private var periodWasChosen = false
    @State private var suggestedPeriod: Int?
    @State private var didLoad = false

    private var canSave: Bool {
        !subjectName.trimmingCharacters(in: .whitespaces).isEmpty && period != nil
    }

    var body: some View {
        FormSheet(
            title: homework == nil ? "Domácí úkol" : "Upravit úkol",
            saveTitle: "Uložit",
            canSave: canSave,
            onSave: save,
            onClose: onClose
        ) {
            Section {
                SubjectField(
                    subjectName: $subjectName,
                    subjectShort: $subjectShort,
                    subjects: subjects
                ) { subject in
                    selectedSubjectID = subject.uuid
                    selectedSubjectName = subject.name
                }
                TextField("Zadání", text: $note, axis: .vertical)
                    .lineLimit(2...5)

                if !noteSuggestions.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(noteSuggestions, id: \.self) { suggestion in
                                Button(suggestion) { note = suggestion }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .scrollIndicators(.hidden)
                }
            }

            Section {
                DatePicker("Do kdy", selection: $dueDate, displayedComponents: .date)
                PeriodField(period: $period, bells: bells)
                    .onChange(of: period) { _, newValue in
                        if newValue == suggestedPeriod {
                            suggestedPeriod = nil
                        } else {
                            periodWasChosen = true
                        }
                    }
            } footer: {
                Text("Hodinu předvyplníme podle rozvrhu na zvolený den.")
                if let lesson = scheduledLesson,
                   !subjectName.isEmpty,
                   Palette.normalized(lesson.subjectName) != Palette.normalized(subjectName) {
                    Text("V této hodině je \(lesson.subjectName). Úkol se zobrazí jako samostatná položka.")
                } else if period != nil, scheduledLesson == nil {
                    Text("Předmět v této hodině není v rozvrhu. Úkol se zobrazí jako samostatná položka.")
                }
            }
        }
        .onAppear(perform: load)
        .onChange(of: subjectName) { _, _ in suggestPeriod() }
        .onChange(of: dueDate) { _, _ in suggestPeriod() }
    }

    /// Zadání, která se u stejného předmětu už zadávala.
    private var noteSuggestions: [String] {
        let normalized = Palette.normalized(subjectName)
        guard !normalized.isEmpty else { return [] }
        var seen = Set<String>()
        return allHomework
            .filter { Palette.normalized($0.subjectName) == normalized }
            .map { $0.note.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert(Palette.normalized($0)).inserted }
            .prefix(4)
            .map { $0 }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let homework else {
            if !prefillSubject.isEmpty {
                subjectName = prefillSubject
                subjectShort = subjects.first {
                    Palette.normalized($0.name) == Palette.normalized(prefillSubject)
                }?.shortName ?? ""
            }
            if let prefillDate { dueDate = prefillDate }
            if let prefillPeriod {
                period = prefillPeriod
                periodWasChosen = true
            }
            return
        }
        subjectName = homework.subjectName
        subjectShort = homework.subjectShort
        selectedSubjectID = homework.subjectID
        selectedSubjectName = homework.subjectName
        note = homework.note
        dueDate = homework.dueDate
        period = homework.period
        periodWasChosen = true
    }

    private var scheduledLesson: TimetableEntry? {
        guard let period else { return nil }
        let weekday = DayMath.weekday(of: dueDate)
        return lessons.first { entry in
            entry.weekday == weekday
                && entry.period == period
                && DayPlanner.occurs(entry.planned, on: dueDate)
        }
    }

    private func suggestPeriod() {
        guard !periodWasChosen, !subjectName.isEmpty else { return }
        if let suggested = DayPlanner.suggestedPeriod(
            subject: subjectName,
            on: dueDate,
            bells: bells.map(\.slot),
            lessons: lessons.map(\.planned)
        ) {
            suggestedPeriod = suggested
            period = suggested
        }
    }

    private func save() throws {
        guard let period else { throw FormSaveError.missingPeriod }
        let name = subjectName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { throw FormSaveError.emptySubject }
        let matchedID = subjects.first {
            Palette.normalized($0.name) == Palette.normalized(name)
        }?.uuid
        let linkedID = matchedID
            ?? (selectedSubjectName == name ? selectedSubjectID : nil)
            ?? (homework?.subjectName == name ? homework?.subjectID : nil)
        if let homework {
            homework.subjectName = name
            homework.subjectShort = subjectShort
            homework.subjectID = linkedID
            homework.note = note
            homework.dueDate = dueDate
            homework.period = period
        } else {
            context.insert(
                Homework(
                    subjectName: name,
                    subjectShort: subjectShort,
                    note: note,
                    dueDate: dueDate,
                    period: period,
                    subjectID: linkedID
                )
            )
        }
        try context.save()
    }
}
