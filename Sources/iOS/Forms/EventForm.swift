import SwiftUI
import SwiftData

struct EventForm: View {
    @Environment(\.modelContext) private var context
    @Query private var events: [EventItem]
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var lessons: [TimetableEntry]
    @Query private var substitutions: [Substitution]
    @Query(sort: \Holiday.startDate) private var holidays: [Holiday]

    @State private var title = ""
    @State private var date = DayMath.startOfDay(.now)
    @State private var startMinute = 15 * 60
    @State private var endMinute = 16 * 60
    @State private var iconName = "star.fill"
    @State private var notes = ""
    @State private var repeatWeeks = 0
    @State private var repeatDays = 0
    @State private var didLoad = false

    var event: EventItem? = nil
    var prefillDate: Date?
    var onClose: (() -> Void)? = nil

    private var suggestions: [EventItem] {
        let query = Palette.normalized(title)
        guard query.count >= 2 else { return [] }
        var seen = Set<String>()
        var result: [EventItem] = []
        for event in events where Palette.normalized(event.title).contains(query) {
            if seen.insert(Palette.normalized(event.title)).inserted {
                result.append(event)
            }
            if result.count == 4 { break }
        }
        return result
    }

    private var hasCollision: Bool {
        guard endMinute > startMinute else { return false }
        return DayPlanner.collides(
            startMinute: startMinute,
            endMinute: endMinute,
            on: date,
            bells: bells.map(\.slot),
            lessons: lessons.map(\.planned),
            substitutions: substitutions.map(\.planned),
            holiday: HolidayCalendar.range(on: date, in: holidays.map(\.range))
        )
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && endMinute > startMinute && !hasCollision
    }

    var body: some View {
        FormSheet(
            title: event == nil ? "Událost" : "Upravit událost",
            saveTitle: "Uložit",
            canSave: canSave,
            onSave: save,
            onClose: onClose
        ) {
            Section {
                TextField("Název", text: $title)
                if !suggestions.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(suggestions) { suggestion in
                                Button {
                                    apply(suggestion)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: suggestion.iconName)
                                        Text(suggestion.title)
                                    }
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.osaFill, in: .capsule)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }
            } footer: {
                Text("Při psaní nabízíme dřívější události s podobným názvem.")
            }

            Section {
                DatePicker("Datum", selection: $date, displayedComponents: .date)
                DatePicker("Od", selection: Binding.minutes($startMinute), displayedComponents: .hourAndMinute)
                DatePicker("Do", selection: Binding.minutes($endMinute), displayedComponents: .hourAndMinute)
            } footer: {
                if endMinute <= startMinute {
                    Text("Konec musí být po začátku.")
                        .foregroundStyle(.red)
                } else if hasCollision {
                    Text("Událost koliduje s hodinou v rozvrhu. Zvol jiný čas.")
                        .foregroundStyle(.red)
                }
            }

            Section {
                Picker("Opakování", selection: repeatSelection) {
                    ForEach(Defaults.eventRepeatOptions) { option in
                        Text(option.title).tag(option.id)
                    }
                    Text("Vlastní…").tag("custom")
                }

                if repeatSelection.wrappedValue == "custom" {
                    Stepper("Každých \(repeatWeeks) týdnů", value: $repeatWeeks, in: 1...20)
                }
            }

            Section("Ikona") {
                IconPickerGrid(selection: $iconName, icons: IconCatalog.events, suggestionText: title)
            }

            Section("Poznámka") {
                TextField("Popis", text: $notes, axis: .vertical)
                    .lineLimit(2...5)
            }
        }
        .onAppear(perform: load)
    }

    private var repeatSelection: Binding<String> {
        Binding(
            get: {
                if repeatDays > 0 { return "daily" }
                if repeatWeeks == 0 { return "none" }
                if let preset = Defaults.eventRepeatOptions.first(where: { $0.days == 0 && $0.weeks == repeatWeeks }) {
                    return preset.id
                }
                return "custom"
            },
            set: { id in
                guard id != "custom" else {
                    repeatDays = 0
                    repeatWeeks = max(1, repeatWeeks)
                    return
                }
                let option = Defaults.eventRepeatOptions.first { $0.id == id } ?? .noRepeat
                repeatDays = option.days
                repeatWeeks = option.weeks
            }
        )
    }

    private func apply(_ suggestion: EventItem) {
        title = suggestion.title
        startMinute = suggestion.startMinute
        endMinute = suggestion.endMinute
        iconName = suggestion.iconName
        notes = suggestion.notes
        repeatWeeks = suggestion.repeatWeeks
        repeatDays = suggestion.repeatDays ?? 0
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let event else {
            if let prefillDate { date = prefillDate }
            return
        }
        title = event.title
        date = event.date
        startMinute = event.startMinute
        endMinute = event.endMinute
        iconName = event.iconName
        notes = event.notes
        repeatWeeks = event.repeatWeeks
        repeatDays = event.repeatDays ?? 0
    }

    private func save() throws {
        let name = title.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { throw FormSaveError.emptyTitle }
        guard endMinute > startMinute else { throw FormSaveError.invalidTimeRange }
        if let event {
            event.title = name
            event.date = DayMath.startOfDay(date)
            event.startMinute = startMinute
            event.endMinute = endMinute
            event.iconName = iconName
            event.notes = notes
            event.repeatWeeks = repeatWeeks
            event.repeatDays = repeatDays == 0 ? nil : repeatDays
        } else {
            context.insert(
                EventItem(
                    title: name,
                    date: DayMath.startOfDay(date),
                    startMinute: startMinute,
                    endMinute: endMinute,
                    iconName: iconName,
                    notes: notes,
                    repeatWeeks: repeatWeeks,
                    repeatDays: repeatDays
                )
            )
        }
        try context.save()
    }
}
