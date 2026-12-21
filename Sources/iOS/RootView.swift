import SwiftUI
import UIKit
import SwiftData

enum AppTab: String, CaseIterable, Identifiable {
    case overview
    case plan
    case settings
    /// Není záložka. Systém ji na iOS 26 kreslí jako samostatné tlačítko vedle lišty.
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
    @Environment(StoreHealth.self) private var storeHealth
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selection: AppTab = .overview
    @State private var isMenuOpen = false
    @State private var menuRevealed = false
    @State private var activeAction: QuickActionKind?
    @State private var selectionContext = SelectionContext()

    private var isCompact: Bool { sizeClass != .regular }

    /// Na iPhonu s iOS 26 stojí plus přímo v liště jako systémová záložka se search rolí.
    private var usesSearchTab: Bool {
        if #available(iOS 26.0, *) {
            return isCompact
        }
        return false
    }

    var body: some View {
        tabs
            .environment(selectionContext)
            .overlay(alignment: .bottomTrailing) {
                if !usesSearchTab {
                    plusButton
                        .padding(.trailing, isCompact ? 18 : 24)
                        .padding(.bottom, isCompact ? 20 : 24)
                }
            }
            .overlay {
                if isMenuOpen {
                    menuLayer
                }
            }
            .sheet(item: $activeAction) { action in
                QuickActionSheet(kind: action)
                    .environment(selectionContext)
            }
            .overlay {
                ConfettiOverlay(burstID: ConfettiCenter.shared.burstID)
            }
            .onChange(of: selection) { _, current in
                if current != .overview {
                    selectionContext.clear()
                }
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
                do {
                    try DataMigration.ensureUniqueUUIDs(context: context)
                    try DataMigration.backfillSubjectIDs(context: context)
                } catch {
                    storeHealth.report(
                        title: "Data se nepodařilo připravit",
                        message: error.localizedDescription
                    )
                }
                WatchSyncService.shared.activate()
                HolidaySync.sync(context: context, settings: settings)
                await NotificationScheduler.shared.prepare(context: context, settings: settings)
                DataRefresh.afterChange(context: context, settings: settings, includingNotifications: false)
            }
            .onChange(of: settings.residence) { _, _ in
                HolidaySync.sync(context: context, settings: settings)
                DataRefresh.afterChange(context: context, settings: settings)
            }
            .onChange(of: settings.autoHolidays) { _, _ in
                HolidaySync.sync(context: context, settings: settings)
                DataRefresh.afterChange(context: context, settings: settings)
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task {
                    #if FOCUS_MODE
                    FocusService.shared.tick()
                    #endif
                    await NotificationScheduler.shared.refreshAuthorization()
                    DataRefresh.afterChange(context: context, settings: settings)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
                DataRefresh.afterChange(context: context, settings: settings)
            }
            .onChange(of: settings.useShortNames) { _, _ in
                DataRefresh.afterChange(context: context, settings: settings, includingNotifications: false)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if let issue = storeHealth.issue {
                    StoreStatusBanner(issue: issue)
                }
            }
    }

    // MARK: - Záložky

    @ViewBuilder
    private var tabs: some View {
        if #available(iOS 26.0, *), isCompact {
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
            .sensoryFeedback(.selection, trigger: selection)
        }
    }

    // MARK: - Plus a nabídka

    private var plusButton: some View {
        Button {
            openMenu()
        } label: {
            Image(systemName: isMenuOpen ? "xmark" : "plus")
                .font(.system(size: 22, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(Color(palette: settings.accent))
                .frame(width: 56, height: 56)
                .contentShape(.circle)
                .osaGlassBackground(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Přidat")
    }

    /// Zavírací plocha je pod nabídkou, takže tlačítka nabídky dostanou klepnutí.
    private var menuLayer: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture { closeMenu() }
                .accessibilityHidden(true)

            quickMenu
                .padding(.trailing, 18)
                .padding(.bottom, 96)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity.combined(with: .scale(scale: 0.94, anchor: .bottomTrailing))
                    )
                )
        }
    }

    private var quickMenu: some View {
        VStack(alignment: .trailing, spacing: 8) {
            ForEach(Array(QuickActionKind.allCases.enumerated()), id: \.element) { index, action in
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
                    .background(.regularMaterial, in: Capsule(style: .continuous))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08))
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .opacity(menuRevealed ? 1 : 0)
                .offset(y: menuRevealed ? 0 : 22)
                .animation(
                    reduceMotion ? nil : .snappy(duration: 0.3).delay(Double(index) * 0.045),
                    value: menuRevealed
                )
            }
        }
        .onAppear { menuRevealed = true }
        .onDisappear { menuRevealed = false }
    }

    // MARK: - Akce

    private func openMenu() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            isMenuOpen = true
        }
    }

    private func closeMenu() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
            isMenuOpen = false
        }
    }

    private func open(_ action: QuickActionKind) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
            isMenuOpen = false
        }
        // Nabídka se nejdřív zavře, formulář otevíráme až v dalším cyklu.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            activeAction = action
        }
    }
}

struct QuickActionSheet: View {
    @Environment(SelectionContext.self) private var selection

    let kind: QuickActionKind

    var body: some View {
        switch kind {
        case .substitution:
            SubstitutionForm(
                prefillDate: selection.prefillDate,
                prefillPeriod: selection.prefillPeriod,
                prefillSubject: selection.prefillSubject
            )
        case .homework:
            HomeworkForm(
                prefillSubject: selection.prefillSubject ?? "",
                prefillDate: selection.prefillDate,
                prefillPeriod: selection.prefillPeriod
            )
        case .exam:
            ExamForm(
                prefillSubject: selection.prefillSubject ?? "",
                prefillDate: selection.prefillDate,
                prefillPeriod: selection.prefillPeriod
            )
        case .event:
            EventForm(prefillDate: selection.prefillDate)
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
