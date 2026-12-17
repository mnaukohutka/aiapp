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

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            tabContent
                .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }

            if isQuickMenuOpen {
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                    .onTapGesture { closeMenu() }
                    .transition(.opacity)

                quickMenu
                    .padding(.trailing, barInset)
                    .padding(.bottom, 94)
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
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            NotificationScheduler.shared.reschedule(context: context, settings: settings)
            WatchSyncService.shared.send(context: context, settings: settings)
        }
    }

    /// Všechny záložky zůstávají naživu, aby si držely stav (datum, filtr, pozici).
    private var tabContent: some View {
        ZStack {
            OverviewView()
                .opacity(selection == .overview ? 1 : 0)
                .allowsHitTesting(selection == .overview)
                .accessibilityHidden(selection != .overview)
            PlanView()
                .opacity(selection == .plan ? 1 : 0)
                .allowsHitTesting(selection == .plan)
                .accessibilityHidden(selection != .plan)
            SettingsView()
                .opacity(selection == .settings ? 1 : 0)
                .allowsHitTesting(selection == .settings)
                .accessibilityHidden(selection != .settings)
        }
    }

    private var barInset: CGFloat { sizeClass == .regular ? 60 : 24 }

    private var bottomBar: some View {
        HStack(spacing: 6) {
            ForEach(AppTab.allCases) { tab in
                tabButton(tab)
            }
            plusButton
        }
        .padding(6)
        .osaGlass(cornerRadius: 32)
        .padding(.horizontal, sizeClass == .regular ? 140 : 14)
        .padding(.bottom, 6)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        Button {
            Haptics.impact(.light)
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { selection = tab }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: tab.iconName)
                    .font(.system(size: 17, weight: .semibold))
                Text(tab.title)
                    .font(.caption2.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .foregroundStyle(selection == tab ? Color(palette: settings.accent) : Color.secondary)
            .background {
                if selection == tab {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color(palette: settings.accent).opacity(0.14))
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selection == tab ? .isSelected : [])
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
