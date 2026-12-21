import Foundation

/// Zjednodušený snímek dat pro Apple Watch. Watch nepotřebuje celou databázi.
struct WatchSnapshot: Codable, Equatable {
    struct Item: Codable, Equatable, Identifiable {
        var id: String
        var title: String
        var subtitle: String
        var iconName: String
        var colorHex: String
        var startMinute: Int
        var endMinute: Int
        var hasExam: Bool
        var hasHomework: Bool
        var isCancelled: Bool
        var isConflict: Bool? = nil
    }

    struct Day: Codable, Equatable, Identifiable {
        var date: Date
        var items: [Item]
        var holidayName: String?

        var id: Date { date }
    }

    var generatedAt: Date
    var days: [Day]

    static let empty = WatchSnapshot(generatedAt: .now, days: [])

    func day(for date: Date) -> Day? {
        days.first { DayMath.isSameDay($0.date, date) }
    }

    static func build(
        now: Date = .now,
        days: Int = 7,
        bells: [BellSlot],
        lessons: [PlannedLesson],
        substitutions: [PlannedSubstitution],
        exams: [PlannedExam],
        homework: [PlannedHomework],
        events: [PlannedEvent],
        holidays: [HolidayRange] = [],
        useShortNames: Bool
    ) -> WatchSnapshot {
        var snapshotDays: [Day] = []
        for offset in 0..<days {
            let date = DayMath.day(offset: offset, from: now)
            let holiday = HolidayCalendar.range(on: date, in: holidays)
            let items = DayPlanner.items(
                for: date,
                bells: bells,
                lessons: lessons,
                substitutions: substitutions,
                exams: exams,
                homework: homework,
                events: events,
                useShortNames: useShortNames,
                holiday: holiday
            )
            snapshotDays.append(
                Day(
                    date: date,
                    items: LessonMerge.merged(items).map { item in
                        Item(
                            id: item.id,
                            title: item.title,
                            subtitle: item.subtitle,
                            iconName: item.iconName,
                            colorHex: Palette.color(for: item.colorName).hex,
                            startMinute: item.startMinute,
                            endMinute: item.endMinute,
                            hasExam: item.hasExam,
                            hasHomework: item.hasHomework,
                            isCancelled: item.isCancelled,
                            isConflict: item.isConflict
                        )
                    },
                    holidayName: holiday?.name
                )
            )
        }
        return WatchSnapshot(generatedAt: now, days: snapshotDays)
    }

    var encoded: Data? { try? JSONEncoder().encode(self) }

    static func decode(_ data: Data) -> WatchSnapshot? {
        try? JSONDecoder().decode(WatchSnapshot.self, from: data)
    }
}
