import SwiftUI
import SwiftData

struct BellTimesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var entries: [TimetableEntry]
    @Query private var substitutions: [Substitution]
    @Query private var exams: [Exam]
    @Query private var homework: [Homework]

    @State private var editing: BellTime?
    @State private var isCreating = false
    @State private var errorMessage: String?
    @State private var showsError = false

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
                            delete(bell)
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
                    isCreating = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Přidat čas zvonění")
            }
        }
        .sheet(item: $editing) { bell in
            BellEditorSheet(bell: bell)
        }
        .sheet(isPresented: $isCreating) {
            BellEditorSheet(bell: nil)
        }
        .alert("Čas zvonění nejde smazat", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Nejdřív uprav záznamy, které tuto hodinu používají.")
        }
    }

    private func delete(_ bell: BellTime) {
        let period = bell.period
        let used = entries.contains { $0.period == period }
            || substitutions.contains { $0.period == period }
            || exams.contains { $0.period == period }
            || homework.contains { $0.period == period }
        guard !used else {
            errorMessage = "Hodinu \(period) používá rozvrh, suplování, písemka nebo úkol. Nejdřív je uprav."
            showsError = true
            return
        }
        context.delete(bell)
        FormSave.saveReporting(context)
    }
}

struct BellEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \BellTime.period) private var bells: [BellTime]
    @Query private var entries: [TimetableEntry]
    @Query private var substitutions: [Substitution]
    @Query private var exams: [Exam]
    @Query private var homework: [Homework]

    let bell: BellTime?

    @State private var period: Int = 0
    @State private var startMinute: Int = 8 * 60
    @State private var endMinute: Int = 8 * 60 + 45
    @State private var didLoad = false
    @State private var errorMessage: String?
    @State private var showsError = false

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
                    Button("Uložit", action: save)
                        .disabled(!isValid)
                }
            }
            .alert("Nepodařilo se uložit", isPresented: $showsError) {
                Button("Zkusit znovu", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Zkontroluj údaje a zkus to znovu.")
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        guard let bell else {
            period = (bells.map(\.period).max() ?? 0) + 1
            let start = (bells.last?.endMinute).map { $0 + 10 } ?? 8 * 60
            startMinute = start
            endMinute = start + 45
            return
        }
        period = bell.period
        startMinute = bell.startMinute
        endMinute = bell.endMinute
    }

    private func isUsed(_ period: Int) -> Bool {
        entries.contains { $0.period == period }
            || substitutions.contains { $0.period == period }
            || exams.contains { $0.period == period }
            || homework.contains { $0.period == period }
    }

    private func save() {
        guard isValid else { return }

        do {
            if bells.contains(where: { candidate in
                if let bell, candidate === bell { return false }
                return candidate.period == period
            }) {
                throw FormSaveError.duplicatePeriod(period)
            }

            if let bell, period != bell.period, isUsed(bell.period) {
                throw FormSaveError.usedBellPeriod(bell.period)
            }

            try FormSave.perform(context) {
                let target = bell ?? BellTime(period: period, startMinute: startMinute, endMinute: endMinute)
                if bell == nil { context.insert(target) }
                target.period = period
                target.startMinute = startMinute
                target.endMinute = endMinute
            }
            Haptics.success()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsError = true
        }
    }
}
