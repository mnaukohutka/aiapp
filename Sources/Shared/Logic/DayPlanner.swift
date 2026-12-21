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
    var uuid: UUID = UUID()
    var subjectID: UUID? = nil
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
    var uuid: UUID = UUID()
    var subjectID: UUID? = nil
}

struct PlannedExam: Equatable {
    var subjectName: String
    var subjectShort: String
    var topic: String
    var date: Date
    var period: Int
    var uuid: UUID = UUID()
    var subjectID: UUID? = nil
}

struct PlannedHomework: Equatable {
    var subjectName: String
    var subjectShort: String
    var note: String
    var dueDate: Date
    var period: Int
    var isDone: Bool
    var uuid: UUID = UUID()
    var subjectID: UUID? = nil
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
    var uuid: UUID = UUID()
}

/// Jeden prvek na časové ose dne.
struct DayItem: Identifiable, Equatable, Hashable {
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
    var subjectID: UUID? = nil
    /// UUID původního záznamu (hodina, událost, písemka, úkol).
    var sourceID: UUID? = nil
    var startMinute: Int
    var endMinute: Int
    var period: Int?
    var hasExam: Bool = false
    var hasHomework: Bool = false
    var isSubstitution: Bool = false
    var isCancelled: Bool = false
    /// Písemka nebo úkol, který se nepodařilo přesně přiřadit k hodině.
    var isConflict: Bool = false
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
                useShortNames: useShortNames,
                uuid: lesson.uuid,
                subjectID: lesson.subjectID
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
                    useShortNames: useShortNames,
                    uuid: lesson.uuid,
                    subjectID: substitution.subjectID ?? lesson.subjectID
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
                useShortNames: useShortNames,
                uuid: substitution.uuid,
                subjectID: substitution.subjectID
            )
            item.isSubstitution = true
            item.isCancelled = substitution.isCancelled
            items.append(item)
        }

        for exam in openExams where DayMath.isSameDay(exam.date, date) {
            if let index = matchingIndex(
                subjectID: exam.subjectID,
                subject: exam.subjectName,
                period: exam.period,
                in: items
            ) {
                items[index].hasExam = true
            } else if let bell = bellMap[exam.period] {
                items.append(
                    standaloneItem(
                        id: "exam-\(exam.uuid.uuidString)-\(exam.period)",
                        title: "Písemka · \(displayName(full: exam.subjectName, short: exam.subjectShort, useShortNames: useShortNames))",
                        subtitle: "Mimo rozvrh",
                        iconName: "exclamationmark.circle.fill",
                        colorName: exam.subjectName,
                        subjectID: exam.subjectID,
                        sourceID: exam.uuid,
                        period: exam.period,
                        bell: bell,
                        hasExam: true
                    )
                )
            }
        }

        for task in openHomework where !task.isDone && DayMath.isSameDay(task.dueDate, date) {
            if let index = matchingIndex(
                subjectID: task.subjectID,
                subject: task.subjectName,
                period: task.period,
                in: items
            ) {
                items[index].hasHomework = true
            } else if let bell = bellMap[task.period] {
                items.append(
                    standaloneItem(
                        id: "homework-\(task.uuid.uuidString)-\(task.period)",
                        title: "Úkol · \(displayName(full: task.subjectName, short: task.subjectShort, useShortNames: useShortNames))",
                        subtitle: "Mimo rozvrh",
                        iconName: "clock.fill",
                        colorName: task.subjectName,
                        subjectID: task.subjectID,
                        sourceID: task.uuid,
                        period: task.period,
                        bell: bell,
                        hasHomework: true
                    )
                )
            }
        }

        for event in events where occurs(event, on: date) {
            items.append(
                DayItem(
                    id: "event-\(event.uuid.uuidString)-\(Int(DayMath.startOfDay(date).timeIntervalSince1970))",
                    kind: .event,
                    title: event.title,
                    subtitle: event.notes.isEmpty
                        ? "\(DayMath.timeString(event.startMinute))–\(DayMath.timeString(event.endMinute))"
                        : "\(DayMath.timeString(event.startMinute))–\(DayMath.timeString(event.endMinute)) · \(event.notes)",
                    iconName: event.iconName,
                    colorName: event.title,
                    sourceID: event.uuid,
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
        useShortNames: Bool,
        uuid: UUID,
        subjectID: UUID?
    ) -> DayItem {
        let title = displayName(full: subjectName, short: subjectShort, useShortNames: useShortNames)
        let teacherText = displayName(full: teacher, short: teacherShort, useShortNames: useShortNames)
        let subtitle = [room, teacherText]
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: " · ")

        return DayItem(
            id: "lesson-\(uuid.uuidString)-\(period)",
            kind: .lesson,
            title: title,
            subtitle: subtitle,
            iconName: iconName.isEmpty ? "book.closed.fill" : iconName,
            colorName: subjectName,
            subjectID: subjectID,
            sourceID: uuid,
            startMinute: bell.startMinute,
            endMinute: bell.endMinute,
            period: period
        )
    }

    private static func standaloneItem(
        id: String,
        title: String,
        subtitle: String,
        iconName: String,
        colorName: String,
        subjectID: UUID?,
        sourceID: UUID? = nil,
        period: Int,
        bell: BellSlot,
        hasExam: Bool = false,
        hasHomework: Bool = false
    ) -> DayItem {
        DayItem(
            id: id,
            kind: .lesson,
            title: title,
            subtitle: subtitle,
            iconName: iconName,
            colorName: colorName,
            subjectID: subjectID,
            sourceID: sourceID,
            startMinute: bell.startMinute,
            endMinute: bell.endMinute,
            period: period,
            hasExam: hasExam,
            hasHomework: hasHomework,
            isConflict: true
        )
    }

    static func displayName(full: String, short: String, useShortNames: Bool) -> String {
        let trimmedShort = short.trimmingCharacters(in: .whitespaces)
        if useShortNames, !trimmedShort.isEmpty { return trimmedShort }
        return full.trimmingCharacters(in: .whitespaces)
    }

    private static func matchingIndex(
        subjectID: UUID?,
        subject: String,
        period: Int,
        in items: [DayItem]
    ) -> Int? {
        if let subjectID, let match = items.firstIndex(where: {
            $0.kind == .lesson && $0.period == period && $0.subjectID == subjectID && !$0.isConflict
        }) {
            return match
        }
        let normalized = Palette.normalized(subject)
        return items.firstIndex(where: {
            $0.kind == .lesson
                && $0.period == period
                && !$0.isConflict
                && Palette.normalized($0.colorName) == normalized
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
        let periods = Set(bells.map(\.period))
        let candidates = lessons
            .filter { $0.weekday == weekday && Palette.normalized($0.subjectName) == normalized }
            .filter { occurs($0, on: date) && periods.contains($0.period) }
            .map(\.period)
            .sorted()
        return candidates.first
    }

    /// Časy výuky v daný den (pro kontrolu kolizí a konec školy).
    static func lessonIntervals(
        on date: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        holiday: HolidayRange? = nil
    ) -> [(period: Int, start: Int, end: Int)] {
        items(
            for: date,
            bells: bells,
            lessons: lessons,
            substitutions: substitutions,
            exams: [],
            homework: [],
            events: [],
            useShortNames: false,
            holiday: holiday
        )
        .compactMap { item in
            guard item.kind == .lesson, !item.isCancelled, let period = item.period else { return nil }
            return (period, item.startMinute, item.endMinute)
        }
        .sorted { $0.start < $1.start }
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
        substitutions: [PlannedSubstitution],
        holiday: HolidayRange? = nil
    ) -> Int? {
        lessonIntervals(
            on: date,
            bells: bells,
            lessons: lessons,
            substitutions: substitutions,
            holiday: holiday
        )
        .map(\.end)
        .max()
    }
}
