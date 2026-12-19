import Foundation
import SwiftData
import WatchConnectivity

/// Posílá zjednodušený snímek rozvrhu do Apple Watch.
final class WatchSyncService: NSObject, WCSessionDelegate {
    static let shared = WatchSyncService()

    private var isActivated = false
    private var pendingData: Data?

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
                title: "Hodinky se neaktualizovaly",
                message: error.localizedDescription
            )
            return
        }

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

        guard let data = snapshot.encoded else {
            StoreHealth.shared.report(
                title: "Hodinky se neaktualizovaly",
                message: "Snímek rozvrhu se nepodařilo připravit."
            )
            return
        }

        pendingData = data
        flush()
    }

    private func flush() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated,
              session.isPaired,
              session.isWatchAppInstalled,
              let data = pendingData else { return }

        do {
            try session.updateApplicationContext(["snapshot": data])
            pendingData = nil
        } catch {
            StoreHealth.shared.report(
                title: "Hodinky se neaktualizovaly",
                message: error.localizedDescription
            )
            return
        }
        if session.isReachable {
            session.sendMessage(["snapshot": data], replyHandler: nil) { error in
                StoreHealth.shared.report(
                    title: "Hodinky se neaktualizovaly",
                    message: error.localizedDescription
                )
            }
        }
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated else { return }
        DispatchQueue.main.async {
            WatchSyncService.shared.flush()
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
