import SwiftUI

@main
struct OsaWatchApp: App {
    init() {
        WatchSyncReceiver.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchOverviewView()
        }
    }
}
