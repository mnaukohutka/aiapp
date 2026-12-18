import Foundation
import SwiftData

/// Dopočítá prázdniny z trvalého bydliště a udrží je v databázi.
/// Ručně zadané volno se nemění.
enum HolidaySync {
    static func sync(context: ModelContext, settings: SettingsStore) {
        let enabled = settings.autoHolidays && !settings.residence.isEmpty
        let stored = (try? context.fetch(FetchDescriptor<Holiday>())) ?? []
        let generated = stored.filter(\.isGenerated)

        guard enabled else {
            for holiday in generated {
                context.delete(holiday)
            }
            if !generated.isEmpty {
                try? context.save()
            }
            return
        }

        let year = Calendar.current.component(.year, from: .now)
        var desired: [String: CzechHolidays.Entry] = [:]
        for value in (year - 1)...(year + 2) {
            for entry in CzechHolidays.entries(year: value, district: settings.residence) {
                desired[key(name: entry.name, start: entry.start)] = entry
            }
        }

        var kept = Set<String>()
        for holiday in generated {
            let identifier = key(name: holiday.name, start: holiday.startDate)
            if desired[identifier] == nil {
                context.delete(holiday)
            } else {
                kept.insert(identifier)
            }
        }

        for (identifier, entry) in desired where !kept.contains(identifier) {
            let holiday = Holiday(
                name: entry.name,
                startDate: entry.start,
                endDate: entry.end,
                iconName: entry.iconName,
                isGenerated: true
            )
            context.insert(holiday)
        }

        try? context.save()
    }

    private static func key(name: String, start: Date) -> String {
        "\(name)-\(Int(DayMath.startOfDay(start).timeIntervalSince1970))"
    }
}
