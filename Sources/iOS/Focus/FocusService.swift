#if FOCUS_MODE
import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity
import Observation

enum FocusKind: String, Codable {
    case study
    case focus

    var title: String {
        switch self {
        case .study: return "Režim učení"
        case .focus: return "Režim soustředění"
        }
    }

    var actionTitle: String {
        switch self {
        case .study: return "Učit se"
        case .focus: return "Soustředit se"
        }
    }

    var iconName: String {
        switch self {
        case .study: return "brain.head.profile"
        case .focus: return "timer"
        }
    }
}

enum FocusError: LocalizedError {
    case notAuthorized
    case noApps
    case invalidDuration
    case crossesMidnight
    case unavailable
    case schedulingFailed(String)

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Povol Ose přístup ke Screen Time v Nastavení → Režim učení."
        case .noApps:
            return "Nejdřív v Nastavení → Režim učení vyber aplikace, které se mají zablokovat."
        case .invalidDuration:
            return "Režim musí trvat alespoň 15 minut. Kratší interval Screen Time nepodporuje."
        case .crossesMidnight:
            return "Režim musí skončit do půlnoci. Zvol kratší dobu."
        case .unavailable:
            return "Tato verze Osa není sestavená s oprávněním Screen Time. Použij build OsaFocus se schváleným Family Controls."
        case .schedulingFailed(let message):
            return "Režim se nepodařilo spustit. \(message)"
        }
    }
}

private struct FocusSessionRecord: Codable {
    var kind: FocusKind
    var title: String
    var start: Date
    var end: Date
}

@MainActor
@Observable
final class FocusService {
    static let shared = FocusService()
    static let storeName = ManagedSettingsStore.Name("osa.focus.store")
    static let activityName = DeviceActivityName("osa.focus.activity")

    #if FOCUS_MODE
    static let isFocusBuild = true
    #else
    static let isFocusBuild = false
    #endif

    private static let sessionKey = "osa.focus.session"
    private let defaults: UserDefaults
    private let store: ManagedSettingsStore
    private let center: DeviceActivityCenter

    private(set) var authorizationStatus: AuthorizationStatus
    private(set) var isActive = false
    private(set) var activeKind: FocusKind?
    private(set) var activeTitle = ""
    private(set) var endDate: Date?
    private(set) var lastError: String?

    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
        store = ManagedSettingsStore(named: Self.storeName)
        center = DeviceActivityCenter()
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
        restore()
    }

    var selectedAppCount: Int {
        guard let selection = loadSelection() else { return 0 }
        return selection.applicationTokens.count
            + selection.categoryTokens.count
            + selection.webDomainTokens.count
    }

    var authorizationText: String {
        switch authorizationStatus {
        case .approved: return "Povoleno"
        case .denied: return "Zamítnuto"
        case .notDetermined: return "Nepovoleno"
        @unknown default: return "Neznámé"
        }
    }

    var remainingText: String {
        guard let endDate else { return "" }
        let seconds = max(0, Int(endDate.timeIntervalSinceNow))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }

    func saveSelection(_ selection: FamilyActivitySelection) {
        guard let data = try? JSONEncoder().encode(selection) else { return }
        SettingsStore.shared.updateFocus { $0.selectionData = data }
    }

    func loadSelection() -> FamilyActivitySelection? {
        guard let data = SettingsStore.shared.focus.selectionData else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }

    func start(kind: FocusKind, title: String, minutes: Int) async throws {
        guard Self.isFocusBuild else { throw FocusError.unavailable }
        guard minutes >= FocusLimits.minimumMinutes else { throw FocusError.invalidDuration }
        if authorizationStatus != .approved {
            await requestAuthorization()
        }
        guard authorizationStatus == .approved else { throw FocusError.notAuthorized }
        guard let selection = loadSelection(), selectedAppCount > 0 else {
            throw FocusError.noApps
        }

        let start = Date.now
        guard let end = DayMath.calendar.date(byAdding: .minute, value: minutes, to: start) else {
            throw FocusError.invalidDuration
        }
        guard DayMath.calendar.isDate(start, inSameDayAs: end) else {
            throw FocusError.crossesMidnight
        }

        stopMonitoringAndClear()

        let schedule = DeviceActivitySchedule(
            intervalStart: DayMath.calendar.dateComponents([.hour, .minute], from: start),
            intervalEnd: DayMath.calendar.dateComponents([.hour, .minute], from: end),
            repeats: false
        )

        do {
            try center.startMonitoring(Self.activityName, during: schedule)
        } catch {
            throw FocusError.schedulingFailed(error.localizedDescription)
        }

        applyShield(selection)
        let record = FocusSessionRecord(kind: kind, title: title, start: start, end: end)
        if let data = try? JSONEncoder().encode(record) {
            defaults.set(data, forKey: Self.sessionKey)
        }
        activeKind = kind
        activeTitle = title
        endDate = end
        isActive = true
        lastError = nil
    }

    func stop() {
        stopMonitoringAndClear()
        defaults.removeObject(forKey: Self.sessionKey)
        activeKind = nil
        activeTitle = ""
        endDate = nil
        isActive = false
    }

    func tick() {
        guard isActive, let endDate, endDate <= .now else { return }
        stop()
    }

    private func restore() {
        guard let data = defaults.data(forKey: Self.sessionKey),
              let record = try? JSONDecoder().decode(FocusSessionRecord.self, from: data) else {
            return
        }
        guard record.end > .now else {
            stopMonitoringAndClear()
            defaults.removeObject(forKey: Self.sessionKey)
            return
        }
        activeKind = record.kind
        activeTitle = record.title
        endDate = record.end
        isActive = true
        if let selection = loadSelection() {
            applyShield(selection)
        }
    }

    private func applyShield(_ selection: FamilyActivitySelection) {
        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil
            : selection.webDomainTokens
    }

    private func stopMonitoringAndClear() {
        center.stopMonitoring([Self.activityName])
        store.clearAllSettings()
    }
}
#endif
