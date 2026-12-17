import SwiftUI
import UIKit
import SwiftData

enum AppTab: Hashable {
    case overview
    case plan
    case settings
}

struct RootView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: AppTab = .overview
    @State private var isQuickMenuOpen = false
    @State private var activeAction: QuickActionKind?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            tabs

            if isQuickMenuOpen {
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                    .onTapGesture { closeMenu() }
                    .transition(.opacity)
            }

            VStack(alignment: .trailing, spacing: 14) {
                if isQuickMenuOpen {
                    quickMenu
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                plusButton
            }
            .padding(.trailing, sizeClass == .regular ? 32 : 20)
            .padding(.bottom, sizeClass == .regular ? 28 : 74)
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: isQuickMenuOpen)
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
        .sheet(item: $activeAction) { action in
            QuickActionSheet(kind: action)
        }
        .task {
            WatchSyncService.shared.activate()
            await NotificationScheduler.shared.prepare(context: context, settings: settings)
            WatchSyncService.shared.send(context: context, settings: settings)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            NotificationScheduler.shared.reschedule(context: context, settings: settings)
            WatchSyncService.shared.send(context: context, settings: settings)
        }
    }

    @ViewBuilder
    private var tabs: some View {
        if #available(iOS 18.0, *), sizeClass == .regular {
            tabBar.tabViewStyle(.sidebarAdaptable)
        } else {
            tabBar
        }
    }

    private var tabBar: some View {
        TabView(selection: $selection) {
            OverviewView()
                .tabItem { Label("Přehled", systemImage: "calendar.day.timeline.left") }
                .tag(AppTab.overview)
            PlanView()
                .tabItem { Label("Plán", systemImage: "checklist") }
                .tag(AppTab.plan)
            SettingsView()
                .tabItem { Label("Nastavení", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
    }

    private var plusButton: some View {
        ZStack {
            Circle()
                .fill(Color(palette: settings.accent))
                .shadow(color: Color(palette: settings.accent).opacity(0.35), radius: 14, y: 6)
            Image(systemName: isQuickMenuOpen ? "xmark" : "plus")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(isQuickMenuOpen ? 90 : 0))
        }
        .frame(width: 58, height: 58)
        .contentShape(.circle)
        .onTapGesture { toggleMenu() }
        .onLongPressGesture(minimumDuration: 0.35) {
            Haptics.impact(.medium)
            isQuickMenuOpen = false
            activeAction = settings.longPressAction
        }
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
        withAnimation(.snappy(duration: 0.2)) { isQuickMenuOpen = false }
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
