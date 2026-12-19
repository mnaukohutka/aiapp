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

    init(hue: Double, saturation: Double, lightness: Double) {
        let normalizedHue = hue.truncatingRemainder(dividingBy: 360) / 360
        let h = normalizedHue < 0 ? normalizedHue + 1 : normalizedHue
        let s = min(max(saturation, 0), 1)
        let l = min(max(lightness, 0), 1)

        guard s > 0.0001 else {
            self.init(red: l, green: l, blue: l)
            return
        }

        let q = l < 0.5 ? l * (1 + s) : l + s - l * s
        let p = 2 * l - q

        func channel(_ t: Double) -> Double {
            var value = t
            if value < 0 { value += 1 }
            if value > 1 { value -= 1 }
            if value < 1.0 / 6.0 { return p + (q - p) * 6 * value }
            if value < 1.0 / 2.0 { return q }
            if value < 2.0 / 3.0 { return p + (q - p) * (2.0 / 3.0 - value) * 6 }
            return p
        }

        self.init(
            red: channel(h + 1.0 / 3.0),
            green: channel(h),
            blue: channel(h - 1.0 / 3.0)
        )
    }

    var hex: String {
        String(format: "#%02X%02X%02X",
               Int((red * 255).rounded()),
               Int((green * 255).rounded()),
               Int((blue * 255).rounded()))
    }

    var hue: Double {
        let maxValue = max(red, green, blue)
        let minValue = min(red, green, blue)
        let delta = maxValue - minValue
        guard delta > 0.0001 else { return 0 }

        let raw: Double
        if maxValue == red {
            raw = (green - blue) / delta + (green < blue ? 6 : 0)
        } else if maxValue == green {
            raw = (blue - red) / delta + 2
        } else {
            raw = (red - green) / delta + 4
        }
        return (raw * 60).truncatingRemainder(dividingBy: 360)
    }

    var saturation: Double {
        let maxValue = max(red, green, blue)
        let minValue = min(red, green, blue)
        let delta = maxValue - minValue
        guard delta > 0.0001 else { return 0 }
        let l = lightness
        return l > 0.5 ? delta / (2 - maxValue - minValue) : delta / (maxValue + minValue)
    }

    var lightness: Double {
        (max(red, green, blue) + min(red, green, blue)) / 2
    }

    /// Jemná varianta stejného odstínu. Pomáhá rozlišit předměty, které
    /// mají stejný základní index palety.
    func adjusted(variant: Int) -> PaletteColor {
        switch variant % 3 {
        case 1:
            return PaletteColor(
                hue: hue,
                saturation: max(0.35, saturation - 0.10),
                lightness: min(0.62, lightness + 0.06)
            )
        case 2:
            return PaletteColor(
                hue: hue,
                saturation: min(0.82, saturation + 0.02),
                lightness: max(0.36, lightness - 0.06)
            )
        default:
            return self
        }
    }

    func isSimilar(to other: PaletteColor) -> Bool {
        let hueDelta = min(abs(hue - other.hue), 360 - abs(hue - other.hue))
        return hueDelta < 20
            && abs(lightness - other.lightness) < 0.12
            && abs(saturation - other.saturation) < 0.18
    }

    /// Vzdálenost 0...1. Nejbližší je nula, protilehlý odstín jedna.
    func distance(to other: PaletteColor) -> Double {
        let hueDelta = min(abs(hue - other.hue), 360 - abs(hue - other.hue)) / 180
        return hueDelta * 0.72
            + abs(lightness - other.lightness) * 0.18
            + abs(saturation - other.saturation) * 0.10
    }
}

/// Deterministická paleta. Stejný název předmětu má vždy stejnou barvu.
enum Palette {
    /// 48 odstínů rozložených po celém barevném kruhu. Sousední indexy mají
    /// záměrně vzdálené odstíny, aby se podobné předměty neschovaly.
    static let all: [PaletteColor] = (0..<48).map { index in
        let hue = (Double(index) * 137.508).truncatingRemainder(dividingBy: 360)
        let saturation = 0.56 + Double(index % 3) * 0.04
        let lightness = 0.46 + Double((index / 3) % 3) * 0.025
        return PaletteColor(hue: hue, saturation: saturation, lightness: lightness)
    }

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
        let hash = stableHash(normalized(trimmed))
        let index = Int(hash % UInt64(all.count))
        let variant = Int((hash / UInt64(all.count)) % 3)
        return all[index].adjusted(variant: variant)
    }

    static func color(hex: String) -> PaletteColor {
        PaletteColor(hex: hex) ?? all[0]
    }

    /// Barvy pro sadu předmětů. Stejný předmět má v sadě stálou barvu.
    /// Pokud je jeho základní odstín podobný jinému, vybere se vzdálenější.
    static func contrastingColors(for names: [String]) -> [String: PaletteColor] {
        let keys = Set(names.map { normalized($0) }.filter { !$0.isEmpty }).sorted()
        var assigned: [PaletteColor] = []
        var result: [String: PaletteColor] = [:]

        for key in keys {
            let base = color(for: key)
            var candidate = base

            if assigned.contains(where: { $0.isSimilar(to: base) }) {
                let start = index(for: key)
                var best = base
                var bestDistance = -1.0

                for step in 0..<all.count {
                    let option = all[(start + step) % all.count]
                    let minDistance = assigned.map { $0.distance(to: option) }.min() ?? 1
                    if minDistance > bestDistance {
                        bestDistance = minDistance
                        best = option
                    }
                }
                candidate = best
            }

            result[key] = candidate
            assigned.append(candidate)
        }

        return result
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
