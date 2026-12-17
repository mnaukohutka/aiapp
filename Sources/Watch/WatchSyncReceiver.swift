import Foundation
import Observation
import WatchConnectivity

@Observable
final class WatchStore {
    static let shared = WatchStore()

    private static let storageKey = "osa.watch.snapshot"
    private(set) var snapshot: WatchSnapshot

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = WatchSnapshot.decode(data) {
            snapshot = decoded
        } else {
            snapshot = .empty
        }
    }

    func store(_ data: Data) {
        guard let decoded = WatchSnapshot.decode(data) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
        snapshot = decoded
    }

    var hasData: Bool { !snapshot.days.isEmpty }
}

/// Přijímá snímek rozvrhu z iPhonu.
final class WatchSyncReceiver: NSObject, WCSessionDelegate {
    static let shared = WatchSyncReceiver()

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        handle(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handle(applicationContext)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handle(message)
    }

    private func handle(_ payload: [String: Any]) {
        guard let data = payload["snapshot"] as? Data else { return }
        DispatchQueue.main.async {
            WatchStore.shared.store(data)
        }
    }
}
