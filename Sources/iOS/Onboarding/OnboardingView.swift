import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var context
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    @State private var page = 0
    @State private var addStarterSubjects = true
    @State private var isFinishing = false

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                welcomePage.tag(0)
                bellsPage.tag(1)
                finishPage.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .animation(.smooth, value: page)

            HStack(spacing: 12) {
                if page > 0 {
                    Button("Zpět") {
                        withAnimation { page -= 1 }
                    }
                    .buttonStyle(.bordered)
                }
                Button(page == 2 ? "Začít" : "Pokračovat") {
                    if page == 2 {
                        finish()
                    } else {
                        withAnimation { page += 1 }
                    }
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
                .disabled(isFinishing)
            }
            .padding(20)
        }
        .background(Color.osaBackground)
        .task {
            Seeder.seedBellsIfNeeded(context: context)
        }
    }

    private var welcomePage: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "calendar.day.timeline.left")
                .font(.system(size: 64, weight: .regular))
                .foregroundStyle(Color(palette: settings.accent))
            Text("Osa")
                .font(.system(size: 40, weight: .bold, design: .rounded))
            Text("Plánovač postavený na rozvrhu.\nHodiny, písemky a úkoly na jedné ose.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(28)
    }

    private var bellsPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Časy zvonění")
                .font(.title2.weight(.bold))
            Text("Předvyplnili jsme běžné české zvonění. Uprav si ho podle sebe.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(bells) { bell in
                        OnboardingBellRow(bell: bell)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(24)
    }

    private var finishPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Poslední krok")
                .font(.title2.weight(.bold))
            Toggle(isOn: $addStarterSubjects) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Přidat ukázkové předměty")
                    Text("Matematika, čeština, angličtina a další. Můžeš je kdykoli upravit.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .osaCard()

            Text("Rozvrh vytvoříš v Nastavení → Vyučovací hodiny. Písemky a úkoly přidáš tlačítkem +.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(24)
    }

    private func finish() {
        isFinishing = true
        Seeder.seedBellsIfNeeded(context: context)
        if addStarterSubjects {
            Seeder.seedStarterSubjects(context: context)
        }
        settings.setDidFinishOnboarding(true)
        Task {
            await NotificationScheduler.shared.prepare(context: context, settings: settings)
        }
    }
}

struct OnboardingBellRow: View {
    @Environment(\.modelContext) private var context
    let bell: BellTime

    var body: some View {
        HStack(spacing: 10) {
            Text("\(bell.period).")
                .font(.subheadline.weight(.semibold))
                .frame(width: 24, alignment: .leading)
            DatePicker("Začátek", selection: startBinding, displayedComponents: .hourAndMinute)
                .labelsHidden()
            Text("–")
                .foregroundStyle(.secondary)
            DatePicker("Konec", selection: endBinding, displayedComponents: .hourAndMinute)
                .labelsHidden()
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }

    private var startBinding: Binding<Date> {
        Binding(
            get: { DayMath.date(.now, minutes: bell.startMinute) },
            set: {
                bell.startMinute = DayMath.minutesSinceMidnight($0)
                try? context.save()
            }
        )
    }

    private var endBinding: Binding<Date> {
        Binding(
            get: { DayMath.date(.now, minutes: bell.endMinute) },
            set: {
                bell.endMinute = DayMath.minutesSinceMidnight($0)
                try? context.save()
            }
        )
    }
}
