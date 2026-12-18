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
    @State private var isQuickMenuOpen = false
    @State private var activeAction: QuickActionKind?

    private var isCompact: Bool { sizeClass != .regular }

    var body: some View {
        content
            .overlay {
                if isQuickMenuOpen {
                    dimLayer
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if !isCompact {
                    menuStack
                        .padding(24)
                }
            }
            .overlay {
                ConfettiOverlay(burstID: ConfettiCenter.shared.burstID)
            }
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

    // MARK: - Obsah

    @ViewBuilder
    private var content: some View {
        if isCompact {
            tabs
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    VStack(alignment: .trailing, spacing: 10) {
                        if isQuickMenuOpen {
                            quickMenu
                                .padding(.horizontal, 16)
                        }
                        bottomBar
                    }
                    .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: isQuickMenuOpen)
                }
        } else {
            tabs
        }
    }

    private var tabs: some View {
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
    }

    // MARK: - Spodní lišta

    /// Záložky na jednom kusu skla, plus na vlastním kusu hned vedle.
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

    private var menuStack: some View {
        VStack(alignment: .trailing, spacing: 10) {
            if isQuickMenuOpen {
                quickMenu
            }
            plusButton
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: isQuickMenuOpen)
    }

    private var plusButton: some View {
        Image(systemName: isQuickMenuOpen ? "xmark" : "plus")
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(Color(palette: settings.accent))
            .rotationEffect(.degrees(isQuickMenuOpen ? 90 : 0))
            .frame(width: 56, height: 56)
            .contentShape(.circle)
            .osaGlassBackground(Circle())
            .onTapGesture { toggleMenu() }
            .onLongPressGesture(minimumDuration: 0.4) {
                Haptics.impact(.medium)
                isQuickMenuOpen = false
                activeAction = settings.longPressAction
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Přidat")
            .accessibilityHint("Klepnutím otevřeš nabídku, podržením rovnou \(settings.longPressAction.title.lowercased()).")
            .accessibilityAction { toggleMenu() }
    }

    // MARK: - Nabídka

    private var dimLayer: some View {
        Color.black.opacity(0.12)
            .ignoresSafeArea()
            .contentShape(.rect)
            .onTapGesture { closeMenu() }
            .accessibilityHidden(true)
    }

    private var quickMenu: some View {
        VStack(alignment: .trailing, spacing: 10) {
            ForEach(QuickActionKind.allCases) { action in
                Button {
                    open(action)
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
                    .contentShape(.rect)
                    .osaGlassBackground(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    // MARK: - Akce

    private func toggleMenu() {
        Haptics.impact(.light)
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            isQuickMenuOpen.toggle()
        }
    }

    private func closeMenu() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
            isQuickMenuOpen = false
        }
    }

    private func open(_ action: QuickActionKind) {
        Haptics.impact(.light)
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
            isQuickMenuOpen = false
        }
        // Menu se nejdřív zavře, formulář otevíráme až v dalším cyklu.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(30))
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
