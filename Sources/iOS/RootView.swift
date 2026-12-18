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
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selection: AppTab = .overview
    @State private var isMenuOpen = false
    @State private var activeAction: QuickActionKind?

    private var isCompact: Bool { sizeClass != .regular }

    var body: some View {
        content
            .confirmationDialog("Přidat", isPresented: $isMenuOpen, titleVisibility: .hidden) {
                ForEach(QuickActionKind.allCases) { action in
                    Button(action.title) { open(action) }
                }
                Button("Zrušit", role: .cancel) {}
            }
            .sheet(item: $activeAction) { action in
                QuickActionSheet(kind: action)
            }
            .overlay {
                ConfettiOverlay(burstID: ConfettiCenter.shared.burstID)
            }
            .onOpenURL { url in
                guard url.scheme == "osa" else { return }
                switch url.host {
                case "plan": selection = .plan
                case "settings": selection = .settings
                case "new":
                    let kind = url.pathComponents.dropFirst().first.flatMap(QuickActionKind.init(rawValue:))
                    activeAction = kind ?? .homework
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

    // MARK: - Obsah

    @ViewBuilder
    private var content: some View {
        if isCompact {
            tabs
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    bottomBar
                }
        } else {
            tabs
                .overlay(alignment: .bottomTrailing) {
                    plusButton
                        .padding(24)
                }
        }
    }

    private var tabs: some View {
        TabView(selection: $selection) {
            OverviewView()
                .toolbar(isCompact ? .hidden : .visible, for: .tabBar)
                .tabItem { Label(AppTab.overview.title, systemImage: AppTab.overview.iconName) }
                .tag(AppTab.overview)
            PlanView()
                .toolbar(isCompact ? .hidden : .visible, for: .tabBar)
                .tabItem { Label(AppTab.plan.title, systemImage: AppTab.plan.iconName) }
                .tag(AppTab.plan)
            SettingsView()
                .toolbar(isCompact ? .hidden : .visible, for: .tabBar)
                .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.iconName) }
                .tag(AppTab.settings)
        }
    }

    // MARK: - Spodní lišta

    private var bottomBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    tabButton(tab)
                }
            }
            .padding(5)
            .osaGlassBackground(Capsule(style: .continuous))

            plusButton
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let isSelected = selection == tab
        let accent = Color(palette: settings.accent)

        return Button {
            guard selection != tab else { return }
            Haptics.impact(.light)
            selection = tab
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.iconName)
                    .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                Text(tab.title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(isSelected ? accent : Color.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background {
                if isSelected {
                    Capsule(style: .continuous)
                        .fill(accent.opacity(0.14))
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var plusButton: some View {
        Button {
            Haptics.impact(.light)
            isMenuOpen = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(Color(palette: settings.accent))
                .frame(width: 56, height: 56)
                .contentShape(.circle)
                .osaGlassBackground(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Přidat")
    }

    // MARK: - Akce

    private func open(_ action: QuickActionKind) {
        // Dialog se nejdřív zavře, formulář otevíráme až v dalším cyklu.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            activeAction = action
        }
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
