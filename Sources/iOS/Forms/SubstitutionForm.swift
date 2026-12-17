import SwiftUI
import SwiftData

struct SubstitutionForm: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subject.name) private var subjects: [Subject]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]
    @Query private var substitutions: [Substitution]

    @State private var date = DayMath.day(offset: 1)
    @State private var period = 1
    @State private var subjectName = ""
    @State private var subjectShort = ""
    @State private var teacher = ""
    @State private var teacherShort = ""
    @State private var room = ""
    @State private var iconName = "book.closed.fill"
    @State private var isCancelled = false
    @State private var didLoad = false

    private var canSave: Bool {
        !subjectName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var scheduledLesson: TimetableEntry? {
        let weekday = DayMath.weekday(of: date)
        return lessons.first { entry in
            entry.weekday == weekday && entry.period == period && DayPlanner.occurs(entry.planned, on: date)
        }
    }

    var body: some View {
        FormSheet(
            title: "Suplování",
            saveTitle: "Uložit",
            canSave: canSave,
            onSave: save
        ) {
            Section {
                DatePicker("Datum", selection: $date, displayedComponents: .date)
                PeriodField(period: $period, bells: bells)
            }

            Section {
                SubjectField(
                    subjectName: $subjectName,
                    subjectShort: $subjectShort,
                    subjects: subjects,
                    allowsNewSubject: false
                ) { subject in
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

            Section {
                Toggle("Odpadlá hodina", isOn: $isCancelled)
            } footer: {
                if let scheduledLesson {
                    Text("V rozvrhu: \(scheduledLesson.subjectName) · \(scheduledLesson.room)")
                } else {
                    Text("Na tuto hodinu v rozvrhu nic není.")
                }
            }
        }
        .onAppear(perform: loadDefaults)
    }

    private func loadDefaults() {
        guard !didLoad else { return }
        didLoad = true
        if subjectName.isEmpty, let first = subjects.first {
            subjectName = first.name
            subjectShort = first.shortName
            teacher = first.teacher
            teacherShort = first.teacherShort
            room = first.room
            iconName = first.iconName
        }
        if bells.first(where: { $0.period == period }) == nil, let firstBell = bells.first {
            period = firstBell.period
        }
    }

    private func save() {
        let name = subjectName.trimmingCharacters(in: .whitespaces)
        let day = DayMath.startOfDay(date)
        let existing = substitutions.first {
            DayMath.isSameDay($0.date, day) && $0.period == period
        }

        if let existing {
            existing.subjectName = name
            existing.subjectShort = subjectShort
            existing.teacher = teacher
            existing.teacherShort = teacherShort
            existing.room = room
            existing.iconName = iconName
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
                    iconName: iconName,
                    isCancelled: isCancelled
                )
            )
        }
        try? context.save()
        Haptics.success()
    }
}
