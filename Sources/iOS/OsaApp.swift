import SwiftUI
import SwiftData

@main
struct OsaApp: App {
    @State private var settings = SettingsStore.shared
    private let container = OsaStore.makeContainer()

    var body: some Scene {
        WindowGroup {
            Group {
                if settings.didFinishOnboarding {
                    RootView()
                } else {
                    OnboardingView()
                }
            }
            .environment(settings)
            .tint(Color(palette: settings.accent))
            .onAppear { WidgetBridge.refresh(context: container.mainContext) }
        }
        .modelContainer(container)
    }
}
