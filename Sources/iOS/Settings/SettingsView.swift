import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(StoreHealth.self) private var storeHealth
    @Environment(\.modelContext) private var context
    @Query private var bells: [BellTime]
    @Query private var subjects: [Subject]
    @Query private var entries: [TimetableEntry]
    @Query private var holidays: [Holiday]

    @State private var showResetAlert = false
    @State private var snapshotDate: Date?
    @State private var errorMessage: String?
    @State private var showsError = false

    private var snapshotText: String {
        guard let snapshotDate else { return "žádná" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "d. M. H:mm"
        return formatter.string(from: snapshotDate)
    }

    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Vzhled") {
                    Toggle(isOn: Binding(
                        get: { settings.useShortNames },
                        set: { settings.setUseShortNames($0) }
                    )) {
                        Label("Používat zkratky", systemImage: "textformat.size.smaller")
                    }

                    NavigationLink {
                        AccentPickerView()
                    } label: {
                        LabeledContent {
                            Circle()
                                .fill(Color(palette: settings.accent))
                                .frame(width: 22, height: 22)
                        } label: {
                            Label("Akcentová barva", systemImage: "paintpalette")
                        }
                    }

                }

                Section("Rozvrh") {
                    NavigationLink {
                        BellTimesView()
                    } label: {
                        LabeledContent {
                            Text("\(bells.count) hodin")
                        } label: {
                            Label("Časy zvonění", systemImage: "bell")
                        }
                    }

                    NavigationLink {
                        SubjectsView()
                    } label: {
                        LabeledContent {
                            Text("\(subjects.count)")
                        } label: {
                            Label("Předměty", systemImage: "books.vertical")
                        }
                    }

                    NavigationLink {
                        TimetableView()
                    } label: {
                        LabeledContent {
                            Text("\(entries.count)")
                        } label: {
                            Label("Vyučovací hodiny", systemImage: "calendar.badge.clock")
                        }
                    }

                    NavigationLink {
                        ResidenceView()
                    } label: {
                        LabeledContent {
                            Text(settings.residence.isEmpty ? "Nenastaveno" : settings.residence)
                        } label: {
                            Label("Trvalé bydliště", systemImage: "house")
                        }
                    }

                    NavigationLink {
                        HolidaysView()
                    } label: {
                        LabeledContent {
                            Text("\(holidays.count)")
                        } label: {
                            Label("Prázdniny a volno", systemImage: "sun.max")
                        }
                    }
                }

                Section("Notifikace") {
                    NavigationLink {
                        NotificationSettingsView()
                    } label: {
                        Label("Připomínky", systemImage: "bell.badge")
                    }
                }

                Section("Soustředění") {
                    #if FOCUS_MODE
                    NavigationLink {
                        FocusSettingsView()
                    } label: {
                        Label("Režim učení", systemImage: "brain.head.profile")
                    }
                    #else
                    NavigationLink {
                        FocusUnavailableView()
                    } label: {
                        Label("Režim učení", systemImage: "brain.head.profile")
                    }
                    #endif
                }

                Section {
                    LabeledContent("Sdílené úložiště") {
                        Text(WidgetBridge.isSharedStorageAvailable ? "zapnuté" : "chybí")
                            .foregroundStyle(WidgetBridge.isSharedStorageAvailable ? Color.green : Color.red)
                    }
                    LabeledContent("Poslední data", value: snapshotText)
                    Button {
                        WidgetBridge.refresh(context: context)
                        snapshotDate = WidgetBridge.lastSnapshotDate()
                        Haptics.success()
                    } label: {
                        Label("Obnovit widgety", systemImage: "arrow.clockwise")
                    }
                } header: {
                    Text("Widgety")
                } footer: {
                    if WidgetBridge.isSharedStorageAvailable {
                        Text("Widgety se obnovují po každé změně dat.")
                    } else {
                        Text("Widgety nemají přístup k datům. Chybí App Group — zapni ji v Xcode u aplikace i widgetu (Signing & Capabilities → App Groups → group.com.osa.app).")
                    }
                }

                Section {
                    LabeledContent("Úložiště", value: storeHealth.mode.title)
                    if let error = storeHealth.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        showResetAlert = true
                    } label: {
                        Label("Smazat všechna data", systemImage: "trash")
                            .foregroundStyle(.red)
                    }
                    Button {
                        settings.setDidFinishOnboarding(false)
                    } label: {
                        Label("Spustit průvodce znovu", systemImage: "sparkles")
                    }
                }

                Section("O aplikaci") {
                    LabeledContent("Verze", value: version)
                    LabeledContent("Kanál", value: "Beta")
                    Text("Osa — školní plánovač postavený na rozvrhu, písemkách a domácích úkolech.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Nastavení")
            .onAppear { snapshotDate = WidgetBridge.lastSnapshotDate() }
            .alert("Smazat všechna data?", isPresented: $showResetAlert) {
                Button("Smazat", role: .destructive) {
                    do {
                        try Seeder.resetEverything(context: context)
                    } catch {
                        errorMessage = error.localizedDescription
                        showsError = true
                        storeHealth.report(
                            title: "Data se nepodařilo smazat",
                            message: error.localizedDescription
                        )
                    }
                }
                Button("Zrušit", role: .cancel) {}
            } message: {
                Text("Smaže rozvrh, předměty, písemky, úkoly i události. Akce nejde vrátit.")
            }
            .alert("Nepodařilo se smazat data", isPresented: $showsError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Zkus to znovu.")
            }
        }
    }
}

struct AccentPickerView: View {
    @Environment(SettingsStore.self) private var settings

    private let columns = [GridItem(.adaptive(minimum: 56), spacing: 16)]

    private var accents: [PaletteColor] {
        var list = Palette.accents
        if let current = PaletteColor(hex: settings.state.accentHex),
           !list.contains(where: { $0.hex == current.hex }) {
            list.insert(current, at: 0)
        }
        return list
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(accents, id: \.hex) { color in
                    Button {
                        settings.setAccent(color.hex)
                    } label: {
                        Circle()
                            .fill(Color(palette: color))
                            .frame(width: 52, height: 52)
                            .overlay {
                                if color.hex == settings.state.accentHex {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(Color(palette: color).readableForeground)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Akcentová barva")
                    .accessibilityAddTraits(color.hex == settings.state.accentHex ? .isSelected : [])
                }
            }
            .padding(24)
        }
        .background(Color.osaBackground)
        .navigationTitle("Akcentová barva")
    }
}

struct ResidenceView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var context

    @State private var query = ""

    /// Školní rok se láme v dubnu: do té doby platí letošní termín, potom příští.
    private var schoolYear: Int {
        let calendar = DayMath.calendar
        let year = calendar.component(.year, from: .now)
        return calendar.component(.month, from: .now) >= 4 ? year + 1 : year
    }

    private var selectedGroup: Int? {
        CzechHolidays.group(for: settings.residence)
    }

    private var springBreakText: String {
        guard let selectedGroup else { return "—" }
        let entry = CzechHolidays.springBreak(group: selectedGroup, year: schoolYear)
        return "\(DayMath.dayNumber(entry.start)) – \(DayMath.dayNumber(entry.end))"
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Okres") {
                    Text(settings.residence.isEmpty ? "Nenastaveno" : settings.residence)
                }
                if let selectedGroup {
                    LabeledContent("Skupina", value: "\(selectedGroup)")
                    LabeledContent("Jarní prázdniny", value: springBreakText)
                }
                Toggle("Prázdniny dopočítat sám", isOn: Binding(
                    get: { settings.autoHolidays },
                    set: { value in
                        settings.setAutoHolidays(value)
                        HolidaySync.sync(context: context, settings: settings)
                    }
                ))
            } footer: {
                Text("Když je okres v Česku, aplikace sama zruší rozvrh na prázdniny a státní svátky. Rozhoduje okres, kde sídlí škola.")
            }

            ForEach(CzechHolidays.districtGroups, id: \.group) { group in
                let districts = group.districts.filter { matches($0) }
                if !districts.isEmpty {
                    Section("Skupina \(group.group)") {
                        ForEach(districts, id: \.self) { district in
                            Button {
                                settings.setResidence(district)
                                HolidaySync.sync(context: context, settings: settings)
                            } label: {
                                HStack {
                                    Text(district)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if settings.residence == district {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            if !settings.residence.isEmpty {
                Section {
                    Button("Zrušit okres", role: .destructive) {
                        settings.setResidence("")
                        HolidaySync.sync(context: context, settings: settings)
                    }
                }
            }
        }
        .navigationTitle("Trvalé bydliště")
        .searchable(text: $query, prompt: "Hledat okres")
    }

    private func matches(_ district: String) -> Bool {
        let needle = Palette.normalized(query)
        guard !needle.isEmpty else { return true }
        return Palette.normalized(district).contains(needle)
    }
}
