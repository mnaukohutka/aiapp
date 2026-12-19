import Foundation

struct PlannedNotification: Equatable, Identifiable {
    let id: String
    let title: String
    let body: String
    let fireDate: Date
}

/// Rozhodne, kdy a co se má připomenout. Bez závislosti na UserNotifications.
enum NotificationPlanner {
    static let maxNotifications = 60

    static func plan(
        now: Date = .now,
        horizonDays: Int = 14,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        exams: [PlannedExam],
        homework: [PlannedHomework],
        events: [PlannedEvent],
        holidays: [HolidayRange] = [],
        preferences: NotificationPreferences
    ) -> [PlannedNotification] {
        var priority: [PlannedNotification] = []
        var secondary: [PlannedNotification] = []
        let bellMap = bells.reduce(into: [Int: BellSlot]()) { $0[$1.period] = $1 }
        let horizonEnd = DayMath.day(offset: horizonDays, from: now)

        for offset in 0..<horizonDays {
            let date = DayMath.day(offset: offset, from: now)
            let items = DayPlanner.items(
                for: date,
                bells: bells,
                lessons: lessons,
                substitutions: substitutions,
                exams: exams,
                homework: homework,
                events: events,
                useShortNames: false,
                holiday: HolidayCalendar.range(on: date, in: holidays)
            )

            if preferences.lessonEnabled {
                for item in items where item.kind == .lesson && !item.isCancelled && !item.isConflict {
                    let fire = DayMath.date(date, minutes: item.startMinute - preferences.lessonLeadMinutes)
                    guard fire > now else { continue }
                    let room = item.subtitle
                    secondary.append(
                        PlannedNotification(
                            id: "lesson-\(item.id)-\(Int(DayMath.startOfDay(date).timeIntervalSince1970))",
                            title: item.title,
                            body: room.isEmpty
                                ? "Za \(preferences.lessonLeadMinutes) minut začíná hodina."
                                : "Za \(preferences.lessonLeadMinutes) minut · \(room)",
                            fireDate: fire
                        )
                    )
                }
            }

            if preferences.eventEnabled {
                for item in items where item.kind == .event {
                    let fire = DayMath.date(date, minutes: item.startMinute - preferences.eventLeadMinutes)
                    guard fire > now else { continue }
                    secondary.append(
                        PlannedNotification(
                            id: "event-\(item.id)-\(Int(DayMath.startOfDay(date).timeIntervalSince1970))",
                            title: item.title,
                            body: "Za \(preferences.eventLeadMinutes) minut · \(DayMath.timeString(item.startMinute))",
                            fireDate: fire
                        )
                    )
                }
            }
        }

        for exam in exams where !HolidayCalendar.isHoliday(exam.date, in: holidays) {
            guard exam.date >= DayMath.startOfDay(now), exam.date < horizonEnd else { continue }
            let time = bellMap[exam.period].map { DayMath.timeString($0.startMinute) } ?? ""
            let topic = exam.topic.trimmingCharacters(in: .whitespacesAndNewlines)
            let detail = [topic, time].filter { !$0.isEmpty }.joined(separator: " · ")
            appendRuleReminders(
                &priority,
                rule: preferences.exam,
                targetDate: exam.date,
                now: now,
                bells: bells,
                lessons: lessons,
                substitutions: substitutions,
                holidays: holidays,
                idPrefix: "exam-\(exam.uuid.uuidString)",
                title: "Písemka z \(exam.subjectName)",
                detail: detail
            )
        }

        for task in homework where !task.isDone && !HolidayCalendar.isHoliday(task.dueDate, in: holidays) {
            guard task.dueDate >= DayMath.startOfDay(now), task.dueDate < horizonEnd else { continue }
            let note = task.note.trimmingCharacters(in: .whitespacesAndNewlines)
            appendRuleReminders(
                &priority,
                rule: preferences.homework,
                targetDate: task.dueDate,
                now: now,
                bells: bells,
                lessons: lessons,
                substitutions: substitutions,
                holidays: holidays,
                idPrefix: "homework-\(task.uuid.uuidString)",
                title: "Úkol z \(task.subjectName)",
                detail: note
            )
        }

        let prioritySorted = priority
            .filter { $0.fireDate > now }
            .sorted { $0.fireDate < $1.fireDate }
        let secondarySorted = secondary
            .filter { $0.fireDate > now }
            .sorted { $0.fireDate < $1.fireDate }

        var seen = Set<String>()
        let reserved = prioritySorted.prefix(maxNotifications).filter { seen.insert($0.id).inserted }
        let remaining = max(0, maxNotifications - reserved.count)
        let chosenSecondary = secondarySorted.prefix(remaining).filter { seen.insert($0.id).inserted }
        return (Array(reserved) + chosenSecondary).sorted { $0.fireDate < $1.fireDate }
    }

    private static func appendRuleReminders(
        _ result: inout [PlannedNotification],
        rule: ReminderRule,
        targetDate: Date,
        now: Date,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        holidays: [HolidayRange],
        idPrefix: String,
        title: String,
        detail: String
    ) {
        let target = DayMath.startOfDay(targetDate)

        if rule.dayBefore {
            let previousDay = DayMath.day(offset: -1, from: target)
            let minute = returnMinute(
                on: previousDay,
                rule: rule,
                bells: bells,
                lessons: lessons,
                substitutions: substitutions,
                holidays: holidays
            )
            let fire = DayMath.date(previousDay, minutes: minute)
            if fire > now, fire < target {
                result.append(
                    PlannedNotification(
                        id: "\(idPrefix)-day",
                        title: title,
                        body: detail.isEmpty ? "Zítra" : "Zítra · \(detail)",
                        fireDate: fire
                    )
                )
            }
        }

        if rule.weekendBefore, let saturday = saturdayBefore(target) {
            let fire = DayMath.date(saturday, minutes: 10 * 60)
            if fire > now, fire < target {
                result.append(
                    PlannedNotification(
                        id: "\(idPrefix)-weekend",
                        title: title,
                        body: detail.isEmpty ? "Přes víkend si to připrav." : "Přes víkend · \(detail)",
                        fireDate: fire
                    )
                )
            }
        }
    }

    /// Čas „po návratu ze školy“ pro daný den.
    static func returnMinute(
        on date: Date,
        rule: ReminderRule,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        holidays: [HolidayRange] = []
    ) -> Int {
        switch rule.returnMode {
        case .fixed:
            return rule.fixedMinutes
        case .afterSchool:
            let end = DayPlanner.lastLessonEnd(
                on: date,
                bells: bells,
                lessons: lessons,
                substitutions: substitutions,
                holiday: HolidayCalendar.range(on: date, in: holidays)
            )
            return end ?? rule.fixedMinutes
        }
    }

    /// Sobota před daným datem. Pro pondělní písemku tedy dva dny zpět.
    static func saturdayBefore(_ date: Date) -> Date? {
        var candidate = DayMath.startOfDay(date)
        for _ in 0..<8 {
            candidate = DayMath.day(offset: -1, from: candidate)
            if DayMath.weekday(of: candidate) == 6 { return candidate }
        }
        return nil
    }
}
