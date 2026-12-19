import Foundation
import SwiftData

/// Dopočítá prázdniny z trvalého bydliště a udrží je v databázi.
/// Ručně zadané volno se nemění.
enum HolidaySync {
    static func sync(context: ModelContext, settings: SettingsStore) {
        let enabled = settings.autoHolidays && !settings.residence.isEmpty
        let stored: [Holiday]
        do {
            stored = try context.fetch(FetchDescriptor<Holiday>())
        } catch {
            StoreHealth.shared.report(
                title: "Prázdniny se neaktualizovaly",
                message: error.localizedDescription
            )
            return
        }
        let generated = stored.filter(\.isGenerated)

        guard enabled else {
            for holiday in generated {
                context.delete(holiday)
            }
            if !generated.isEmpty {
                do {
                    try context.save()
                } catch {
                    context.rollback()
                    StoreHealth.shared.report(
                        title: "Prázdniny se neaktualizovaly",
                        message: error.localizedDescription
                    )
                }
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

        var kept = Set(stored.map { key(name: $0.name, start: $0.startDate) })
        for holiday in generated {
            let identifier = key(name: holiday.name, start: holiday.startDate)
            if desired[identifier] == nil {
                context.delete(holiday)
                kept.remove(identifier)
            }
        }

        for (identifier, entry) in desired {
            if let existing = stored.first(where: {
                $0.isGenerated && key(name: $0.name, start: $0.startDate) == identifier
            }) {
                existing.startDate = entry.start
                existing.endDate = entry.end
                existing.iconName = entry.iconName
            } else if !kept.contains(identifier) {
                let holiday = Holiday(
                    name: entry.name,
                    startDate: entry.start,
                    endDate: entry.end,
                    iconName: entry.iconName,
                    isGenerated: true
                )
                context.insert(holiday)
            }
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            StoreHealth.shared.report(
                title: "Prázdniny se neaktualizovaly",
                message: error.localizedDescription
            )
        }
    }

    private static func key(name: String, start: Date) -> String {
        "\(name)-\(Int(DayMath.startOfDay(start).timeIntervalSince1970))"
    }
}
