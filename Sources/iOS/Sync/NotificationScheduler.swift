import Foundation
import SwiftData
import UserNotifications

final class NotificationScheduler {
    static let shared = NotificationScheduler()

    private let center = UNUserNotificationCenter.current()

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Zeptá se na povolení (jen pokud je potřeba) a přepočítá připomínky.
    func prepare(context: ModelContext, settings: SettingsStore) async {
        let status = await authorizationStatus()
        if status == .notDetermined {
            await requestAuthorization()
        }
        reschedule(context: context, settings: settings)
    }

    func reschedule(context: ModelContext, settings: SettingsStore) {
        let bells = (try? context.fetch(FetchDescriptor<BellTime>())) ?? []
        let lessons = (try? context.fetch(FetchDescriptor<TimetableEntry>())) ?? []
        let substitutions = (try? context.fetch(FetchDescriptor<Substitution>())) ?? []
        let exams = (try? context.fetch(FetchDescriptor<Exam>())) ?? []
        let homework = (try? context.fetch(FetchDescriptor<Homework>())) ?? []
        let events = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
        let holidays = (try? context.fetch(FetchDescriptor<Holiday>())) ?? []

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
            center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)) { _ in }
        }
    }
}
