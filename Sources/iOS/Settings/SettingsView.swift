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

                    NavigationLink {
                        LongPressActionView()
                    } label: {
                        LabeledContent {
                            Text(settings.longPressAction.title)
                        } label: {
                            Label("Podržení tlačítka +", systemImage: "hand.tap")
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

struct LongPressActionView: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        List {
            Section {
                ForEach(QuickActionKind.allCases) { action in
                    Button {
                        settings.setLongPressAction(action)
                        Haptics.impact(.light)
                    } label: {
                        HStack {
                            Label(action.title, systemImage: action.iconName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if settings.longPressAction == action {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
            } footer: {
                Text("Dlouhé podržení tlačítka + rovnou otevře zvolenou akci.")
            }
        }
        .navigationTitle("Podržení +")
    }
}
