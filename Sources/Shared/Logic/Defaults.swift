import Foundation

enum Defaults {
    /// Vzor českého zvonění. Uživatel si ho v onboardingu jen upraví.
    static let bellTimes: [BellSlot] = [
        BellSlot(period: 0, startMinute: 7 * 60, endMinute: 7 * 60 + 45),
        BellSlot(period: 1, startMinute: 8 * 60, endMinute: 8 * 60 + 45),
        BellSlot(period: 2, startMinute: 8 * 60 + 55, endMinute: 9 * 60 + 40),
        BellSlot(period: 3, startMinute: 10 * 60, endMinute: 10 * 60 + 45),
        BellSlot(period: 4, startMinute: 10 * 60 + 55, endMinute: 11 * 60 + 40),
        BellSlot(period: 5, startMinute: 11 * 60 + 50, endMinute: 12 * 60 + 35),
        BellSlot(period: 6, startMinute: 12 * 60 + 45, endMinute: 13 * 60 + 30),
        BellSlot(period: 7, startMinute: 13 * 60 + 40, endMinute: 14 * 60 + 25),
        BellSlot(period: 8, startMinute: 14 * 60 + 35, endMinute: 15 * 60 + 20)
    ]

    struct StarterSubject {
        let name: String
        let shortName: String
        let iconName: String
    }

    static let starterSubjects: [StarterSubject] = [
        StarterSubject(name: "Matematika", shortName: "MAT", iconName: "function"),
        StarterSubject(name: "Čeština", shortName: "ČJ", iconName: "text.book.closed.fill"),
        StarterSubject(name: "Angličtina", shortName: "AJ", iconName: "character.bubble.fill"),
        StarterSubject(name: "Fyzika", shortName: "FYZ", iconName: "atom"),
        StarterSubject(name: "Chemie", shortName: "CHE", iconName: "flask.fill"),
        StarterSubject(name: "Dějepis", shortName: "DĚJ", iconName: "building.columns.fill"),
        StarterSubject(name: "Zeměpis", shortName: "ZEM", iconName: "globe.europe.africa.fill"),
        StarterSubject(name: "Biologie", shortName: "BIO", iconName: "leaf.fill"),
        StarterSubject(name: "Tělocvik", shortName: "TV", iconName: "figure.run"),
        StarterSubject(name: "Informatika", shortName: "INF", iconName: "desktopcomputer")
    ]

    static let repeatOptions: [(weeks: Int, title: String)] = [
        (1, "Každý týden"),
        (2, "Každé 2 týdny"),
        (3, "Každé 3 týdny"),
        (4, "Každé 4 týdny"),
        (6, "Každých 6 týdnů"),
        (8, "Každých 8 týdnů"),
        (12, "Každých 12 týdnů")
    ]

    /// Volba „vlastní“ v pickerech opakování.
    static let customRepeatTag = -1

    static func repeatTitle(_ weeks: Int) -> String {
        if weeks == 1 { return "Každý týden" }
        if let preset = repeatOptions.first(where: { $0.weeks == weeks }) {
            return preset.title
        }
        return "Každých \(weeks) týdnů"
    }

    struct EventRepeatOption: Identifiable, Hashable {
        let id: String
        let title: String
        let days: Int
        let weeks: Int

        static let noRepeat = EventRepeatOption(id: "none", title: "Neopakovat", days: 0, weeks: 0)
    }

    static let eventRepeatOptions: [EventRepeatOption] = [
        .noRepeat,
        EventRepeatOption(id: "daily", title: "Každý den", days: 1, weeks: 0),
        EventRepeatOption(id: "weekly", title: "Každý týden", days: 0, weeks: 1),
        EventRepeatOption(id: "biweekly", title: "Každé 2 týdny", days: 0, weeks: 2),
        EventRepeatOption(id: "triweekly", title: "Každé 3 týdny", days: 0, weeks: 3),
        EventRepeatOption(id: "quadweekly", title: "Každé 4 týdny", days: 0, weeks: 4),
        EventRepeatOption(id: "sixweekly", title: "Každých 6 týdnů", days: 0, weeks: 6),
        EventRepeatOption(id: "eightweekly", title: "Každých 8 týdnů", days: 0, weeks: 8),
        EventRepeatOption(id: "twelveweekly", title: "Každých 12 týdnů", days: 0, weeks: 12)
    ]

    static func eventRepeatOption(days: Int, weeks: Int) -> EventRepeatOption {
        eventRepeatOptions.first { $0.days == days && $0.weeks == weeks } ?? .noRepeat
    }
}
