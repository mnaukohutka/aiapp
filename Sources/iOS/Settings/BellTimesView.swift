import SwiftUI
import SwiftData

struct BellTimesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \BellTime.period) private var bells: [BellTime]

    @State private var editing: BellTime?

    var body: some View {
        List {
            Section {
                ForEach(bells) { bell in
                    Button {
                        editing = bell
                    } label: {
                        HStack {
                            Text("\(bell.period). hodina")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(DayMath.timeString(bell.startMinute)) – \(DayMath.timeString(bell.endMinute))")
                                .font(.body.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            context.delete(bell)
                            try? context.save()
                        } label: {
                            Label("Smazat", systemImage: "trash")
                        }
                    }
                }
            } footer: {
                Text("Hodiny v rozvrhu se vážou na číslo hodiny, ne na ručně psané časy.")
            }
        }
        .navigationTitle("Časy zvonění")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    addBell()
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat čas zvonění")
            }
        }
        .sheet(item: $editing) { bell in
            BellEditorSheet(bell: bell)
        }
    }

    private func addBell() {
        let nextPeriod = (bells.map(\.period).max() ?? 0) + 1
        let previous = bells.last
        let start = previous.map { $0.endMinute + 10 } ?? 8 * 60
        let bell = BellTime(period: nextPeriod, startMinute: start, endMinute: start + 45)
        context.insert(bell)
        try? context.save()
        editing = bell
    }
}

struct BellEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let bell: BellTime

    @State private var period: Int = 0
    @State private var startMinute: Int = 8 * 60
    @State private var endMinute: Int = 8 * 60 + 45
    @State private var didLoad = false

    private var isValid: Bool { endMinute > startMinute && period >= 0 }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper("Hodina \(period).", value: $period, in: 0...20)
                }
                Section("Čas") {
                    DatePicker("Začátek", selection: Binding.minutes($startMinute), displayedComponents: .hourAndMinute)
                    DatePicker("Konec", selection: Binding.minutes($endMinute), displayedComponents: .hourAndMinute)
                }
                if !isValid {
                    Text("Konec musí být po začátku.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("Hodina")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") {
                        bell.period = period
                        bell.startMinute = startMinute
                        bell.endMinute = endMinute
                        try? context.save()
                        dismiss()
                    }
                    .disabled(!isValid)
                }
            }
            .onAppear {
                guard !didLoad else { return }
                didLoad = true
                period = bell.period
                startMinute = bell.startMinute
                endMinute = bell.endMinute
            }
        }
    }
}
