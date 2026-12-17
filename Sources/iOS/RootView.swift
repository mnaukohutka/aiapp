import SwiftUI
import UIKit
import SwiftData

enum AppTab: String, CaseIterable, Identifiable {
    case overview
    case plan
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Přehled"
        case .plan: return "Plán"
        case .settings: return "Nastavení"
        }
    }

    var iconName: String {
        switch self {
        case .overview: return "calendar.day.timeline.left"
        case .plan: return "checklist"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: AppTab = .overview
    @State private var isQuickMenuOpen = false
    @State private var activeAction: QuickActionKind?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $selection) {
                OverviewView()
                    .tabItem { Label(AppTab.overview.title, systemImage: AppTab.overview.iconName) }
                    .tag(AppTab.overview)
                PlanView()
                    .tabItem { Label(AppTab.plan.title, systemImage: AppTab.plan.iconName) }
                    .tag(AppTab.plan)
                SettingsView()
                    .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.iconName) }
                    .tag(AppTab.settings)
            }

            if isQuickMenuOpen {
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                    .onTapGesture { closeMenu() }
                    .transition(.opacity)
            }

            plusButton
                .padding(.trailing, 16)
                .padding(.bottom, plusBottomPadding)

            if isQuickMenuOpen {
                quickMenu
                    .padding(.trailing, 16)
                    .padding(.bottom, plusBottomPadding + 62)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: isQuickMenuOpen)
        .sheet(item: $activeAction) { action in
            QuickActionSheet(kind: action)
        }
        .onOpenURL { url in
            guard url.scheme == "osa" else { return }
            switch url.host {
            case "plan": selection = .plan
            case "settings": selection = .settings
            case "new":
                let kind = url.pathComponents.dropFirst().first.flatMap(QuickActionKind.init(rawValue:))
                activeAction = kind ?? settings.longPressAction
            default: selection = .overview
            }
        }
        .task {
            WatchSyncService.shared.activate()
            await NotificationScheduler.shared.prepare(context: context, settings: settings)
            WatchSyncService.shared.send(context: context, settings: settings)
            WidgetBridge.refresh(context: context)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            NotificationScheduler.shared.reschedule(context: context, settings: settings)
            WatchSyncService.shared.send(context: context, settings: settings)
            WidgetBridge.refresh(context: context)
        }
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            WidgetBridge.refresh(context: context)
        }
        .onChange(of: settings.useShortNames) { _, _ in
            WidgetBridge.refresh(context: context)
        }
    }

    /// Na iOS 26 je lišta záložek plovoucí, takže tlačítko + sedí na její úrovni.
    /// Na starším systému by se překrývalo se záložkou, proto je o kus výš.
    private var plusBottomPadding: CGFloat {
        if #available(iOS 26.0, *) { return 51 }
        return 93
    }

    private var plusButton: some View {
        ZStack {
            Circle()
                .fill(Color(palette: settings.accent))
                .shadow(color: Color(palette: settings.accent).opacity(0.35), radius: 10, y: 4)
            Image(systemName: isQuickMenuOpen ? "xmark" : "plus")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(isQuickMenuOpen ? 90 : 0))
        }
        .frame(width: 48, height: 48)
        .contentShape(.circle)
        .onTapGesture { toggleMenu() }
        .onLongPressGesture(minimumDuration: 0.35) {
            Haptics.impact(.medium)
            isQuickMenuOpen = false
            activeAction = settings.longPressAction
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Přidat")
        .accessibilityHint("Klepnutím otevřeš nabídku, podržením rovnou \(settings.longPressAction.title.lowercased()).")
    }

    private var quickMenu: some View {
        VStack(alignment: .trailing, spacing: 10) {
            ForEach(QuickActionKind.allCases) { action in
                Button {
                    Haptics.impact(.light)
                    isQuickMenuOpen = false
                    activeAction = action
                } label: {
                    HStack(spacing: 10) {
                        Text(action.title)
                            .font(.subheadline.weight(.semibold))
                        Image(systemName: action.iconName)
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .osaGlass(cornerRadius: 22)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func toggleMenu() {
        Haptics.impact(.light)
        isQuickMenuOpen.toggle()
    }

    private func closeMenu() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { isQuickMenuOpen = false }
    }
}

struct QuickActionSheet: View {
    let kind: QuickActionKind

    var body: some View {
        switch kind {
        case .substitution:
            SubstitutionForm()
        case .homework:
            HomeworkForm()
        case .exam:
            ExamForm()
        case .event:
            EventForm()
        }
    }
}

enum Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
