import Foundation

/// Prázdniny a státní svátky pro Česko. Počítá se dopředu, nic se neukládá.
enum CzechHolidays {
    static let regions = [
        "Praha",
        "Středočeský",
        "Jihočeský",
        "Plzeňský",
        "Karlovarský",
        "Ústecký",
        "Liberecký",
        "Královéhradecký",
        "Pardubický",
        "Vysočina",
        "Jihomoravský",
        "Olomoucký",
        "Zlínský",
        "Moravskoslezský"
    ]

    struct Entry {
        var name: String
        var iconName: String
        var start: Date
        var end: Date
    }

    static func entries(year: Int) -> [Entry] {
        var result: [Entry] = [
            Entry(
                name: "Letní prázdniny",
                iconName: "sun.max.fill",
                start: day(year, 7, 1),
                end: day(year, 8, 31)
            ),
            Entry(
                name: "Vánoční prázdniny",
                iconName: "gift.fill",
                start: day(year, 12, 23),
                end: day(year + 1, 1, 2)
            ),
            Entry(
                name: "Podzimní prázdniny",
                iconName: "leaf.fill",
                start: day(year, 10, 27),
                end: day(year, 10, 29)
            ),
            Entry(
                name: "Pololetní prázdniny",
                iconName: "snowflake",
                start: halfTermFriday(year),
                end: halfTermFriday(year)
            )
        ]

        let easter = easterSunday(year)
        let thursday = calendar.date(byAdding: .day, value: -3, to: easter) ?? easter
        let friday = calendar.date(byAdding: .day, value: -2, to: easter) ?? easter
        result.append(
            Entry(
                name: "Velikonoční prázdniny",
                iconName: "cross.fill",
                start: thursday,
                end: friday
            )
        )

        let stateHolidays: [(Int, Int, String)] = [
            (1, 1, "Nový rok"),
            (5, 1, "Svátek práce"),
            (5, 8, "Den vítězství"),
            (7, 5, "Cyril a Metoděj"),
            (7, 6, "Jan Hus"),
            (9, 28, "Den české státnosti"),
            (10, 28, "Den vzniku ČSR"),
            (11, 17, "Den boje za svobodu"),
            (12, 24, "Štědrý den"),
            (12, 25, "1. svátek vánoční"),
            (12, 26, "2. svátek vánoční")
        ]
        for item in stateHolidays {
            let date = day(year, item.0, item.1)
            result.append(
                Entry(name: item.2, iconName: "flag.fill", start: date, end: date)
            )
        }
        return result
    }

    /// Pololetní prázdniny: první pátek po konci prvního pololetí (31. leden).
    static func halfTermFriday(_ year: Int) -> Date {
        var date = day(year, 1, 31)
        while calendar.component(.weekday, from: date) != 6 {
            date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
        }
        return date
    }

    /// Velikonoční neděle podle gregoriánského algoritmu.
    static func easterSunday(_ year: Int) -> Date {
        let a = year % 19
        let b = year / 100
        let c = year % 100
        let d = b / 4
        let e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4
        let k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let dayOfMonth = ((h + l - 7 * m + 114) % 31) + 1
        return day(year, month, dayOfMonth)
    }

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return DayMath.startOfDay(calendar.date(from: components) ?? .now)
    }
}
