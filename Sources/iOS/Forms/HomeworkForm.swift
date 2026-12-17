import SwiftUI
import SwiftData

struct HomeworkForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]

    var homework: Homework?

    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var note = ""
    @State private var dueDate = DayMath.startOfDay(.now)
    @State private var period = 1
    @State private var periodWasChosen = false
    @State private var didLoad = false

    private var canSave: Bool {
        !subjectName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        FormSheet(
            title: homework == nil ? "Domácí úkol" : "Upravit úkol",
            saveTitle: "Uložit",
            canSave: canSave,
            onSave: save
        ) {
            Section {
                SubjectField(
                    subjectName: $subjectName,
                    subjectShort: $subjectShort,
                    subjects: subjects
                )
                TextField("Zadání", text: $note, axis: .vertical)
                    .lineLimit(2...5)
            }

            Section {
                DatePicker("Do kdy", selection: $dueDate, displayedComponents: .date)
                PeriodField(period: $period, bells: bells)
                    .onChange(of: period) { _, _ in periodWasChosen = true }
            } footer: {
                Text("Hodinu předvyplníme podle rozvrhu na zvolený den.")
            }
        }
        .onAppear(perform: load)
        .onChange(of: subjectName) { _, _ in suggestPeriod() }
        .onChange(of: dueDate) { _, _ in suggestPeriod() }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let homework else { return }
        subjectName = homework.subjectName
        subjectShort = homework.subjectShort
        note = homework.note
        dueDate = homework.dueDate
        period = homework.period
        periodWasChosen = true
    }

    private func suggestPeriod() {
        guard !periodWasChosen, !subjectName.isEmpty else { return }
        if let suggested = DayPlanner.suggestedPeriod(
            subject: subjectName,
            on: dueDate,
            bells: bells.map(\.slot),
            lessons: lessons.map(\.planned)
        ) {
            period = suggested
        }
    }

    private func save() {
        let name = subjectName.trimmingCharacters(in: .whitespaces)
        if let homework {
            homework.subjectName = name
            homework.subjectShort = subjectShort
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
                    period: period
                )
            )
        }
        try? context.save()
        Haptics.success()
        dismiss()
    }
}
