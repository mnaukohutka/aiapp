import Foundation
import SwiftData

enum FormSaveError: LocalizedError {
    case missingPeriod
    case emptySubject
    case emptyTitle
    case invalidTimeRange
    case duplicateSubject(String)
    case duplicatePeriod(Int)
    case usedBellPeriod(Int)
    case overlappingLesson(String)
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingPeriod:
            return "Vyber hodinu, do které záznam patří."
        case .emptySubject:
            return "Vyber nebo napiš předmět."
        case .emptyTitle:
            return "Zadej název."
        case .invalidTimeRange:
            return "Konec musí být po začátku."
        case .duplicateSubject(let name):
            return "Předmět „\(name)“ už existuje. Zvol jiný název."
        case .duplicatePeriod(let period):
            return "Hodina \(period) už má nastavený čas zvonění."
        case .usedBellPeriod(let period):
            return "Hodinu \(period) používá rozvrh, suplování, písemka nebo úkol. Nejdřív změň číslo u těchto záznamů, nebo zvonění nech být."
        case .overlappingLesson(let detail):
            return "Tato hodina koliduje s jinou hodinou v rozvrhu: \(detail)."
        case .saveFailed(let message):
            return "Změny se nepodařilo uložit. \(message)"
        }
    }
}

enum FormSave {
    /// Provede změny a uloží je. Při chybě vrátí databázi do stavu před změnou,
    /// aby se při dalším pokusu nevytvořily duplicitní záznamy.
    static func perform(_ context: ModelContext, _ changes: () throws -> Void) throws {
        do {
            try changes()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Pro drobné změny, které nemají vlastní formulář. Chybu vypíše banner.
    @discardableResult
    static func saveReporting(
        _ context: ModelContext,
        title: String = "Změnu se nepodařilo uložit"
    ) -> Bool {
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            StoreHealth.shared.report(title: title, message: error.localizedDescription)
            return false
        }
    }
}
