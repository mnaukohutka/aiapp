import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.modelContext) private var context
    @Query private var bells: [BellTime]
    @Query private var subjects: [Subject]
    @Query private var entries: [TimetableEntry]
    @Query private var holidays: [Holiday]

    @State private var showResetAlert = false
    @State private var snapshotDate: Date?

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

                Section("Data") {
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
                    Seeder.resetEverything(context: context)
                }
                Button("Zrušit", role: .cancel) {}
            } message: {
                Text("Smaže rozvrh, předměty, písemky, úkoly i události. Akce nejde vrátit.")
            }
        }
    }
}

struct AccentPickerView: View {
    @Environment(SettingsStore.self) private var settings

    private let columns = [GridItem(.adaptive(minimum: 56), spacing: 16)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Palette.accents, id: \.hex) { color in
                    Button {
                        settings.setAccent(color.hex)
                        Haptics.impact(.light)
                    } label: {
                        Circle()
                            .fill(Color(palette: color))
                            .frame(width: 52, height: 52)
                            .overlay {
                                if color.hex == settings.state.accentHex {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                            }
                    }
                    .buttonStyle(.plain)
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

    var body: some View {
        List {
            Section {
                Toggle("Prázdniny dopočítat sám", isOn: Binding(
                    get: { settings.autoHolidays },
                    set: { value in
                        settings.setAutoHolidays(value)
                        HolidaySync.sync(context: context, settings: settings)
                    }
                ))
            } footer: {
                Text("Když je bydliště v Česku, aplikace sama zruší rozvrh na prázdniny a státní svátky.")
            }

            Section {
                ForEach(CzechHolidays.regions, id: \.self) { region in
                    Button {
                        settings.setResidence(region)
                        HolidaySync.sync(context: context, settings: settings)
                        Haptics.impact(.light)
                    } label: {
                        HStack {
                            Text(region)
                                .foregroundStyle(.primary)
                            Spacer()
                            if settings.residence == region {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
            } header: {
                Text("Kraj")
            } footer: {
                Text("Jarní prázdniny se v každém kraji liší, proto je zadej ručně v Prázdniny a volno.")
            }

            if !settings.residence.isEmpty {
                Section {
                    Button("Zrušit bydliště", role: .destructive) {
                        settings.setResidence("")
                        HolidaySync.sync(context: context, settings: settings)
                    }
                }
            }
        }
        .navigationTitle("Trvalé bydliště")
    }
}
