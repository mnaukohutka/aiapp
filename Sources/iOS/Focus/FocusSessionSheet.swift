#if FOCUS_MODE
import SwiftUI

struct FocusSessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    private var service: FocusService { FocusService.shared }

    let kind: FocusKind
    let title: String

    @State private var minutes: Int
    @State private var isStarting = false
    @State private var errorMessage: String?
    @State private var showsError = false

    init(kind: FocusKind, title: String, settings: SettingsStore) {
        self.kind = kind
        self.title = title
        let defaultMinutes = kind == .study ? settings.focus.studyMinutes : settings.focus.focusMinutes
        _minutes = State(initialValue: FocusLimits.clamped(defaultMinutes))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Režim", value: kind.title)
                    if !title.isEmpty {
                        Text(title)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Stepper(value: $minutes, in: FocusLimits.minimumMinutes...FocusLimits.maximumMinutes, step: 5) {
                        LabeledContent("Délka", value: "\(minutes) min")
                    }
                } footer: {
                    if crossesMidnight {
                        Text("Režim musí skončit do půlnoci. Zvol kratší dobu nebo ho spusť později.")
                            .foregroundStyle(.orange)
                    } else {
                        Text("Vybrané aplikace se zablokují hned po spuštění a odblokují se po uplynutí doby.")
                    }
                }

                if service.selectedAppCount == 0 {
                    Section {
                        Label("Nejdřív vyber aplikace v Nastavení → Režim učení.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isStarting ? "Spouštím…" : "Spustit") {
                        Task { await start() }
                    }
                    .disabled(isStarting || service.selectedAppCount == 0 || crossesMidnight)
                }
            }
            .alert("Režim se nepodařilo spustit", isPresented: $showsError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Zkus to znovu.")
            }
        }
    }

    private var crossesMidnight: Bool {
        guard let end = DayMath.calendar.date(byAdding: .minute, value: minutes, to: .now) else {
            return true
        }
        return !DayMath.calendar.isDate(.now, inSameDayAs: end)
    }

    private func start() async {
        isStarting = true
        defer { isStarting = false }
        do {
            try await service.start(kind: kind, title: title, minutes: minutes)
            Haptics.success()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showsError = true
        }
    }
}
#endif
