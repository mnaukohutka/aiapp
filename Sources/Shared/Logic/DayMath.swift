import Foundation

/// Kalendářní pomocníci. Týden začíná pondělím, školní týden je 1...7.
enum DayMath {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.locale = Locale(identifier: "cs_CZ")
        calendar.timeZone = .current
        return calendar
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func startOfWeek(_ date: Date) -> Date {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? startOfDay(date)
    }

    /// 1 = pondělí, 7 = neděle.
    static func weekday(of date: Date) -> Int {
        let value = calendar.component(.weekday, from: date)
        return value == 1 ? 7 : value - 1
    }

    /// Počet celých týdnů mezi dvěma daty (počítáno od začátku týdne).
    static func weekIndex(from anchor: Date, to date: Date) -> Int {
        let days = calendar.dateComponents([.day], from: startOfWeek(anchor), to: startOfWeek(date)).day ?? 0
        return Int((Double(days) / 7.0).rounded(.down))
    }

    static func date(_ day: Date, minutes: Int) -> Date {
        calendar.date(byAdding: .minute, value: minutes, to: startOfDay(day)) ?? day
    }

    static func minutesSinceMidnight(_ date: Date) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    static func day(offset: Int, from date: Date = .now) -> Date {
        calendar.date(byAdding: .day, value: offset, to: startOfDay(date)) ?? date
    }

    static func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    static func timeString(_ minutes: Int) -> String {
        let normalized = max(0, minutes)
        return String(format: "%d:%02d", normalized / 60, normalized % 60)
    }

    static let shortWeekdays = ["Po", "Út", "St", "Čt", "Pá", "So", "Ne"]
    static let longWeekdays = ["Pondělí", "Úterý", "Středa", "Čtvrtek", "Pátek", "Sobota", "Neděle"]

    static func weekdayShort(_ weekday: Int) -> String {
        shortWeekdays[min(max(weekday, 1), 7) - 1]
    }

    static func monthShort(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "LLL"
        return formatter.string(from: date)
    }

    static func weekdayLong(_ weekday: Int) -> String {
        longWeekdays[min(max(weekday, 1), 7) - 1]
    }

    static func dayNumber(_ date: Date) -> String {
        let day = calendar.component(.day, from: date)
        let month = calendar.component(.month, from: date)
        return "\(day). \(month)."
    }

    static func relativeLabel(for date: Date, now: Date = .now) -> String {
        let offset = calendar.dateComponents([.day], from: startOfDay(now), to: startOfDay(date)).day ?? 0
        switch offset {
        case 0: return "Dnes"
        case 1: return "Zítra"
        case 2: return "Pozítří"
        case -1: return "Včera"
        default:
            let name = weekdayShort(weekday(of: date))
            return "\(name) \(dayNumber(date))"
        }
    }
}
