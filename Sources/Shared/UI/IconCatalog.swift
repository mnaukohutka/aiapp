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
}
