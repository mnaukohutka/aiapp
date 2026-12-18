import SwiftUI
import SwiftData

struct HolidaysView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Holiday.startDate) private var holidays: [Holiday]
    @State private var editing: Holiday?

    var body: some View {
        List {
            if holidays.isEmpty {
                Section {
                    Text("Zatím žádné volno. Přidej prázdniny nebo ředitelské volno tlačítkem +.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(holidays) { holiday in
                Button {
                    editing = holiday
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: holiday.iconName)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.osa(holiday.name))
                            .frame(width: 34, height: 34)
                            .background(Color.osa(holiday.name).opacity(0.15), in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(holiday.name)
                                .foregroundStyle(.primary)
                            Text(holiday.range.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        if holiday.isGenerated {
                            Text("auto")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.quaternary, in: Capsule())
                        }
                        if holiday.range.contains(.now) {
                            Text("Teď")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        context.delete(holiday)
                        try? context.save()
                    } label: {
                        Label("Smazat", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle("Prázdniny a volno")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    let holiday = Holiday(name: "Prázdniny", startDate: .now, endDate: .now)
                    context.insert(holiday)
                    try? context.save()
                    editing = holiday
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat volno")
            }
        }
        .sheet(item: $editing) { holiday in
            HolidayEditor(holiday: holiday)
        }
    }
}

struct HolidayEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let holiday: Holiday

    @State private var name = ""
    @State private var startDate = DayMath.startOfDay(.now)
    @State private var endDate = DayMath.startOfDay(.now)
    @State private var iconName = "sun.max.fill"
    @State private var didLoad = false

    private let icons = [
        "sun.max.fill",
        "beach.umbrella.fill",
        "snowflake",
        "leaf.fill",
        "party.popper.fill",
        "figure.walk",
        "sparkles",
        "house.fill"
    ]

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Volno") {
                    TextField("Název (např. Jarní prázdniny)", text: $name)
                }

                Section("Termín") {
                    DatePicker("Od", selection: $startDate, displayedComponents: .date)
                    DatePicker("Do", selection: $endDate, in: startDate..., displayedComponents: .date)
                }

                Section("Ikona") {
                    IconPickerGrid(selection: $iconName, icons: icons, suggestionText: name)
                }

                Section {
                    Text("O volnu se neučí. Hodiny, písemky ani úkoly se na ose dne nezobrazí, vlastní události zůstávají.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Volno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") { save() }
                        .disabled(!isValid)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        name = holiday.name
        startDate = holiday.startDate
        endDate = holiday.endDate
        iconName = holiday.iconName
    }

    private func save() {
        holiday.name = name.trimmingCharacters(in: .whitespaces)
        holiday.startDate = DayMath.startOfDay(startDate)
        holiday.endDate = max(DayMath.startOfDay(startDate), DayMath.startOfDay(endDate))
        holiday.iconName = iconName
        try? context.save()
        Haptics.success()
        dismiss()
    }
}
