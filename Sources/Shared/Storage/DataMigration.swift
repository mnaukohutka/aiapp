import Foundation
import SwiftData

/// Doplnění vazeb u dat vytvořených staršími verzemi. Názvy zůstávají
/// zálohou pro případ, že předmět už neexistuje.
enum DataMigration {
    /// Starší úložiště mohla dostat u nové vlastnosti stejnou výchozí hodnotu.
    /// Každý záznam proto dostane vlastní UUID.
    static func ensureUniqueUUIDs(context: ModelContext) throws {
        var changed = false

        func dedupe<T: PersistentModel>(
            _ records: [T],
            get: (T) -> UUID,
            set: (T, UUID) -> Void
        ) {
            var seen = Set<UUID>()
            for record in records {
                let identifier = get(record)
                if seen.insert(identifier).inserted { continue }
                let replacement = UUID()
                set(record, replacement)
                seen.insert(replacement)
                changed = true
            }
        }

        dedupe(try context.fetch(FetchDescriptor<Subject>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<BellTime>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<TimetableEntry>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<Substitution>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<Exam>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<Homework>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<EventItem>())) { $0.uuid } set: { $0.uuid = $1 }
        dedupe(try context.fetch(FetchDescriptor<Holiday>())) { $0.uuid } set: { $0.uuid = $1 }

        if changed {
            do {
                try context.save()
            } catch {
                context.rollback()
                throw error
            }
        }
    }

    static func backfillSubjectIDs(context: ModelContext) throws {
        let subjects = try context.fetch(FetchDescriptor<Subject>())
        guard !subjects.isEmpty else { return }

        var byName: [String: UUID] = [:]
        for subject in subjects {
            byName[Palette.normalized(subject.name)] = subject.uuid
        }

        var changed = false
        func match(_ name: String) -> UUID? {
            byName[Palette.normalized(name)]
        }

        for entry in try context.fetch(FetchDescriptor<TimetableEntry>()) where entry.subjectID == nil {
            if let id = match(entry.subjectName) {
                entry.subjectID = id
                changed = true
            }
        }
        for substitution in try context.fetch(FetchDescriptor<Substitution>()) where substitution.subjectID == nil {
            if let id = match(substitution.subjectName) {
                substitution.subjectID = id
                changed = true
            }
        }
        for exam in try context.fetch(FetchDescriptor<Exam>()) where exam.subjectID == nil {
            if let id = match(exam.subjectName) {
                exam.subjectID = id
                changed = true
            }
        }
        for task in try context.fetch(FetchDescriptor<Homework>()) where task.subjectID == nil {
            if let id = match(task.subjectName) {
                task.subjectID = id
                changed = true
            }
        }

        if changed {
            do {
                try context.save()
            } catch {
                context.rollback()
                throw error
            }
        }
    }

    /// Po přejmenování předmětu sjednotí názvy ve všech navázaných záznamech.
    static func renameSubject(
        _ subject: Subject,
        from oldName: String,
        to newName: String,
        newShort: String? = nil,
        context: ModelContext
    ) throws {
        let id = subject.uuid
        let oldKey = Palette.normalized(oldName)
        func matches(_ recordName: String, _ recordID: UUID?) -> Bool {
            recordID == id || (recordID == nil && Palette.normalized(recordName) == oldKey)
        }

        for entry in try context.fetch(FetchDescriptor<TimetableEntry>())
        where matches(entry.subjectName, entry.subjectID) {
            entry.subjectName = newName
            if let newShort { entry.subjectShort = newShort }
            entry.subjectID = id
        }
        for substitution in try context.fetch(FetchDescriptor<Substitution>())
        where matches(substitution.subjectName, substitution.subjectID) {
            substitution.subjectName = newName
            if let newShort { substitution.subjectShort = newShort }
            substitution.subjectID = id
        }
        for exam in try context.fetch(FetchDescriptor<Exam>())
        where matches(exam.subjectName, exam.subjectID) {
            exam.subjectName = newName
            if let newShort { exam.subjectShort = newShort }
            exam.subjectID = id
        }
        for task in try context.fetch(FetchDescriptor<Homework>())
        where matches(task.subjectName, task.subjectID) {
            task.subjectName = newName
            if let newShort { task.subjectShort = newShort }
            task.subjectID = id
        }
    }
}
