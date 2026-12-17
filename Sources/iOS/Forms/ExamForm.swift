import SwiftUI
import SwiftData

struct ExamForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]

    var exam: Exam?

    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var topic = ""
    @State private var date = DayMath.startOfDay(.now)
    @State private var period = 1
    @State private var periodWasChosen = false
    @State private var didLoad = false

    private var canSave: Bool {
        !subjectName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        FormSheet(
            title: exam == nil ? "Písemka" : "Upravit písemku",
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
                TextField("Na co je (téma)", text: $topic, axis: .vertical)
                    .lineLimit(1...3)
            }

            Section {
                DatePicker("Datum", selection: $date, displayedComponents: .date)
                PeriodField(period: $period, bells: bells)
                    .onChange(of: period) { _, _ in periodWasChosen = true }
            } footer: {
                Text("Hodinu předvyplníme podle rozvrhu, můžeš ji změnit.")
            }
        }
        .onAppear(perform: load)
        .onChange(of: subjectName) { _, _ in suggestPeriod() }
        .onChange(of: date) { _, _ in suggestPeriod() }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let exam else { return }
        subjectName = exam.subjectName
        subjectShort = exam.subjectShort
        topic = exam.topic
        date = exam.date
        period = exam.period
        periodWasChosen = true
    }

    private func suggestPeriod() {
        guard !periodWasChosen, !subjectName.isEmpty else { return }
        let slots = bells.map(\.slot)
        if let suggested = DayPlanner.suggestedPeriod(
            subject: subjectName,
            on: date,
            bells: slots,
            lessons: lessons.map(\.planned)
        ) {
            period = suggested
        }
    }

    private func save() {
        let name = subjectName.trimmingCharacters(in: .whitespaces)
        if let exam {
            exam.subjectName = name
            exam.subjectShort = subjectShort
            exam.topic = topic
            exam.date = date
            exam.period = period
        } else {
            context.insert(
                Exam(
                    subjectName: name,
                    subjectShort: subjectShort,
                    topic: topic,
                    date: date,
                    period: period
                )
            )
        }
        try? context.save()
        Haptics.success()
        dismiss()
    }
}
