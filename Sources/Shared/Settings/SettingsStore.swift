import Foundation
import Observation

/// Čtyři rychlé akce tlačítka „+“.
enum QuickActionKind: String, Codable, CaseIterable, Identifiable {
    case substitution
    case homework
    case exam
    case event

    var id: String { rawValue }

    var title: String {
        switch self {
        case .substitution: return "Suplování"
        case .homework: return "Domácí úkol"
        case .exam: return "Písemka"
        case .event: return "Událost"
        }
    }

    var iconName: String {
        switch self {
        case .substitution: return "person.crop.circle.badge.exclamationmark"
        case .homework: return "clock.badge.checkmark"
        case .exam: return "exclamationmark.circle.fill"
        case .event: return "sparkles"
        }
    }
}

/// Kdy poslat připomínku den předem.
enum ReturnTimeMode: String, Codable, CaseIterable, Identifiable {
    /// Pevný čas, např. 15:30.
    case fixed
    /// Podle konce poslední hodiny v daný den.
    case afterSchool

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fixed: return "Pevný čas"
        case .afterSchool: return "Po návratu ze školy"
        }
    }
}

struct ReminderRule: Codable, Equatable {
    var weekendBefore: Bool = true
    var dayBefore: Bool = true
    var returnMode: ReturnTimeMode = .afterSchool
    var fixedMinutes: Int = 15 * 60 + 30

    init(
        weekendBefore: Bool = true,
        dayBefore: Bool = true,
        returnMode: ReturnTimeMode = .afterSchool,
        fixedMinutes: Int = 15 * 60 + 30
    ) {
        self.weekendBefore = weekendBefore
        self.dayBefore = dayBefore
        self.returnMode = returnMode
        self.fixedMinutes = fixedMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weekendBefore = try container.decodeIfPresent(Bool.self, forKey: .weekendBefore) ?? true
        dayBefore = try container.decodeIfPresent(Bool.self, forKey: .dayBefore) ?? true
        returnMode = try container.decodeIfPresent(ReturnTimeMode.self, forKey: .returnMode) ?? .afterSchool
        fixedMinutes = try container.decodeIfPresent(Int.self, forKey: .fixedMinutes) ?? 15 * 60 + 30
    }
}

struct NotificationPreferences: Codable, Equatable {
    var exam: ReminderRule = ReminderRule()
    var homework: ReminderRule = ReminderRule()
    var lessonEnabled: Bool = true
    var lessonLeadMinutes: Int = 10
    var eventEnabled: Bool = true
    var eventLeadMinutes: Int = 15

    init(
        exam: ReminderRule = ReminderRule(),
        homework: ReminderRule = ReminderRule(),
        lessonEnabled: Bool = true,
        lessonLeadMinutes: Int = 10,
        eventEnabled: Bool = true,
        eventLeadMinutes: Int = 15
    ) {
        self.exam = exam
        self.homework = homework
        self.lessonEnabled = lessonEnabled
        self.lessonLeadMinutes = lessonLeadMinutes
        self.eventEnabled = eventEnabled
        self.eventLeadMinutes = eventLeadMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        exam = try container.decodeIfPresent(ReminderRule.self, forKey: .exam) ?? ReminderRule()
        homework = try container.decodeIfPresent(ReminderRule.self, forKey: .homework) ?? ReminderRule()
        lessonEnabled = try container.decodeIfPresent(Bool.self, forKey: .lessonEnabled) ?? true
        lessonLeadMinutes = try container.decodeIfPresent(Int.self, forKey: .lessonLeadMinutes) ?? 10
        eventEnabled = try container.decodeIfPresent(Bool.self, forKey: .eventEnabled) ?? true
        eventLeadMinutes = try container.decodeIfPresent(Int.self, forKey: .eventLeadMinutes) ?? 15
    }
}

struct FocusPreferences: Codable, Equatable {
    /// Rodičovský výběr aplikací a kategorií pro Screen Time.
    var selectionData: Data?
    var studyMinutes: Int = 25
    var focusMinutes: Int = 25

    init(
        selectionData: Data? = nil,
        studyMinutes: Int = 25,
        focusMinutes: Int = 25
    ) {
        self.selectionData = selectionData
        self.studyMinutes = studyMinutes
        self.focusMinutes = focusMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        selectionData = try container.decodeIfPresent(Data.self, forKey: .selectionData)
        studyMinutes = try container.decodeIfPresent(Int.self, forKey: .studyMinutes) ?? 25
        focusMinutes = try container.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? 25
    }
}

struct SettingsState: Codable, Equatable {
    var accentHex: String = "#0091FF"
    var useShortNames: Bool = false
    var longPressAction: QuickActionKind = .homework
    var didFinishOnboarding: Bool = false
    var notifications: NotificationPreferences = NotificationPreferences()
    /// Trvalé bydliště. Prázdniny se počítají jen pro Česko.
    var residence: String = ""
    var autoHolidays: Bool = true
    var focus: FocusPreferences = FocusPreferences()

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        accentHex = try container.decodeIfPresent(String.self, forKey: .accentHex) ?? "#0091FF"
        useShortNames = try container.decodeIfPresent(Bool.self, forKey: .useShortNames) ?? false
        longPressAction = try container.decodeIfPresent(QuickActionKind.self, forKey: .longPressAction) ?? .homework
        didFinishOnboarding = try container.decodeIfPresent(Bool.self, forKey: .didFinishOnboarding) ?? false
        notifications = try container.decodeIfPresent(NotificationPreferences.self, forKey: .notifications)
            ?? NotificationPreferences()
        residence = try container.decodeIfPresent(String.self, forKey: .residence) ?? ""
        autoHolidays = try container.decodeIfPresent(Bool.self, forKey: .autoHolidays) ?? true
        focus = try container.decodeIfPresent(FocusPreferences.self, forKey: .focus) ?? FocusPreferences()
    }
}

/// Uživatelská nastavení uložená ve sdíleném úložišti (app group).
@Observable
final class SettingsStore {
    static let shared = SettingsStore()

    private static let storageKey = "osa.settings.v1"
    private let defaults: UserDefaults
    private(set) var state: SettingsState

    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(SettingsState.self, from: data) {
            state = decoded
        } else {
            state = SettingsState()
        }
    }

    func update(_ mutate: (inout SettingsState) -> Void) {
        var copy = state
        mutate(&copy)
        guard copy != state else { return }
        state = copy
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    // MARK: - Zkratky

    var accent: PaletteColor { Palette.color(hex: state.accentHex) }
    var useShortNames: Bool { state.useShortNames }
    var longPressAction: QuickActionKind { state.longPressAction }
    var notifications: NotificationPreferences { state.notifications }
    var didFinishOnboarding: Bool { state.didFinishOnboarding }
    var residence: String { state.residence }
    var autoHolidays: Bool { state.autoHolidays }
    var focus: FocusPreferences { state.focus }

    func setAccent(_ hex: String) {
        update { $0.accentHex = hex }
    }

    func setUseShortNames(_ value: Bool) {
        update { $0.useShortNames = value }
    }

    func setLongPressAction(_ action: QuickActionKind) {
        update { $0.longPressAction = action }
    }

    func setDidFinishOnboarding(_ value: Bool) {
        update { $0.didFinishOnboarding = value }
    }

    func setResidence(_ value: String) {
        update { $0.residence = value }
    }

    func setAutoHolidays(_ value: Bool) {
        update { $0.autoHolidays = value }
    }

    func updateNotifications(_ mutate: (inout NotificationPreferences) -> Void) {
        update { state in
            var preferences = state.notifications
            mutate(&preferences)
            state.notifications = preferences
        }
    }

    func updateFocus(_ mutate: (inout FocusPreferences) -> Void) {
        update { state in
            var preferences = state.focus
            mutate(&preferences)
            state.focus = preferences
        }
    }
}
