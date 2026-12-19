import SwiftUI
import SwiftData

@main
struct OsaApp: App {
    @State private var settings = SettingsStore.shared
    private let store: StoreBootstrap

    init() {
        let store = OsaStore.bootstrap()
        self.store = store
        StoreHealth.shared.configure(mode: store.mode, error: store.error)
    }

    var body: some Scene {
        WindowGroup {
            if let container = store.container {
                Group {
                    if settings.didFinishOnboarding {
                        RootView()
                    } else {
                        OnboardingView()
                    }
                }
                .environment(settings)
                .environment(StoreHealth.shared)
                .environment(\.locale, Locale(identifier: "cs_CZ"))
                .environment(\.calendar, DayMath.calendar)
                .tint(Color(palette: settings.accent))
                .onAppear { WidgetBridge.refresh(context: container.mainContext) }
                .modelContainer(container)
            } else {
                StoreUnavailableView(error: store.error)
            }
        }
    }
}
