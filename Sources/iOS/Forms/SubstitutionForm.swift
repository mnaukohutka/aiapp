import SwiftUI
import SwiftData

struct SubstitutionForm: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]
    @Query private var substitutions: [Substitution]

    @State private var date = DayMath.day(offset: 1)
    @State private var period: Int?
    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var subjectID: UUID?
    @State private var selectedSubjectName: String?
    @State private var teacher = ""
    @State private var teacherShort = ""
    @State private var room = ""
    @State private var iconName = "book.closed.fill"
    @State private var isCancelled = false
    @State private var didPrefill = false

    var prefillDate: Date? = nil
    var prefillPeriod: Int? = nil
    var prefillSubject: String? = nil
    var onClose: (() -> Void)? = nil

    private var canSave: Bool {
        guard period != nil else { return false }
        return isCancelled || !subjectName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var scheduledLesson: TimetableEntry? {
        let weekday = DayMath.weekday(of: date)
        guard let period else { return nil }
        return lessons.first { entry in
            entry.weekday == weekday && entry.period == period && DayPlanner.occurs(entry.planned, on: date)
        }
    }

    var body: some View {
        FormSheet(
            title: "Suplování",
            saveTitle: "Uložit",
            canSave: canSave,
            onSave: save,
            onClose: onClose
        ) {
            Section {
                DatePicker("Datum", selection: $date, displayedComponents: .date)
                PeriodField(period: $period, bells: bells)
                Toggle("Odpadlá hodina", isOn: $isCancelled)
            } footer: {
                if period == nil {
                    Text("Vyber hodinu, bez ní se suplování neuloží.")
                } else if let scheduledLesson {
                    Text("V rozvrhu: \(scheduledLesson.subjectName) · \(scheduledLesson.room)")
                } else {
                    Text("Na tuto hodinu v rozvrhu nic není.")
                }
            }

            if isCancelled {
                Section {
                    Text("Hodina se jen škrtne. Předmět se vezme z rozvrhu.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    SubjectField(
                        subjectName: $subjectName,
                        subjectShort: $subjectShort,
                        subjects: subjects,
                        allowsNewSubject: false
                    ) { subject in
                        subjectID = subject.uuid
                        selectedSubjectName = subject.name
                        teacher = subject.teacher
                        teacherShort = subject.teacherShort
                        room = subject.room
                        iconName = subject.iconName
                    }
                } footer: {
                    Text("Předmět, ikonu ani zkratku měnit nelze. Vyber je ze seznamu v Nastavení.")
                }

                Section("Učitel a místo") {
                    TextField("Učitel", text: $teacher)
                    TextField("Zkratka učitele", text: $teacherShort)
                        .textInputAutocapitalization(.characters)
                    TextField("Místnost", text: $room)
                }
            }

        }
        .onAppear(perform: prefillIfNeeded)
    }

    /// Otevření z detailu hodiny: datum, hodina i předmět jsou předvyplné.
    private func prefillIfNeeded() {
        guard !didPrefill else { return }
        didPrefill = true
        if let prefillDate { date = DayMath.startOfDay(prefillDate) }
        if let prefillPeriod { period = prefillPeriod }

        if let period, let existing = substitutions.first(where: {
            DayMath.isSameDay($0.date, date) && $0.period == period
        }) {
            subjectName = existing.subjectName
            subjectShort = existing.subjectShort
            subjectID = existing.subjectID
            selectedSubjectName = existing.subjectName
            teacher = existing.teacher
            teacherShort = existing.teacherShort
            room = existing.room
            iconName = existing.iconName
            isCancelled = existing.isCancelled
            return
        }

        guard let prefillSubject, subjectName.isEmpty,
              let subject = subjects.first(where: {
                  Palette.normalized($0.name) == Palette.normalized(prefillSubject)
              })
        else { return }
        subjectName = subject.name
        subjectShort = subject.shortName
        subjectID = subject.uuid
        selectedSubjectName = subject.name
        teacher = subject.teacher
        teacherShort = subject.teacherShort
        room = subject.room
        iconName = subject.iconName
    }

    private func save() throws {
        guard let period else { throw FormSaveError.missingPeriod }
        let typed = subjectName.trimmingCharacters(in: .whitespaces)
        let name = typed.isEmpty
            ? (scheduledLesson?.subjectName ?? "Odpadlá hodina")
            : typed
        let icon = typed.isEmpty
            ? (scheduledLesson?.iconName ?? "minus.circle.fill")
            : iconName
        let matchedID = subjects.first {
            Palette.normalized($0.name) == Palette.normalized(name)
        }?.uuid
        let linkedID = typed.isEmpty
            ? scheduledLesson?.subjectID
            : (matchedID ?? (selectedSubjectName == name ? subjectID : nil))
        let day = DayMath.startOfDay(date)
        let existing = substitutions.first {
            DayMath.isSameDay($0.date, day) && $0.period == period
        }

        if let existing {
            existing.subjectName = name
            existing.subjectShort = subjectShort
            existing.subjectID = linkedID
            existing.teacher = teacher
            existing.teacherShort = teacherShort
            existing.room = room
            existing.iconName = icon
            existing.isCancelled = isCancelled
        } else {
            context.insert(
                Substitution(
                    date: day,
                    period: period,
                    subjectName: name,
                    subjectShort: subjectShort,
                    teacher: teacher,
                    teacherShort: teacherShort,
                    room: room,
                    iconName: icon,
                    isCancelled: isCancelled,
                    subjectID: linkedID
                )
            )
        }
        try context.save()
    }
}
