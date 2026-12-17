import Foundation

/// Volno zadané uživatelem: prázdniny, ředitelské volno, svátek.
/// O volnu se neučí, na ose dne zůstávají jen vlastní události.
struct HolidayRange: Identifiable, Hashable {
    var id: String
    var name: String
    var iconName: String
    /// Začátek i konec jsou posunuté na start dne, konec je včetně.
    var start: Date
    var end: Date

    func contains(_ day: Date) -> Bool {
        let value = DayMath.startOfDay(day)
        return value >= start && value <= end
    }

    var label: String {
        let first = DayMath.dayNumber(start)
        guard !DayMath.isSameDay(start, end) else { return first }
        return "\(first) – \(DayMath.dayNumber(end))"
    }
}

enum HolidayCalendar {
    static func range(on day: Date, in ranges: [HolidayRange]) -> HolidayRange? {
        ranges.first { $0.contains(day) }
    }

    static func isHoliday(_ day: Date, in ranges: [HolidayRange]) -> Bool {
        range(on: day, in: ranges) != nil
    }
}
