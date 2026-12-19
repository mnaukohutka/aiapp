import Foundation

struct BellSlot: Equatable, Identifiable {
    var period: Int
    var startMinute: Int
    var endMinute: Int

    var id: Int { period }
}

struct PlannedLesson: Equatable {
    var weekday: Int
    var period: Int
    var subjectName: String
    var subjectShort: String
    var teacher: String
    var teacherShort: String
    var room: String
    var iconName: String
    var repeatWeeks: Int
    var anchorDate: Date
}

struct PlannedSubstitution: Equatable {
    var date: Date
    var period: Int
    var subjectName: String
    var subjectShort: String
    var teacher: String
    var teacherShort: String
    var room: String
    var iconName: String
    var isCancelled: Bool
}

struct PlannedExam: Equatable {
    var subjectName: String
    var subjectShort: String
    var topic: String
    var date: Date
    var period: Int
}

struct PlannedHomework: Equatable {
    var subjectName: String
    var subjectShort: String
    var note: String
    var dueDate: Date
    var period: Int
    var isDone: Bool
}

struct PlannedEvent: Equatable {
    var title: String
    var date: Date
    var startMinute: Int
    var endMinute: Int
    var iconName: String
    var notes: String
    /// 0 = jednorázová, 1 = každý týden, 2 = každé dva týdny…
    var repeatWeeks: Int
    /// 1 = každý den. Má přednost před repeatWeeks.
    var repeatDays: Int = 0
}

/// Jeden prvek na časové ose dne.
struct DayItem: Identifiable, Equatable {
    enum Kind: String {
        case lesson
        case event
    }

    var id: String
    var kind: Kind
    var title: String
    var subtitle: String
    var iconName: String
    /// Název, ze kterého se deterministicky počítá barva.
    var colorName: String
    var startMinute: Int
    var endMinute: Int
    var period: Int?
    var hasExam: Bool = false
    var hasHomework: Bool = false
    var isSubstitution: Bool = false
    var isCancelled: Bool = false
    /// Počet spojených vyučovacích hodin. Dvouhodinovka má 2.
    var lessonCount: Int = 1
    /// Jednotlivé hodiny uvnitř spojeného bloku. Mezi nimi jsou přestávky.
    var lessonSpans: [TimelineSlot] = []

    var slot: TimelineSlot {
        TimelineSlot(startMinute: startMinute, endMinute: endMinute)
    }
}

enum DayPlanner {
    static func items(
        for date: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        exams: [PlannedExam],
        homework: [PlannedHomework],
        events: [PlannedEvent],
        useShortNames: Bool,
        holiday: HolidayRange? = nil
    ) -> [DayItem] {
        let weekday = DayMath.weekday(of: date)
        // O prázdninách se neučí, na ose zůstávají jen vlastní události.
        let openLessons = holiday == nil ? lessons : []
        let openSubstitutions = holiday == nil ? substitutions : []
        let openExams = holiday == nil ? exams : []
        let openHomework = holiday == nil ? homework : []
        let bellMap = bells.reduce(into: [Int: BellSlot]()) { result, bell in
            result[bell.period] = bell
        }
        let daySubstitutions = openSubstitutions
            .filter { DayMath.isSameDay($0.date, date) }
            .reduce(into: [Int: PlannedSubstitution]()) { result, substitution in
                result[substitution.period] = substitution
            }

        var items: [DayItem] = []
        var usedPeriods = Set<Int>()

        for lesson in openLessons where lesson.weekday == weekday {
            guard occurs(lesson, on: date), let bell = bellMap[lesson.period] else { continue }
            var item = makeLessonItem(
                subjectName: lesson.subjectName,
                subjectShort: lesson.subjectShort,
                teacher: lesson.teacher,
                teacherShort: lesson.teacherShort,
                room: lesson.room,
                iconName: lesson.iconName,
                period: lesson.period,
                bell: bell,
                useShortNames: useShortNames
            )
            if let substitution = daySubstitutions[lesson.period] {
                item = makeLessonItem(
                    subjectName: substitution.subjectName,
                    subjectShort: substitution.subjectShort,
                    teacher: substitution.teacher,
                    teacherShort: substitution.teacherShort,
                    room: substitution.room,
                    iconName: substitution.iconName,
                    period: lesson.period,
                    bell: bell,
                    useShortNames: useShortNames
                )
                item.isSubstitution = true
                item.isCancelled = substitution.isCancelled
            }
            usedPeriods.insert(lesson.period)
            items.append(item)
        }

        // Suplování pro hodinu, která v rozvrhu ten den vůbec není.
        for (period, substitution) in daySubstitutions where !usedPeriods.contains(period) {
            guard let bell = bellMap[period] else { continue }
            var item = makeLessonItem(
                subjectName: substitution.subjectName,
                subjectShort: substitution.subjectShort,
                teacher: substitution.teacher,
                teacherShort: substitution.teacherShort,
                room: substitution.room,
                iconName: substitution.iconName,
                period: period,
                bell: bell,
                useShortNames: useShortNames
            )
            item.isSubstitution = true
            item.isCancelled = substitution.isCancelled
            items.append(item)
        }

        for exam in openExams where DayMath.isSameDay(exam.date, date) {
            if let index = matchingIndex(for: exam.subjectName, period: exam.period, in: items) {
                items[index].hasExam = true
            } else if let bell = bellMap[exam.period] {
                var item = makeLessonItem(
                    subjectName: exam.subjectName,
                    subjectShort: exam.subjectShort,
                    teacher: "",
                    teacherShort: "",
                    room: "",
                    iconName: "exclamationmark.circle.fill",
                    period: exam.period,
                    bell: bell,
                    useShortNames: useShortNames
                )
                item.hasExam = true
                items.append(item)
            }
        }

        for task in openHomework where !task.isDone && DayMath.isSameDay(task.dueDate, date) {
            if let index = matchingIndex(for: task.subjectName, period: task.period, in: items) {
                items[index].hasHomework = true
            }
        }

        for event in events where occurs(event, on: date) {
            items.append(
                DayItem(
                    id: "event-\(Palette.normalized(event.title))-\(event.startMinute)",
                    kind: .event,
                    title: event.title,
                    subtitle: event.notes.isEmpty
                        ? "\(DayMath.timeString(event.startMinute))–\(DayMath.timeString(event.endMinute))"
                        : "\(DayMath.timeString(event.startMinute))–\(DayMath.timeString(event.endMinute)) · \(event.notes)",
                    iconName: event.iconName,
                    colorName: event.title,
                    startMinute: event.startMinute,
                    endMinute: event.endMinute,
                    period: nil
                )
            )
        }

        return items.sorted { lhs, rhs in
            if lhs.startMinute != rhs.startMinute { return lhs.startMinute < rhs.startMinute }
            return (lhs.period ?? 99) < (rhs.period ?? 99)
        }
    }

    static func makeLessonItem(
        subjectName: String,
        subjectShort: String,
        teacher: String,
        teacherShort: String,
        room: String,
        iconName: String,
        period: Int,
        bell: BellSlot,
        useShortNames: Bool
    ) -> DayItem {
        let title = displayName(full: subjectName, short: subjectShort, useShortNames: useShortNames)
        let teacherText = displayName(full: teacher, short: teacherShort, useShortNames: useShortNames)
        let subtitle = [teacherText, room]
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: " · ")

        return DayItem(
            id: "lesson-\(period)-\(Palette.normalized(subjectName))",
            kind: .lesson,
            title: title,
            subtitle: subtitle,
            iconName: iconName.isEmpty ? "book.closed.fill" : iconName,
            colorName: subjectName,
            startMinute: bell.startMinute,
            endMinute: bell.endMinute,
            period: period
        )
    }

    static func displayName(full: String, short: String, useShortNames: Bool) -> String {
        let trimmedShort = short.trimmingCharacters(in: .whitespaces)
        if useShortNames, !trimmedShort.isEmpty { return trimmedShort }
        return full.trimmingCharacters(in: .whitespaces)
    }

    private static func matchingIndex(for subject: String, period: Int, in items: [DayItem]) -> Int? {
        let normalized = Palette.normalized(subject)
        if let exact = items.firstIndex(where: {
            $0.kind == .lesson && $0.period == period && Palette.normalized($0.colorName) == normalized
        }) {
            return exact
        }
        return items.firstIndex(where: {
            $0.kind == .lesson && Palette.normalized($0.colorName) == normalized
        })
    }

    /// Opakuje se hodina v daný den podle periodicity a počátečního data?
    static func occurs(_ lesson: PlannedLesson, on date: Date) -> Bool {
        guard lesson.repeatWeeks > 0 else { return true }
        let weeks = DayMath.weekIndex(from: lesson.anchorDate, to: date)
        guard weeks >= 0 else { return false }
        return weeks % lesson.repeatWeeks == 0
    }

    /// Opakuje se událost v daný den?
    static func occurs(_ event: PlannedEvent, on date: Date) -> Bool {
        let days = DayMath.calendar.dateComponents(
            [.day],
            from: DayMath.startOfDay(event.date),
            to: DayMath.startOfDay(date)
        ).day ?? 0
        guard days >= 0 else { return false }
        if event.repeatDays > 0 { return days % event.repeatDays == 0 }
        guard event.repeatWeeks > 0 else { return days == 0 }
        return days % (7 * event.repeatWeeks) == 0
    }

    /// Která hodina daného předmětu v daný den odpovídá písemce nebo úkolu.
    static func suggestedPeriod(
        subject: String,
        on date: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson]
    ) -> Int? {
        let weekday = DayMath.weekday(of: date)
        let normalized = Palette.normalized(subject)
        let candidates = lessons
            .filter { $0.weekday == weekday && Palette.normalized($0.subjectName) == normalized }
            .filter { occurs($0, on: date) }
            .map(\.period)
            .sorted()
        if let first = candidates.first { return first }
        return bells.map(\.period).min()
    }

    /// Časy výuky v daný den (pro kontrolu kolizí a konec školy).
    static func lessonIntervals(
        on date: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        holiday: HolidayRange? = nil
    ) -> [(period: Int, start: Int, end: Int)] {
        guard holiday == nil else { return [] }
        let weekday = DayMath.weekday(of: date)
        let bellMap = bells.reduce(into: [Int: BellSlot]()) { $0[$1.period] = $1 }
        let cancelled = Set(
            substitutions
                .filter { DayMath.isSameDay($0.date, date) && $0.isCancelled }
                .map(\.period)
        )

        var intervals: [(period: Int, start: Int, end: Int)] = []
        for lesson in lessons where lesson.weekday == weekday && occurs(lesson, on: date) {
            guard let bell = bellMap[lesson.period], !cancelled.contains(lesson.period) else { continue }
            intervals.append((lesson.period, bell.startMinute, bell.endMinute))
        }
        return intervals.sorted { $0.start < $1.start }
    }

    static func collides(
        startMinute: Int,
        endMinute: Int,
        on date: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        holiday: HolidayRange? = nil
    ) -> Bool {
        guard endMinute > startMinute else { return false }
        return lessonIntervals(
            on: date,
            bells: bells,
            lessons: lessons,
            substitutions: substitutions,
            holiday: holiday
        )
            .contains { interval in
                startMinute < interval.end && endMinute > interval.start
            }
    }

    /// Konec poslední hodiny v daný den. Používá se pro notifikace „po návratu ze školy“.
    static func lastLessonEnd(
        on date: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution]
    ) -> Int? {
        lessonIntervals(on: date, bells: bells, lessons: lessons, substitutions: substitutions)
            .map(\.end)
            .max()
    }
}
