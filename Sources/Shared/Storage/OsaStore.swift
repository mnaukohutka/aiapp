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

    static func makeContainer() -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, url: storeURL())
        if let container = try? ModelContainer(for: schema, configurations: [configuration]) {
            return container
        }
        let fallback = ModelConfiguration(schema: schema, url: fallbackURL())
        if let container = try? ModelContainer(for: schema, configurations: [fallback]) {
            return container
        }
        let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        // Poslední záchrana: aplikace naběhne, i když je úložiště nedostupné.
        return try! ModelContainer(for: schema, configurations: [memory])
    }

    private static func storeURL() -> URL {
        let base = AppGroup.containerURL ?? applicationSupportURL()
        return base.appending(path: "Osa.store")
    }

    private static func fallbackURL() -> URL {
        applicationSupportURL().appending(path: "Osa.store")
    }

    private static func applicationSupportURL() -> URL {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

/// Naplní prázdné úložiště výchozím zvoněním a volitelně ukázkovými předměty.
enum Seeder {
    @discardableResult
    static func seedBellsIfNeeded(context: ModelContext) -> Bool {
        let existing = (try? context.fetch(FetchDescriptor<BellTime>())) ?? []
        guard existing.isEmpty else { return false }
        for slot in Defaults.bellTimes {
            context.insert(BellTime(period: slot.period, startMinute: slot.startMinute, endMinute: slot.endMinute))
        }
        try? context.save()
        return true
    }

    static func seedStarterSubjects(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Subject>())) ?? []
        guard existing.isEmpty else { return }
        for subject in Defaults.starterSubjects {
            context.insert(Subject(name: subject.name, shortName: subject.shortName, iconName: subject.iconName))
        }
        try? context.save()
    }

    static func resetEverything(context: ModelContext) {
        for subject in (try? context.fetch(FetchDescriptor<Subject>())) ?? [] { context.delete(subject) }
        for bell in (try? context.fetch(FetchDescriptor<BellTime>())) ?? [] { context.delete(bell) }
        for entry in (try? context.fetch(FetchDescriptor<TimetableEntry>())) ?? [] { context.delete(entry) }
        for substitution in (try? context.fetch(FetchDescriptor<Substitution>())) ?? [] { context.delete(substitution) }
        for exam in (try? context.fetch(FetchDescriptor<Exam>())) ?? [] { context.delete(exam) }
        for homework in (try? context.fetch(FetchDescriptor<Homework>())) ?? [] { context.delete(homework) }
        for event in (try? context.fetch(FetchDescriptor<EventItem>())) ?? [] { context.delete(event) }
        for holiday in (try? context.fetch(FetchDescriptor<Holiday>())) ?? [] { context.delete(holiday) }
        try? context.save()
        seedBellsIfNeeded(context: context)
    }
}
