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

    /// Okresy podle skupin jarních prázdnin (rozpis MŠMT pro rok 2027).
    static let districtGroups: [(group: Int, districts: [String])] = [
        (1, [
            "Česká Lípa", "Jablonec nad Nisou", "Liberec", "Semily",
            "Havlíčkův Brod", "Jihlava", "Pelhřimov", "Třebíč", "Žďár nad Sázavou",
            "Kladno", "Kolín", "Kutná Hora", "Písek", "Náchod", "Bruntál"
        ]),
        (2, [
            "Mladá Boleslav", "Příbram", "Tábor", "Prachatice", "Strakonice",
            "Ústí nad Labem", "Chomutov", "Most", "Jičín", "Rychnov nad Kněžnou",
            "Olomouc", "Šumperk", "Opava", "Jeseník"
        ]),
        (3, [
            "Benešov", "Beroun", "Rokycany", "České Budějovice", "Český Krumlov",
            "Klatovy", "Trutnov", "Pardubice", "Chrudim", "Svitavy",
            "Ústí nad Orlicí", "Ostrava-město", "Prostějov"
        ]),
        (4, [
            "Praha 1–5", "Blansko", "Brno-město", "Brno-venkov", "Břeclav",
            "Hodonín", "Vyškov", "Znojmo", "Domažlice", "Tachov", "Louny", "Karviná"
        ]),
        (5, [
            "Praha 6–10", "Cheb", "Karlovy Vary", "Sokolov", "Nymburk",
            "Jindřichův Hradec", "Litoměřice", "Děčín", "Přerov", "Frýdek-Místek"
        ]),
        (6, [
            "Kroměříž", "Uherské Hradiště", "Vsetín", "Zlín", "Praha-východ",
            "Praha-západ", "Mělník", "Rakovník", "Plzeň-město", "Plzeň-sever",
            "Plzeň-jih", "Hradec Králové", "Teplice", "Nový Jičín"
        ])
    ]

    static var districts: [String] {
        districtGroups.flatMap(\.districts)
    }

    static func group(for district: String) -> Int? {
        districtGroups.first { $0.districts.contains(district) }?.group
    }

    struct Entry {
        var name: String
        var iconName: String
        var start: Date
        var end: Date
    }

    static func entries(year: Int, district: String = "") -> [Entry] {
        var result = baseEntries(year: year)
        if let group = group(for: district) {
            result.append(springBreak(group: group, year: year))
        }
        return result
    }

    /// Jarní prázdniny: jeden týden od pondělí, skupina se každý rok posouvá o týden.
    static func springBreak(group: Int, year: Int) -> Entry {
        let base = firstMondayOfFebruary(year)
        let shift = positiveModulo(group - 1 + (year - 2027), 6)
        let start = calendar.date(byAdding: .day, value: 7 * shift, to: base) ?? base
        let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
        return Entry(name: "Jarní prázdniny", iconName: "snowflake", start: start, end: end)
    }

    /// První pondělí od 1. února. Odsud se počítá první týden skupiny 1.
    static func firstMondayOfFebruary(_ year: Int) -> Date {
        var date = day(year, 2, 1)
        while calendar.component(.weekday, from: date) != 2 {
            date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
        }
        return date
    }

    private static func positiveModulo(_ value: Int, _ divisor: Int) -> Int {
        ((value % divisor) + divisor) % divisor
    }

    static func baseEntries(year: Int) -> [Entry] {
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
                end: christmasEnd(year)
            ),
            autumnBreak(year),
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
        let easterMonday = calendar.date(byAdding: .day, value: 1, to: easter) ?? easter
        result.append(
            Entry(
                name: "Velikonoční pondělí",
                iconName: "flag.fill",
                start: easterMonday,
                end: easterMonday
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

    /// Ověřené termíny podzimních prázdnin podle MŠMT.
    private static let autumnRanges: [Int: (startMonth: Int, startDay: Int, endMonth: Int, endDay: Int)] = [
        2025: (10, 27, 10, 29),
        2026: (10, 29, 10, 30),
        2027: (10, 27, 10, 29)
    ]

    /// Ověřené konce vánočních prázdnin. Klíč je rok v prosinci.
    private static let christmasEnds: [Int: (year: Int, month: Int, day: Int)] = [
        2025: (2026, 1, 4),
        2026: (2027, 1, 3),
        2027: (2028, 1, 2)
    ]

    /// Podzimní prázdniny. Pro ověřené roky používáme termíny MŠMT.
    static func autumnBreak(_ year: Int) -> Entry {
        let range = autumnRanges[year] ?? (10, 27, 10, 29)
        return Entry(
            name: "Podzimní prázdniny",
            iconName: "leaf.fill",
            start: day(year, range.startMonth, range.startDay),
            end: day(year, range.endMonth, range.endDay)
        )
    }

    /// Vánoční prázdniny. Pro ověřené roky používáme termíny MŠMT;
    /// u ostatních let jde o odhad podle prvního pondělí v lednu.
    static func christmasEnd(_ year: Int) -> Date {
        if let known = christmasEnds[year] {
            return day(known.year, known.month, known.day)
        }
        let january = day(year + 1, 1, 2)
        let monday = nextMonday(onOrAfter: january)
        return calendar.date(byAdding: .day, value: -1, to: monday) ?? january
    }

    private static func nextMonday(onOrAfter date: Date) -> Date {
        var result = date
        while calendar.component(.weekday, from: result) != 2 {
            result = calendar.date(byAdding: .day, value: 1, to: result) ?? result
        }
        return result
    }

    /// Pololetní prázdniny: pátek nejblíž 31. lednu. Když 31. leden
    /// připadne na víkend, jsou prázdniny v pátek před ním.
    static func halfTermFriday(_ year: Int) -> Date {
        var date = day(year, 1, 31)
        let weekday = calendar.component(.weekday, from: date)
        if weekday == 1 {
            date = calendar.date(byAdding: .day, value: -2, to: date) ?? date
        } else if weekday == 7 {
            date = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        } else {
            while calendar.component(.weekday, from: date) != 6 {
                date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            }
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
