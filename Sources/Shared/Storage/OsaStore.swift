import Foundation
import SwiftData

enum AppGroup {
    static let identifier = "group.com.osa.app"

    /// Bez podepsaného app group (např. u nepodepsané bety) padáme na standardní úložiště.
    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }
}

enum OsaStore {
    static let schema = Schema([
        Subject.self,
        BellTime.self,
        TimetableEntry.self,
        Substitution.self,
        Exam.self,
        Homework.self,
        EventItem.self,
        Holiday.self
    ])

    static func bootstrap() -> StoreBootstrap {
        var firstError: Error?

        do {
            let url = try storeURL()
            let container = try container(url: url)
            return StoreBootstrap(container: container, mode: .ready, error: nil)
        } catch {
            firstError = error
        }

        do {
            let url = try fallbackURL()
            let container = try container(url: url)
            return StoreBootstrap(container: container, mode: .fallback, error: firstError)
        } catch {
            firstError = error
        }

        do {
            let container = try container(url: nil, memoryOnly: true)
            return StoreBootstrap(container: container, mode: .memory, error: firstError)
        } catch {
            return StoreBootstrap(container: nil, mode: .unavailable, error: error)
        }
    }

    private static func container(url: URL?, memoryOnly: Bool = false) throws -> ModelContainer {
        let configuration = url.map {
            ModelConfiguration(schema: schema, url: $0)
        } ?? ModelConfiguration(schema: schema, isStoredInMemoryOnly: memoryOnly)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private static func storeURL() throws -> URL {
        let base: URL
        if let shared = AppGroup.containerURL {
            base = shared
        } else {
            base = try applicationSupportURL()
        }
        return base.appending(path: "Osa.store")
    }

    private static func fallbackURL() throws -> URL {
        try applicationSupportURL().appending(path: "Osa.store")
    }

    private static func applicationSupportURL() throws -> URL {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

/// Naplní prázdné úložiště výchozím zvoněním a volitelně ukázkovými předměty.
enum Seeder {
    @discardableResult
    static func seedBellsIfNeeded(context: ModelContext) throws -> Bool {
        let existing = try context.fetch(FetchDescriptor<BellTime>())
        guard existing.isEmpty else { return false }
        try FormSave.perform(context) {
            for slot in Defaults.bellTimes {
                context.insert(BellTime(period: slot.period, startMinute: slot.startMinute, endMinute: slot.endMinute))
            }
        }
        return true
    }

    static func seedStarterSubjects(context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<Subject>())
        guard existing.isEmpty else { return }
        try FormSave.perform(context) {
            for subject in Defaults.starterSubjects {
                context.insert(Subject(name: subject.name, shortName: subject.shortName, iconName: subject.iconName))
            }
        }
    }

    static func resetEverything(context: ModelContext) throws {
        let subjects = try context.fetch(FetchDescriptor<Subject>())
        let bells = try context.fetch(FetchDescriptor<BellTime>())
        let entries = try context.fetch(FetchDescriptor<TimetableEntry>())
        let substitutions = try context.fetch(FetchDescriptor<Substitution>())
        let exams = try context.fetch(FetchDescriptor<Exam>())
        let homework = try context.fetch(FetchDescriptor<Homework>())
        let events = try context.fetch(FetchDescriptor<EventItem>())
        let holidays = try context.fetch(FetchDescriptor<Holiday>())
        try FormSave.perform(context) {
            for record in subjects { context.delete(record) }
            for record in bells { context.delete(record) }
            for record in entries { context.delete(record) }
            for record in substitutions { context.delete(record) }
            for record in exams { context.delete(record) }
            for record in homework { context.delete(record) }
            for record in events { context.delete(record) }
            for record in holidays { context.delete(record) }
            for slot in Defaults.bellTimes {
                context.insert(BellTime(period: slot.period, startMinute: slot.startMinute, endMinute: slot.endMinute))
            }
        }
    }
}
