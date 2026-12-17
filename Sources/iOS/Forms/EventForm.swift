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
    @State private var didLoad = false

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
            title: "Událost",
            saveTitle: "Uložit",
            canSave: canSave,
            onSave: save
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
                Picker("Opakování", selection: $repeatWeeks) {
                    ForEach(Defaults.eventRepeatOptions, id: \.weeks) { option in
                        Text(option.title).tag(option.weeks)
                    }
                }
            }

            Section("Ikona") {
                IconPickerGrid(selection: $iconName, icons: IconCatalog.events)
            }

            Section("Poznámka") {
                TextField("Popis", text: $notes, axis: .vertical)
                    .lineLimit(2...5)
            }
        }
    }

    private func apply(_ event: EventItem) {
        title = event.title
        startMinute = event.startMinute
        endMinute = event.endMinute
        iconName = event.iconName
        notes = event.notes
        repeatWeeks = event.repeatWeeks
    }

    private func save() {
        context.insert(
            EventItem(
                title: title.trimmingCharacters(in: .whitespaces),
                date: DayMath.startOfDay(date),
                startMinute: startMinute,
                endMinute: endMinute,
                iconName: iconName,
                notes: notes,
                repeatWeeks: repeatWeeks
            )
        )
        try? context.save()
        Haptics.success()
    }
}
