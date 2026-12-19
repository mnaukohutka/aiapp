import SwiftUI

/// Výchozí build Osa je záměrně bez Family Controls entitlementu.
/// Režim učení proto vysvětlíme, místo abychom ho tiše skryli.
struct FocusUnavailableView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Režim učení není v této verzi", systemImage: "brain.head.profile")
        } description: {
            Text("Tato IPA je sestavená bez Screen Time oprávnění. Režim učení je v samostatném buildu OsaFocus, který vyžaduje schválený Family Controls entitlement pro aplikaci i rozšíření DeviceActivity.")
        }
    }
}

struct FocusUnavailableSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            FocusUnavailableView()
                .navigationTitle("Režim učení")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Zavřít") { dismiss() }
                    }
                }
        }
    }
}
