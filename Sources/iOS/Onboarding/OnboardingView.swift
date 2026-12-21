import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(StoreHealth.self) private var storeHealth
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    @State private var page = 0
    @State private var addStarterSubjects = true
    @State private var district = ""
    @State private var districtQuery = ""
    @State private var showsDistrictPicker = false
    @State private var isFinishing = false
    @State private var errorMessage: String?
    @State private var showsError = false

    private let lastPage = 3

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                welcomePage.tag(0)
                bellsPage.tag(1)
                districtPage.tag(2)
                finishPage.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: page)

            HStack(spacing: 12) {
                if page > 0 {
                    Button("Zpět") {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { page -= 1 }
                    }
                    .buttonStyle(.bordered)
                    .transition(.opacity.combined(with: .move(edge: .leading)))
                }

                Button(page == lastPage ? "Začít" : "Pokračovat") {
                    if page == lastPage {
                        finish()
                    } else {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { page += 1 }
                    }
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
                .disabled(isFinishing)
            }
            .padding(20)
            .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: page)
        }
        .background(Color.osaBackground)
        .alert("Nepodařilo se připravit data", isPresented: $showsError) {
            Button("Zkusit znovu", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Zkontroluj volné místo a zkus to znovu.")
        }
        .sheet(isPresented: $showsDistrictPicker) {
            districtPicker
        }
        .task {
            do {
                try Seeder.seedBellsIfNeeded(context: context)
            } catch {
                report(error)
            }
        }
    }

    private func report(_ error: Error) {
        errorMessage = error.localizedDescription
        showsError = true
        storeHealth.report(
            title: "Data se nepodařilo připravit",
            message: error.localizedDescription
        )
    }

    // MARK: - Stránky

    private var welcomePage: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)

            Image(systemName: "calendar.day.timeline.left")
                .font(.system(size: 58, weight: .regular))
                .foregroundStyle(Color(palette: settings.accent))
                .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)

            Text("Osa")
                .font(.system(size: 42, weight: .bold, design: .rounded))

            Text("Plánovač postavený na rozvrhu.\nHodiny, písemky a úkoly na jedné ose.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.bottom, 6)

            VStack(spacing: 10) {
                featureRow(
                    icon: "calendar.day.timeline.left",
                    title: "Osa dne",
                    text: "Vidíš, co právě běží a co přijde."
                )
                featureRow(
                    icon: "exclamationmark.circle.fill",
                    title: "Písemky včas",
                    text: "Víš o nich dřív, než začne hodina."
                )
                featureRow(
                    icon: "checklist",
                    title: "Úkoly pod kontrolou",
                    text: "Odškrtneš je jedním klepnutím."
                )
            }
            .padding(.horizontal, 4)

            Spacer(minLength: 0)
        }
        .padding(26)
    }

    private func featureRow(icon: String, title: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(palette: settings.accent))
                .frame(width: 34, height: 34)
                .background(Color(palette: settings.accent).opacity(0.14), in: .circle)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.osaFill, in: .rect(cornerRadius: 14, style: .continuous))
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

    private var districtPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Odkud dojíždíš")
                .font(.title2.weight(.bold))
            Text("Vyber okres, kde sídlí škola. Podle něj se dopočítají jarní prázdniny.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                districtQuery = ""
                showsDistrictPicker = true
            } label: {
                HStack {
                    Text("Okres")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(district.isEmpty ? "Nevybráno" : district)
                        .foregroundStyle(district.isEmpty ? .secondary : .primary)
                        .lineLimit(1)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(district.isEmpty ? "Vybrat okres" : "Okres \(district)")

            if let group = CzechHolidays.group(for: district) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Skupina \(group)", systemImage: "snowflake")
                        .font(.subheadline.weight(.semibold))
                    Text(springBreakText(group: group))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.osaFill, in: .rect(cornerRadius: 14, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                Text("Když okres nevybereš, prázdniny dopočítat nemůžeme. Doplníš to v Nastavení → Trvalé bydliště.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(24)
        .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: district)
    }

    private var districtPicker: some View {
        NavigationStack {
            List(filteredDistricts, id: \.self) { name in
                Button {
                    district = name
                    showsDistrictPicker = false
                } label: {
                    HStack {
                        Text(name)
                            .foregroundStyle(.primary)
                        Spacer()
                        if name == district {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color(palette: settings.accent))
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .searchable(
                text: $districtQuery,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Hledat okres"
            )
            .navigationTitle("Okres")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { showsDistrictPicker = false }
                }
            }
        }
        .presentationDetents([.large])
    }

    private var filteredDistricts: [String] {
        let query = districtQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return CzechHolidays.districts }
        return CzechHolidays.districts.filter { $0.localizedCaseInsensitiveContains(query) }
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

            VStack(alignment: .leading, spacing: 8) {
                summaryRow("Rozvrh", "Nastavení → Vyučovací hodiny")
                summaryRow("Písemky a úkoly", "tlačítko + v liště")
                summaryRow("Připomínky", "Nastavení → Připomínky")
            }
            .padding()
            .osaCard()

            Spacer()
        }
        .padding(24)
    }

    private func summaryRow(_ title: String, _ detail: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(Color(palette: settings.accent))
            Text(title)
                .font(.subheadline.weight(.medium))
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Akce

    private func springBreakText(group: Int) -> String {
        let calendar = DayMath.calendar
        let year = calendar.component(.year, from: .now)
        let schoolYear = calendar.component(.month, from: .now) >= 4 ? year + 1 : year
        let entry = CzechHolidays.springBreak(group: group, year: schoolYear)
        return "\(DayMath.dayNumber(entry.start)) – \(DayMath.dayNumber(entry.end))"
    }

    private func finish() {
        isFinishing = true
        do {
            try Seeder.seedBellsIfNeeded(context: context)
            if addStarterSubjects {
                try Seeder.seedStarterSubjects(context: context)
            }
            settings.setResidence(district)
            HolidaySync.sync(context: context, settings: settings)
            settings.setDidFinishOnboarding(true)
            Task {
                await NotificationScheduler.shared.prepare(context: context, settings: settings)
            }
        } catch {
            isFinishing = false
            report(error)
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
                FormSave.saveReporting(context)
            }
        )
    }

    private var endBinding: Binding<Date> {
        Binding(
            get: { DayMath.date(.now, minutes: bell.endMinute) },
            set: {
                bell.endMinute = DayMath.minutesSinceMidnight($0)
                FormSave.saveReporting(context)
            }
        )
    }
}
