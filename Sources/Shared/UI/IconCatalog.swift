import Foundation

/// Nabídka systémových ikon pro předměty i události.
enum IconCatalog {
    static let subjects: [String] = [
        "book.closed.fill", "function", "x.squareroot", "text.book.closed.fill",
        "character.bubble.fill", "character.book.closed.fill", "atom", "flask.fill",
        "building.columns.fill", "globe.europe.africa.fill", "leaf.fill", "figure.run",
        "desktopcomputer", "music.note", "paintpalette.fill", "person.2.fill",
        "pencil.and.ruler.fill", "ruler.fill", "theatermasks.fill", "brain.head.profile"
    ]

    static let events: [String] = [
        "star.fill", "calendar", "clock.fill", "figure.run", "sportscourt.fill",
        "music.note", "person.2.fill", "book.fill", "paintbrush.fill", "airplane",
        "bus.fill", "cross.case.fill", "birthday.cake.fill", "theatermasks.fill",
        "gamecontroller.fill", "leaf.fill", "cup.and.saucer.fill", "cart.fill",
        "film.fill", "graduationcap.fill"
    ]

    static let all: [String] = subjects + events

    static func isValid(_ name: String) -> Bool {
        all.contains(name)
    }

    static func label(for name: String) -> String {
        labels[name] ?? "Ikona"
    }

    private static let labels: [String: String] = [
        "book.closed.fill": "Kniha",
        "function": "Matematika",
        "x.squareroot": "Odmocnina",
        "text.book.closed.fill": "Čítanka",
        "character.bubble.fill": "Jazyk",
        "character.book.closed.fill": "Slovník",
        "atom": "Fyzika",
        "flask.fill": "Chemie",
        "building.columns.fill": "Dějiny",
        "globe.europe.africa.fill": "Zeměpis",
        "leaf.fill": "Příroda",
        "figure.run": "Tělocvik",
        "desktopcomputer": "Informatika",
        "music.note": "Hudba",
        "paintpalette.fill": "Výtvarka",
        "person.2.fill": "Skupina",
        "pencil.and.ruler.fill": "Rýsování",
        "ruler.fill": "Pravítko",
        "theatermasks.fill": "Divadlo",
        "brain.head.profile": "Učení",
        "star.fill": "Hvězda",
        "calendar": "Kalendář",
        "clock.fill": "Hodiny",
        "sportscourt.fill": "Sport",
        "book.fill": "Kniha",
        "paintbrush.fill": "Malování",
        "airplane": "Letadlo",
        "bus.fill": "Autobus",
        "cross.case.fill": "Zdraví",
        "birthday.cake.fill": "Narozeniny",
        "gamecontroller.fill": "Hra",
        "cup.and.saucer.fill": "Odpočinek",
        "cart.fill": "Nákup",
        "film.fill": "Film",
        "graduationcap.fill": "Škola"
    ]
}
