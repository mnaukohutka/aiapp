#if FOCUS_MODE
import SwiftUI
import FamilyControls
import UIKit

struct FocusSettingsView: View {
    @Environment(SettingsStore.self) private var settings
    private var service: FocusService { FocusService.shared }
    @State private var selection = FamilyActivitySelection()
    @State private var showPicker = false
    @State private var errorMessage: String?
    @State private var showsError = false

    private var focus: FocusPreferences { settings.focus }

    var body: some View {
        Form {
            Section {
                LabeledContent("Přístup ke Screen Time") {
                    Text(service.authorizationText)
                        .foregroundStyle(service.authorizationStatus == .approved ? .green : .orange)
                }

                if service.authorizationStatus != .approved {
                    Button {
                        Task {
                            await service.requestAuthorization()
                            if service.authorizationStatus == .denied {
                                errorMessage = "Přístup byl zamítnut. Povol ho v systémovém Nastavení → Osa → Screen Time."
                                showsError = true
                            }
                        }
                    } label: {
                        Label("Povolit přístup", systemImage: "checkmark.shield")
                    }

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Otevřít systémové nastavení", systemImage: "gear")
                    }
                }
            } header: {
                Text("Screen Time")
            } footer: {
                Text("Osa používá Screen Time jen k tomu, aby během učení nebo soustředění zablokovala aplikace, které si vybereš. Výběr zůstává v zařízení.")
            }

            Section {
                Button {
                    showPicker = true
                } label: {
                    LabeledContent {
                        Text("\(service.selectedAppCount)")
                    } label: {
                        Label("Vybrané aplikace", systemImage: "square.grid.2x2")
                    }
                }
                .disabled(service.authorizationStatus != .approved)

                if service.selectedAppCount == 0 {
                    Text("Vyber aplikace nebo kategorie, které se mají během režimu zablokovat.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Blokované aplikace")
            } footer: {
                Text("Výběr platí pro režim učení u písemek i režim soustředění u domácích úkolů.")
            }

            Section("Výchozí délka") {
                Stepper(value: Binding(
                    get: { FocusLimits.clamped(focus.studyMinutes) },
                    set: { value in settings.updateFocus { $0.studyMinutes = value } }
                ), in: FocusLimits.minimumMinutes...FocusLimits.maximumMinutes, step: 5) {
                    LabeledContent("Učení", value: "\(FocusLimits.clamped(focus.studyMinutes)) min")
                }
                Stepper(value: Binding(
                    get: { FocusLimits.clamped(focus.focusMinutes) },
                    set: { value in settings.updateFocus { $0.focusMinutes = value } }
                ), in: FocusLimits.minimumMinutes...FocusLimits.maximumMinutes, step: 5) {
                    LabeledContent("Soustředění", value: "\(FocusLimits.clamped(focus.focusMinutes)) min")
                }
            }

            if service.isActive {
                Section("Běží teď") {
                    LabeledContent(service.activeKind?.title ?? "Režim") {
                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            Text(service.remainingText)
                                .monospacedDigit()
                        }
                    }
                    if !service.activeTitle.isEmpty {
                        Text(service.activeTitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Button(role: .destructive) {
                        service.stop()
                    } label: {
                        Label("Ukončit režim", systemImage: "stop.circle")
                    }
                }
            }
        }
        .navigationTitle("Režim učení")
        .onAppear {
            if let saved = service.loadSelection() {
                selection = saved
            }
        }
        .task {
            if service.authorizationStatus == .notDetermined {
                await service.requestAuthorization()
            }
            while !Task.isCancelled {
                service.tick()
                try? await Task.sleep(for: .seconds(1))
            }
        }
        .sheet(isPresented: $showPicker, onDismiss: {
            service.saveSelection(selection)
        }) {
            FamilyActivityPicker(selection: $selection)
        }
        .alert("Režim se nepodařilo připravit", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Zkus to znovu.")
        }
    }
}
#endif
