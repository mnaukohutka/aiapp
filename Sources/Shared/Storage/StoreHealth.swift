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
        case .fallback: return "Náhradní"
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
    private(set) var storageIssue: StoreIssue?
    private(set) var notice: StoreIssue?
    private(set) var lastError: String?

    /// Trvalý stav úložiště má přednost před běžnou provozní chybou.
    var issue: StoreIssue? { storageIssue ?? notice }

    private init() {}

    func configure(mode: StoreMode, error: Error?) {
        self.mode = mode
        lastError = error?.localizedDescription

        switch mode {
        case .ready:
            storageIssue = nil
        case .fallback:
            storageIssue = StoreIssue(
                title: "Náhradní lokální úložiště",
                message: "Původní data se nepodařilo otevřít a nemusejí zde být dostupná. Zkontroluj volné místo a oprávnění.",
                isCritical: false
            )
        case .memory:
            storageIssue = StoreIssue(
                title: "Data se neukládají",
                message: "Databázi se nepodařilo otevřít. Aplikace běží v dočasném režimu a po zavření se změny ztratí.",
                isCritical: true
            )
        case .unavailable:
            storageIssue = StoreIssue(
                title: "Úložiště není dostupné",
                message: "Databázi se nepodařilo otevřít ani v dočasném režimu. Restartuj aplikaci nebo zkontroluj volné místo.",
                isCritical: true
            )
        }
    }

    func clear() {
        guard storageIssue?.isCritical != true else { return }
        storageIssue = nil
        notice = nil
    }

    func report(title: String, message: String, critical: Bool = false) {
        let next = StoreIssue(title: title, message: message, isCritical: critical)
        if Thread.isMainThread {
            lastError = message
            notice = next
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.lastError = message
                self?.notice = next
            }
        }
    }
}

struct StoreBootstrap {
    let container: ModelContainer?
    let mode: StoreMode
    let error: Error?
}
