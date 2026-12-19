import Foundation
import Observation
import SwiftData

enum StoreMode: String {
    case ready
    case fallback
    case memory
    case unavailable

    var title: String {
        switch self {
        case .ready: return "Trvalé"
        case .fallback: return "Záložní"
        case .memory: return "Dočasné"
        case .unavailable: return "Nedostupné"
        }
    }
}

struct StoreIssue: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let isCritical: Bool
}

/// Stav otevření databáze. Aplikace ho zobrazuje, aby uživatel věděl,
/// když se data ukládají mimo hlavní úložiště nebo vůbec.
@Observable
final class StoreHealth {
    static let shared = StoreHealth()

    private(set) var mode: StoreMode = .ready
    private(set) var issue: StoreIssue?
    private(set) var lastError: String?

    private init() {}

    func configure(mode: StoreMode, error: Error?) {
        self.mode = mode
        lastError = error?.localizedDescription

        switch mode {
        case .ready:
            issue = nil
        case .fallback:
            issue = StoreIssue(
                title: "Náhradní úložiště",
                message: "Hlavní databázi se nepodařilo otevřít. Data se ukládají do záložního umístění. Zkontroluj volné místo a oprávnění.",
                isCritical: false
            )
        case .memory:
            issue = StoreIssue(
                title: "Data se neukládají",
                message: "Databázi se nepodařilo otevřít. Aplikace běží v dočasném režimu a po zavření se změny ztratí.",
                isCritical: true
            )
        case .unavailable:
            issue = StoreIssue(
                title: "Úložiště není dostupné",
                message: "Databázi se nepodařilo otevřít ani v dočasném režimu. Restartuj aplikaci nebo zkontroluj volné místo.",
                isCritical: true
            )
        }
    }

    func clear() {
        issue = nil
    }

    func report(title: String, message: String, critical: Bool = false) {
        let next = StoreIssue(title: title, message: message, isCritical: critical)
        if Thread.isMainThread {
            lastError = message
            issue = next
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.lastError = message
                self?.issue = next
            }
        }
    }
}

struct StoreBootstrap {
    let container: ModelContainer?
    let mode: StoreMode
    let error: Error?
}
