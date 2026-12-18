import SwiftUI
import UIKit
import SwiftData

enum AppTab: String, CaseIterable, Identifiable {
    case overview
    case plan
    case settings
    /// Není záložka. Na iOS 26 ji systém kreslí jako samostatné tlačítko vedle lišty.
    case add

    var id: String { rawValue }

    static var allCases: [AppTab] { [.overview, .plan, .settings] }

    var title: String {
        switch self {
        case .overview: return "Přehled"
        case .plan: return "Plán"
        case .settings: return "Nastavení"
        case .add: return "Přidat"
        }
    }

    var iconName: String {
        switch self {
        case .overview: return "calendar.day.timeline.left"
        case .plan: return "checklist"
        case .settings: return "gearshape"
        case .add: return "plus"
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

    /// Na iPhonu s iOS 26 kreslí plus systémová záložka se search rolí.
    private var usesSearchTab: Bool {
        if #available(iOS 26.0, *) {
            return sizeClass != .regular
        }
        return false
    }

    private var floatingPlusBottom: CGFloat {
        sizeClass == .regular ? 24 : 93
    }

    var body: some View {
        tabs
            .overlay {
                if isQuickMenuOpen {
                    dimLayer
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if !usesSearchTab {
                    VStack(alignment: .trailing, spacing: 10) {
                        if isQuickMenuOpen {
                            quickMenu
                        }
                        plusButton
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, floatingPlusBottom)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: isQuickMenuOpen)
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

    // MARK: - Záložky

    @ViewBuilder
    private var tabs: some View {
        if #available(iOS 26.0, *), sizeClass != .regular {
            TabView(selection: $selection) {
                Tab("Přehled", systemImage: AppTab.overview.iconName, value: AppTab.overview) {
                    OverviewView()
                }
                Tab("Plán", systemImage: AppTab.plan.iconName, value: AppTab.plan) {
                    PlanView()
                }
                Tab("Nastavení", systemImage: AppTab.settings.iconName, value: AppTab.settings) {
                    SettingsView()
                }
                Tab(value: AppTab.add, role: .search) {
                    Color.clear
                } label: {
                    Label("Přidat", systemImage: "plus")
                }
            }
            .onChange(of: selection) { previous, current in
                guard current == .add else { return }
                selection = previous == .add ? .overview : previous
                openMenu()
            }
        } else {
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
    }

    // MARK: - Plovoucí plus

    private var plusButton: some View {
        Image(systemName: isQuickMenuOpen ? "xmark" : "plus")
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(Color(palette: settings.accent))
            .rotationEffect(.degrees(isQuickMenuOpen ? 90 : 0))
            .frame(width: 56, height: 56)
            .contentShape(.circle)
            .osaGlassBackground(Circle())
            .onTapGesture { toggleMenu() }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Přidat")
            .accessibilityAction { toggleMenu() }
    }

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

    private func openMenu() {
        Haptics.impact(.light)
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            isQuickMenuOpen = true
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
