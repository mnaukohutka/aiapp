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

    @State private var selection: AppTab = .overview
    @State private var activeAction: QuickActionKind?

    private var isCompact: Bool { sizeClass != .regular }

    var body: some View {
        content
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
                HolidaySync.sync(context: context, settings: settings)
            }
            .onChange(of: settings.residence) { _, _ in
                HolidaySync.sync(context: context, settings: settings)
                WidgetBridge.refresh(context: context)
            }
            .onChange(of: settings.autoHolidays) { _, _ in
                HolidaySync.sync(context: context, settings: settings)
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

    private var content: some View {
        tabs
            .overlay(alignment: .bottomTrailing) {
                plusButton
                    .padding(.trailing, isCompact ? 18 : 24)
                    .padding(.bottom, isCompact ? 20 : 24)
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

    // MARK: - Plus

    private var plusButton: some View {
        Menu {
            ForEach(QuickActionKind.allCases) { action in
                Button {
                    open(action)
                } label: {
                    Label(action.title, systemImage: action.iconName)
                }
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Color(palette: settings.accent))
                .frame(width: 56, height: 56)
                .contentShape(.circle)
                .osaGlassBackground(Circle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel("Přidat")
    }

    // MARK: - Akce

    private func open(_ action: QuickActionKind) {
        Haptics.impact(.light)
        // Menu se nejdřív zavře, formulář otevíráme až v dalším cyklu.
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
