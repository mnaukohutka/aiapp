import SwiftUI
import UIKit
import SwiftData
import UserNotifications

struct NotificationSettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var context

    @State private var status: UNAuthorizationStatus = .notDetermined

    private var preferences: NotificationPreferences { settings.notifications }

    var body: some View {
        Form {
            Section {
                HStack {
                    Label("Povolení", systemImage: "bell.badge")
                    Spacer()
                    Text(statusTitle)
                        .foregroundStyle(.secondary)
                }
                if status == .denied {
                    Button("Otevřít nastavení systému") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
            } footer: {
                Text("Připomínky se plánují na 14 dní dopředu a obnovují se při otevření aplikace.")
            }

            Section("Písemka") {
                ReminderRuleEditor(rule: ruleBinding(\.exam))
            }

            Section("Domácí úkol") {
                ReminderRuleEditor(rule: ruleBinding(\.homework))
            }

            Section("Vyučovací hodina") {
                Toggle("Připomínat hodiny", isOn: boolBinding(\.lessonEnabled))
                if preferences.lessonEnabled {
                    Stepper(
                        "\(preferences.lessonLeadMinutes) minut před začátkem",
                        value: intBinding(\.lessonLeadMinutes),
                        in: 5...60,
                        step: 5
                    )
                }
            }

            Section("Událost") {
                Toggle("Připomínat události", isOn: boolBinding(\.eventEnabled))
                if preferences.eventEnabled {
                    Stepper(
                        "\(preferences.eventLeadMinutes) minut před začátkem",
                        value: intBinding(\.eventLeadMinutes),
                        in: 5...60,
                        step: 5
                    )
                }
            }

            Section {
                Button("Přepočítat připomínky") {
                    NotificationScheduler.shared.reschedule(context: context, settings: settings)
                    Haptics.success()
                }
            }
        }
        .navigationTitle("Připomínky")
        .task {
            status = await NotificationScheduler.shared.authorizationStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            Task {
                status = await NotificationScheduler.shared.authorizationStatus()
            }
        }
        .onChange(of: settings.notifications) { _, _ in
            NotificationScheduler.shared.reschedule(context: context, settings: settings)
        }
    }

    private var statusTitle: String {
        switch status {
        case .authorized, .provisional, .ephemeral: return "Povoleno"
        case .denied: return "Zakázáno"
        default: return "Neznámé"
        }
    }

    private func ruleBinding(_ keyPath: WritableKeyPath<NotificationPreferences, ReminderRule>) -> Binding<ReminderRule> {
        Binding(
            get: { settings.notifications[keyPath: keyPath] },
            set: { value in
                settings.updateNotifications { $0[keyPath: keyPath] = value }
            }
        )
    }

    private func boolBinding(_ keyPath: WritableKeyPath<NotificationPreferences, Bool>) -> Binding<Bool> {
        Binding(
            get: { settings.notifications[keyPath: keyPath] },
            set: { value in
                settings.updateNotifications { $0[keyPath: keyPath] = value }
            }
        )
    }

    private func intBinding(_ keyPath: WritableKeyPath<NotificationPreferences, Int>) -> Binding<Int> {
        Binding(
            get: { settings.notifications[keyPath: keyPath] },
            set: { value in
                settings.updateNotifications { $0[keyPath: keyPath] = value }
            }
        )
    }
}

struct ReminderRuleEditor: View {
    @Binding var rule: ReminderRule

    var body: some View {
        Toggle("Víkend předem", isOn: $rule.weekendBefore)
        Toggle("Den předem", isOn: $rule.dayBefore)
        if rule.dayBefore {
            Picker("Čas den předem", selection: $rule.returnMode) {
                ForEach(ReturnTimeMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            if rule.returnMode == .fixed {
                DatePicker(
                    "V kolik",
                    selection: Binding.minutes($rule.fixedMinutes),
                    displayedComponents: .hourAndMinute
                )
            }
        }
    }
}
