import Foundation
import SwiftData

struct WidgetLesson: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let iconName: String
    let colorHex: String
    let time: String
    let hasExam: Bool
    let hasHomework: Bool
    let isCancelled: Bool
}

struct WidgetTask: Identifiable {
    enum Kind {
        case exam
        case homework
    }

    let id: String
    let kind: Kind
    let subject: String
    let detail: String
    let dateLabel: String
    let timeLabel: String
    let colorHex: String
    let sortDate: Date
}

struct WidgetData {
    var lessons: [WidgetLesson] = []
    var tasks: [WidgetTask] = []
    var holidayName: String? = nil

    var hasContent: Bool { !lessons.isEmpty || !tasks.isEmpty }

    static func load(now: Date = .now) -> WidgetData {
        let container = OsaStore.makeContainer()
        let context = ModelContext(container)

        let bells = (try? context.fetch(FetchDescriptor<BellTime>())) ?? []
        let entries = (try? context.fetch(FetchDescriptor<TimetableEntry>())) ?? []
        let substitutions = (try? context.fetch(FetchDescriptor<Substitution>())) ?? []
        let exams = (try? context.fetch(FetchDescriptor<Exam>())) ?? []
        let homework = (try? context.fetch(FetchDescriptor<Homework>())) ?? []
        let events = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
        let holidays = (try? context.fetch(FetchDescriptor<Holiday>())) ?? []

        let bellMap = bells.reduce(into: [Int: BellSlot]()) { $0[$1.period] = $1.slot }
        let today = DayMath.startOfDay(now)

        let items = DayPlanner.items(
            for: today,
            bells: bells.map(\.slot),
            lessons: entries.map(\.planned),
            substitutions: substitutions.map(\.planned),
            exams: exams.map(\.planned),
            homework: homework.map(\.planned),
            events: events.map(\.planned),
            useShortNames: false,
            holiday: HolidayCalendar.range(on: today, in: holidays.map(\.range))
        )

        let lessons = items.map { item in
            WidgetLesson(
                id: item.id,
                title: item.title,
                subtitle: item.subtitle,
                iconName: item.iconName,
                colorHex: Palette.color(for: item.colorName).hex,
                time: "\(DayMath.timeString(item.startMinute))",
                hasExam: item.hasExam,
                hasHomework: item.hasHomework,
                isCancelled: item.isCancelled
            )
        }

        var tasks: [WidgetTask] = []
        for exam in exams where DayMath.startOfDay(exam.date) >= today {
            tasks.append(
                WidgetTask(
                    id: "exam-\(exam.subjectName)-\(exam.date.timeIntervalSince1970)",
                    kind: .exam,
                    subject: exam.subjectName,
                    detail: exam.topic,
                    dateLabel: DayMath.relativeLabel(for: exam.date, now: now),
                    timeLabel: bellMap[exam.period].map { DayMath.timeString($0.startMinute) } ?? "",
                    colorHex: Palette.color(for: exam.subjectName).hex,
                    sortDate: exam.date
                )
            )
        }
        for task in homework where !task.isDone {
            tasks.append(
                WidgetTask(
                    id: "homework-\(task.subjectName)-\(task.dueDate.timeIntervalSince1970)",
                    kind: .homework,
                    subject: task.subjectName,
                    detail: task.note,
                    dateLabel: DayMath.relativeLabel(for: task.dueDate, now: now),
                    timeLabel: "",
                    colorHex: Palette.color(for: task.subjectName).hex,
                    sortDate: task.dueDate
                )
            )
        }

        tasks.sort { $0.sortDate < $1.sortDate }

        return WidgetData(
            lessons: lessons,
            tasks: Array(tasks.prefix(8)),
            holidayName: HolidayCalendar.range(on: today, in: holidays.map(\.range))?.name
        )
    }
}
