import SwiftUI

struct StoreStatusBanner: View {
    let issue: StoreIssue

    @Environment(StoreHealth.self) private var storeHealth
    @State private var showsDetails = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: issue.isCritical ? "exclamationmark.triangle.fill" : "externaldrive.badge.exclamationmark")
                .foregroundStyle(issue.isCritical ? Color.osaExam : Color.osaHomework)
            VStack(alignment: .leading, spacing: 1) {
                Text(issue.title)
                    .font(.caption.weight(.semibold))
                Text(issue.message)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            Button("Detail") { showsDetails = true }
                .font(.caption.weight(.semibold))
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
            if !issue.isCritical {
                Button {
                    storeHealth.clear()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Skrýt upozornění")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(.regularMaterial)
        .overlay(alignment: .bottom) {
            Divider()
        }
        .alert(issue.title, isPresented: $showsDetails) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(issue.message)
        }
    }
}

struct StoreUnavailableView: View {
    let error: Error?

    var body: some View {
        ContentUnavailableView {
            Label("Úložiště není dostupné", systemImage: "externaldrive.badge.xmark")
        } description: {
            Text("Osu se nepodařilo otevřít. Zkontroluj volné místo v zařízení a aplikaci restartuj.")
        } actions: {
            if let error {
                Text(error.localizedDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
    }
}
