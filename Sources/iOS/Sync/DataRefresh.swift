import Foundation
import SwiftData

/// Jedno místo pro obnovu všech odvozených dat po uložení změny.
enum DataRefresh {
    static func afterChange(
        context: ModelContext,
        settings: SettingsStore,
        includingNotifications: Bool = true
    ) {
        WidgetBridge.refresh(context: context)
        WatchSyncService.shared.send(context: context, settings: settings)
        if includingNotifications {
            NotificationScheduler.shared.reschedule(context: context, settings: settings)
        }
    }
}
