import Foundation
import SwiftData
import UserNotifications

final class NotificationScheduler {
    static let shared = NotificationScheduler()

    private let center = UNUserNotificationCenter.current()
    private(set) var isAuthorized = true

    func authorizationStatus() async -> UNAuthorizationStatus {
        let status = await center.notificationSettings().authorizationStatus
        isAuthorized = status == .authorized || status == .provisional || status == .ephemeral
        return status
    }

    /// Znovu načte skutečné oprávnění po návratu ze systémového nastavení.
    func refreshAuthorization() async {
        let status = await authorizationStatus()
        if status == .denied {
            center.removeAllPendingNotificationRequests()
        }
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            isAuthorized = false
            StoreHealth.shared.report(
                title: "Připomínky nejdou zapnout",
                message: error.localizedDescription
            )
            return false
        }
    }

    /// Zeptá se na povolení (jen pokud je potřeba) a přepočítá připomínky.
    func prepare(context: ModelContext, settings: SettingsStore) async {
        let status = await authorizationStatus()
        if status == .notDetermined {
            let granted = await requestAuthorization()
            guard granted else { return }
        } else if status == .denied {
            center.removeAllPendingNotificationRequests()
            return
        }
        reschedule(context: context, settings: settings)
    }

    func reschedule(context: ModelContext, settings: SettingsStore) {
        guard isAuthorized else {
            center.removeAllPendingNotificationRequests()
            return
        }
        let bells: [BellTime]
        let lessons: [TimetableEntry]
        let substitutions: [Substitution]
        let exams: [Exam]
        let homework: [Homework]
        let events: [EventItem]
        let holidays: [Holiday]
        do {
            bells = try context.fetch(FetchDescriptor<BellTime>())
            lessons = try context.fetch(FetchDescriptor<TimetableEntry>())
            substitutions = try context.fetch(FetchDescriptor<Substitution>())
            exams = try context.fetch(FetchDescriptor<Exam>())
            homework = try context.fetch(FetchDescriptor<Homework>())
            events = try context.fetch(FetchDescriptor<EventItem>())
            holidays = try context.fetch(FetchDescriptor<Holiday>())
        } catch {
            StoreHealth.shared.report(
                title: "Připomínky se nepřepočítaly",
                message: error.localizedDescription
            )
            return
        }

        let planned = NotificationPlanner.plan(
            now: .now,
            horizonDays: 14,
            bells: bells.map(\.slot),
            lessons: lessons.map(\.planned),
            substitutions: substitutions.map(\.planned),
            exams: exams.map(\.planned),
            homework: homework.map(\.planned),
            events: events.map(\.planned),
            holidays: holidays.map(\.range),
            preferences: settings.notifications
        )

        center.removeAllPendingNotificationRequests()
        for item in planned {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            let components = DayMath.calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: item.fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)) { error in
                guard let error else { return }
                StoreHealth.shared.report(
                    title: "Připomínku nejde naplánovat",
                    message: error.localizedDescription
                )
            }
        }
    }
}
