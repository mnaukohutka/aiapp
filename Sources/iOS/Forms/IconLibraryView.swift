import SwiftUI

/// Výběr ikony z celé knihovny. Nahoře doporučené podle názvu, níž hledání a skupiny.
struct IconLibraryView: View {
    @Binding var selection: String
    var suggestionText: String = ""
    var accent: Color = .accentColor

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var suggestions: [String] {
        IconLibrary.suggestions(for: suggestionText)
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if !isSearching, !suggestions.isEmpty {
                        group("Doporučené", icons: suggestions)
                    }

                    ForEach(IconLibrary.groups) { section in
                        let icons = section.icons.filter { IconLibrary.matches($0, query: query) }
                        if !icons.isEmpty {
                            group(section.title, icons: icons)
                        }
                    }

                    if isSearching, !IconLibrary.all.contains(where: { IconLibrary.matches($0, query: query) }) {
                        Text("Nic nenalezeno. Zkus jiné slovo.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
            }
            .background(Color.osaBackground)
            .searchable(text: $query, prompt: "Hledat ikonu (třeba fyzika)")
            .navigationTitle("Ikony")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít") { dismiss() }
                }
            }
        }
    }

    private func group(_ title: String, icons: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 10)], spacing: 10) {
                ForEach(icons, id: \.self) { icon in
                    Button {
                        selection = icon
                        Haptics.impact(.light)
                        dismiss()
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(selection == icon ? accent.readableForeground : Color.primary)
                            .frame(width: 44, height: 44)
                            .background(
                                selection == icon ? accent : Color.osaFill,
                                in: .rect(cornerRadius: 12, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon)
                }
            }
        }
    }
}
