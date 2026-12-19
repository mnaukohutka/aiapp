import Foundation

/// České tvary počítaných podstatných jmen.
enum CzechPlural {
    static func format(_ count: Int, one: String, few: String, many: String) -> String {
        switch count {
        case 1: return "1 \(one)"
        case 2...4: return "\(count) \(few)"
        default: return "\(count) \(many)"
        }
    }

    static func lessons(_ count: Int) -> String {
        format(count, one: "hodina", few: "hodiny", many: "hodin")
    }

    static func exams(_ count: Int) -> String {
        format(count, one: "písemka", few: "písemky", many: "písemek")
    }

    static func homework(_ count: Int) -> String {
        format(count, one: "úkol", few: "úkoly", many: "úkolů")
    }

    static func events(_ count: Int) -> String {
        format(count, one: "událost", few: "události", many: "událostí")
    }
}

/// Jeden společný souhrn dne pro pozdrav, hlavičku i plán.
struct DaySummary {
    let date: Date
    let lessonCount: Int
    let examCount: Int
    let homeworkCount: Int
    let eventCount: Int
    let holidayName: String?

    var hasContent: Bool {
        lessonCount > 0 || examCount > 0 || homeworkCount > 0 || eventCount > 0 || holidayName != nil
    }

    var dayLabel: String {
        let offset = DayMath.calendar.dateComponents(
            [.day],
            from: DayMath.startOfDay(.now),
            to: DayMath.startOfDay(date)
        ).day ?? 0
        switch offset {
        case 0: return "Dnes"
        case 1: return "Zítra"
        case 2: return "Pozítří"
        case -1: return "Včera"
        default: return DayMath.weekdayLong(DayMath.weekday(of: date))
        }
    }

    var parts: [String] {
        var result: [String] = []
        if lessonCount > 0 { result.append(CzechPlural.lessons(lessonCount)) }
        if examCount > 0 { result.append(CzechPlural.exams(examCount)) }
        if homeworkCount > 0 { result.append(CzechPlural.homework(homeworkCount)) }
        if eventCount > 0 { result.append(CzechPlural.events(eventCount)) }
        return result
    }

    var status: String {
        if let holidayName { return holidayName }
        return parts.isEmpty ? "Volný den" : parts.joined(separator: " · ")
    }

    var line: String {
        if let holidayName { return "\(dayLabel) · \(holidayName)" }
        return ([dayLabel] + parts).joined(separator: " · ")
    }
}
