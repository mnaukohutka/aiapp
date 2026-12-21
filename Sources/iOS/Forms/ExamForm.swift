import SwiftUI
import SwiftData

struct ExamForm: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]
    @Query(sort: \Exam.date, order: .reverse) private var allExams: [Exam]

    var exam: Exam? = nil
    var prefillSubject: String = ""
    var prefillDate: Date?
    var prefillPeriod: Int?
    var onClose: (() -> Void)? = nil

    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var selectedSubjectID: UUID?
    @State private var selectedSubjectName: String?
    @State private var topic = ""
    @State private var date = DayMath.startOfDay(.now)
    @State private var period: Int?
    @State private var periodWasChosen = false
    @State private var suggestedPeriod: Int?
    @State private var didLoad = false

    private var canSave: Bool {
        !subjectName.trimmingCharacters(in: .whitespaces).isEmpty && period != nil
    }

    var body: some View {
        FormSheet(
            title: exam == nil ? "Písemka" : "Upravit písemku",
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
                TextField("Na co je (téma)", text: $topic, axis: .vertical)
                    .lineLimit(1...3)

                if !topicSuggestions.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(topicSuggestions, id: \.self) { suggestion in
                                Button(suggestion) { topic = suggestion }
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
                DatePicker("Datum", selection: $date, displayedComponents: .date)
                PeriodField(period: $period, bells: bells)
                    .onChange(of: period) { _, newValue in
                        if newValue == suggestedPeriod {
                            suggestedPeriod = nil
                        } else {
                            periodWasChosen = true
                        }
                    }
            } footer: {
                Text("Hodinu předvyplníme podle rozvrhu, můžeš ji změnit.")
                if let lesson = scheduledLesson,
                   !subjectName.isEmpty,
                   Palette.normalized(lesson.subjectName) != Palette.normalized(subjectName) {
                    Text("V této hodině je \(lesson.subjectName). Písemka se zobrazí jako samostatná položka.")
                } else if period != nil, scheduledLesson == nil {
                    Text("Předmět v této hodině není v rozvrhu. Písemka se zobrazí jako samostatná položka.")
                }
            }
        }
        .onAppear(perform: load)
        .onChange(of: subjectName) { _, _ in suggestPeriod() }
        .onChange(of: date) { _, _ in suggestPeriod() }
    }

    /// Témata, která se u stejného předmětu už psala.
    private var topicSuggestions: [String] {
        let normalized = Palette.normalized(subjectName)
        guard !normalized.isEmpty else { return [] }
        var seen = Set<String>()
        return allExams
            .filter { Palette.normalized($0.subjectName) == normalized }
            .map { $0.topic.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert(Palette.normalized($0)).inserted }
            .prefix(4)
            .map { $0 }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let exam else {
            if !prefillSubject.isEmpty {
                subjectName = prefillSubject
                subjectShort = subjects.first {
                    Palette.normalized($0.name) == Palette.normalized(prefillSubject)
                }?.shortName ?? ""
            }
            if let prefillDate { date = prefillDate }
            if let prefillPeriod {
                period = prefillPeriod
                periodWasChosen = true
            }
            return
        }
        subjectName = exam.subjectName
        subjectShort = exam.subjectShort
        selectedSubjectID = exam.subjectID
        selectedSubjectName = exam.subjectName
        topic = exam.topic
        date = exam.date
        period = exam.period
        periodWasChosen = true
    }

    private var scheduledLesson: TimetableEntry? {
        guard let period else { return nil }
        let weekday = DayMath.weekday(of: date)
        return lessons.first { entry in
            entry.weekday == weekday
                && entry.period == period
                && DayPlanner.occurs(entry.planned, on: date)
        }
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
            ?? (exam?.subjectName == name ? exam?.subjectID : nil)

        if let exam {
            exam.subjectName = name
            exam.subjectShort = subjectShort
            exam.subjectID = linkedID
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
                    period: period,
                    subjectID: linkedID
                )
            )
        }
        try context.save()
    }
}
