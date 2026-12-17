import Foundation
import SwiftData
import WatchConnectivity

/// Posílá zjednodušený snímek rozvrhu do Apple Watch.
final class WatchSyncService: NSObject, WCSessionDelegate {
    static let shared = WatchSyncService()

    private var isActivated = false

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        if !isActivated {
            isActivated = true
            session.activate()
        }
    }

    func send(context: ModelContext, settings: SettingsStore) {
        guard WCSession.isSupported() else { return }
        activate()
        let session = WCSession.default

        let bells = (try? context.fetch(FetchDescriptor<BellTime>())) ?? []
        let lessons = (try? context.fetch(FetchDescriptor<TimetableEntry>())) ?? []
        let substitutions = (try? context.fetch(FetchDescriptor<Substitution>())) ?? []
        let exams = (try? context.fetch(FetchDescriptor<Exam>())) ?? []
        let homework = (try? context.fetch(FetchDescriptor<Homework>())) ?? []
        let events = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
        let holidays = (try? context.fetch(FetchDescriptor<Holiday>())) ?? []

        let snapshot = WatchSnapshot.build(
            now: .now,
            days: 7,
            bells: bells.map(\.slot),
            lessons: lessons.map(\.planned),
            substitutions: substitutions.map(\.planned),
            exams: exams.map(\.planned),
            homework: homework.map(\.planned),
            events: events.map(\.planned),
            holidays: holidays.map(\.range),
            useShortNames: settings.useShortNames
        )

        guard let data = snapshot.encoded else { return }
        try? session.updateApplicationContext(["snapshot": data])
        if session.isReachable {
            session.sendMessage(["snapshot": data], replyHandler: nil, errorHandler: nil)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
