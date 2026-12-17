import Foundation

/// Barva v podobě složek RGB. Záměrně bez SwiftUI, aby šla použít i v čisté logice.
struct PaletteColor: Hashable, Codable {
    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init?(hex: String) {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let number = UInt32(value, radix: 16) else { return nil }
        self.red = Double((number >> 16) & 0xFF) / 255
        self.green = Double((number >> 8) & 0xFF) / 255
        self.blue = Double(number & 0xFF) / 255
    }

    var hex: String {
        String(format: "#%02X%02X%02X",
               Int((red * 255).rounded()),
               Int((green * 255).rounded()),
               Int((blue * 255).rounded()))
    }
}

/// Deterministická paleta. Stejný název předmětu má vždy stejnou barvu.
enum Palette {
    /// Vyladěné barvy se slušným kontrastem ve světlém i tmavém režimu.
    static let all: [PaletteColor] = [
        "#E5484D", "#F76B15", "#FFB224", "#46A758",
        "#12A594", "#0091FF", "#3E63DD", "#8E4EC6",
        "#D6409F", "#E93D82", "#6E56CF", "#AD7F58"
    ].compactMap(PaletteColor.init(hex:))

    /// Nabídka akcentových barev v nastavení.
    static let accents: [PaletteColor] = [
        "#0091FF", "#46A758", "#F76B15", "#E5484D",
        "#8E4EC6", "#D6409F", "#12A594", "#6E56CF"
    ].compactMap(PaletteColor.init(hex:))

    static func index(for name: String) -> Int {
        guard !all.isEmpty else { return 0 }
        return Int(stableHash(normalized(name)) % UInt64(all.count))
    }

    static func color(for name: String) -> PaletteColor {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return all[0] }
        return all[index(for: trimmed)]
    }

    static func color(hex: String) -> PaletteColor {
        PaletteColor(hex: hex) ?? all[0]
    }

    /// Normalizace bez ohledu na velikost písmen, diakritiku a mezery.
    static func normalized(_ name: String) -> String {
        name
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "cs_CZ"))
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
    }

    /// FNV-1a. `hashValue` v Swiftu je náhodně solený, proto vlastní hash.
    static func stableHash(_ value: String) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return hash
    }
}
