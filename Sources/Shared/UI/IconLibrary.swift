import Foundation

/// Velká nabídka SF Symbolů pro výběr ikony.
/// Názvy jsou anglické (tak je systém pojmenovává), hledání zvládá i češtinu.
enum IconLibrary {
    struct Group: Identifiable {
        var id: String { title }
        let title: String
        let icons: [String]
    }

    static let groups: [Group] = [
        Group(title: "Škola", icons: [
            "book.closed.fill", "book.fill", "books.vertical.fill", "text.book.closed.fill",
            "character.book.closed.fill", "graduationcap.fill", "backpack.fill", "pencil",
            "pencil.and.ruler.fill", "pencil.and.outline", "highlighter", "scribble",
            "doc.text.fill", "doc.richtext.fill", "newspaper.fill", "quote.bubble.fill",
            "textformat", "textformat.abc", "character.textbox", "character.bubble.fill",
            "text.bubble.fill", "list.bullet.rectangle.fill", "checklist", "ruler.fill",
            "paperclip", "folder.fill", "tray.fill", "archivebox.fill"
        ]),
        Group(title: "Matematika a věda", icons: [
            "function", "x.squareroot", "plus.forwardslash.minus", "plusminus",
            "divide", "multiply", "sum", "percent", "number", "atom", "flask.fill",
            "testtube.2", "drop.fill", "bolt.fill", "bolt.circle.fill", "waveform.path",
            "waveform", "gyroscope", "magnet", "tornado", "wind", "thermometer",
            "sun.max.fill", "moon.stars.fill", "cloud.fill", "cloud.rain.fill",
            "snowflake", "flame.fill", "lightbulb.fill", "brain.head.profile"
        ]),
        Group(title: "Příroda", icons: [
            "leaf.fill", "tree.fill", "camera.macro", "ant.fill", "ladybug.fill",
            "bird.fill", "fish.fill", "pawprint.fill", "hare.fill", "tortoise.fill",
            "dog.fill", "cat.fill", "carrot.fill", "apple.logo"
        ]),
        Group(title: "Zeměpis a dějepis", icons: [
            "globe.europe.africa.fill", "globe.americas.fill", "globe.asia.australia.fill",
            "globe", "map.fill", "mountain.2.fill", "water.waves", "building.columns.fill",
            "building.2.fill", "castle.fill", "hourglass", "scroll.fill", "crown.fill",
            "shield.fill", "flag.fill", "signpost.right.fill", "location.fill", "pin.fill"
        ]),
        Group(title: "Jazyky", icons: [
            "character.bubble.fill", "character.cursor.ibeam", "bubble.left.and.bubble.right.fill",
            "captions.bubble.fill", "ear.fill", "mouth.fill", "text.bubble.fill",
            "character.book.closed.fill", "textformat.size", "abc"
        ]),
        Group(title: "Informatika", icons: [
            "desktopcomputer", "laptopcomputer", "keyboard.fill", "computermouse.fill",
            "chevron.left.forwardslash.chevron.right", "terminal.fill", "externaldrive.fill",
            "server.rack", "wifi", "network", "cpu", "memorychip", "opticaldisc.fill",
            "printer.fill", "gamecontroller.fill"
        ]),
        Group(title: "Umění a hudba", icons: [
            "paintpalette.fill", "paintbrush.fill", "paintbrush.pointed.fill", "pencil.tip",
            "music.note", "music.note.list", "music.quarternote.3", "piano", "guitars.fill",
            "mic.fill", "headphones", "theatermasks.fill", "film.fill", "camera.fill",
            "photo.fill", "crop", "scissors"
        ]),
        Group(title: "Sport", icons: [
            "figure.run", "figure.walk", "figure.strengthtraining.traditional",
            "figure.basketball", "figure.soccer", "figure.volleyball", "figure.swimming",
            "figure.yoga", "figure.dance", "sportscourt.fill", "tennisball.fill",
            "basketball.fill", "soccerball", "volleyball.fill", "dumbbell.fill",
            "trophy.fill", "medal.fill", "bicycle", "scooter"
        ]),
        Group(title: "Lidé", icons: [
            "person.fill", "person.2.fill", "person.3.fill", "person.crop.circle.fill",
            "figure.2.and.child.holdinghands", "heart.fill", "hand.thumbsup.fill",
            "face.smiling", "eyes", "hand.raised.fill"
        ]),
        Group(title: "Běžný den", icons: [
            "cup.and.saucer.fill", "fork.knife", "takeoutbag.and.cup.and.straw.fill",
            "birthday.cake.fill", "cart.fill", "bag.fill", "creditcard.fill", "gift.fill",
            "house.fill", "bed.double.fill", "alarm.fill", "clock.fill", "calendar",
            "calendar.badge.clock", "bell.fill", "envelope.fill", "phone.fill",
            "paperplane.fill", "tram.fill", "bus.fill", "car.fill", "airplane",
            "fuelpump.fill", "cross.case.fill", "pills.fill", "stethoscope", "syringe.fill",
            "bandage.fill"
        ]),
        Group(title: "Symboly", icons: [
            "star.fill", "sparkles", "checkmark.seal.fill", "exclamationmark.triangle.fill",
            "questionmark.circle.fill", "info.circle.fill", "gearshape.fill",
            "wrench.and.screwdriver.fill", "hammer.fill", "key.fill", "lock.fill",
            "magnifyingglass", "link", "tag.fill", "bookmark.fill", "trash.fill",
            "arrow.clockwise", "cloud.sun.fill", "circle.grid.2x2.fill", "square.grid.2x2.fill"
        ])
    ]

    static let all: [String] = {
        var seen = Set<String>()
        return groups.flatMap(\.icons).filter { seen.insert($0).inserted }
    }()

    /// Česká slova, podle kterých se ikony hledají a doporučují.
    static let keywords: [String: [String]] = [
        "matematika": ["function", "x.squareroot", "plus.forwardslash.minus", "sum", "number"],
        "matika": ["function", "x.squareroot", "sum"],
        "cestina": ["text.book.closed.fill", "character.book.closed.fill", "textformat"],
        "cjl": ["text.book.closed.fill", "character.book.closed.fill"],
        "anglictina": ["character.bubble.fill", "globe.europe.africa.fill", "text.bubble.fill"],
        "aj": ["character.bubble.fill", "text.bubble.fill"],
        "nemcina": ["character.textbox", "text.bubble.fill"],
        "spanelstina": ["character.bubble.fill", "globe.americas.fill"],
        "france": ["character.bubble.fill", "globe.europe.africa.fill"],
        "dejepis": ["hourglass", "building.columns.fill", "scroll.fill", "crown.fill"],
        "zemepis": ["globe.europe.africa.fill", "map.fill", "mountain.2.fill"],
        "fyzika": ["atom", "bolt.fill", "waveform.path", "magnet"],
        "chemie": ["flask.fill", "testtube.2", "drop.fill"],
        "biologie": ["leaf.fill", "ant.fill", "tree.fill", "ladybug.fill"],
        "prirodopis": ["leaf.fill", "tree.fill", "bird.fill"],
        "informatika": ["desktopcomputer", "keyboard.fill", "chevron.left.forwardslash.chevron.right"],
        "it": ["desktopcomputer", "terminal.fill"],
        "telesna": ["figure.run", "sportscourt.fill", "basketball.fill", "trophy.fill"],
        "telocvik": ["figure.run", "sportscourt.fill", "dumbbell.fill"],
        "tv": ["figure.run", "sportscourt.fill"],
        "hudba": ["music.note", "piano", "music.quarternote.3", "headphones"],
        "hudebka": ["music.note", "piano", "mic.fill"],
        "vytvarka": ["paintpalette.fill", "paintbrush.fill", "scribble"],
        "vytvarne": ["paintpalette.fill", "paintbrush.fill"],
        "obcanka": ["person.3.fill", "building.columns.fill", "flag.fill"],
        "obcan": ["person.3.fill", "flag.fill"],
        "pracovni": ["hammer.fill", "wrench.and.screwdriver.fill"],
        "dilny": ["hammer.fill", "wrench.and.screwdriver.fill"],
        "ekonomika": ["creditcard.fill", "percent", "cart.fill"],
        "pravo": ["shield.fill", "building.columns.fill"],
        "psychologie": ["brain.head.profile", "heart.fill"],
        "spanek": ["bed.double.fill", "moon.stars.fill"],
        "jidelna": ["fork.knife", "cup.and.saucer.fill"],
        "obed": ["fork.knife", "takeoutbag.and.cup.and.straw.fill"],
        "trenink": ["figure.run", "dumbbell.fill", "trophy.fill"],
        "zapas": ["sportscourt.fill", "trophy.fill", "medal.fill"],
        "krouzek": ["person.3.fill", "star.fill"],
        "doktor": ["cross.case.fill", "stethoscope", "pills.fill"],
        "nakup": ["cart.fill", "bag.fill"],
        "cesta": ["airplane", "tram.fill", "car.fill"],
        "dovolena": ["airplane", "sun.max.fill", "water.waves"],
        "narozeniny": ["birthday.cake.fill", "gift.fill", "sparkles"],
        "svatek": ["flag.fill", "sparkles", "gift.fill"],
        "kniha": ["book.fill", "books.vertical.fill"],
        "ucebnice": ["book.closed.fill", "books.vertical.fill"],
        "projekt": ["checklist", "list.bullet.rectangle.fill"],
        "referat": ["doc.text.fill", "mic.fill"],
        "test": ["checklist", "pencil.and.ruler.fill"],
        "pisemka": ["checklist", "pencil.and.ruler.fill"],
        "ukol": ["checklist", "pencil"]
    ]

    static func normalized(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Ikony, které sedí k názvu předmětu nebo události.
    static func suggestions(for text: String) -> [String] {
        let query = normalized(text)
        guard !query.isEmpty else { return [] }

        var result: [String] = []
        for (word, icons) in keywords {
            let key = normalized(word)
            if key.count >= 3, query.contains(key) || key.contains(query) {
                result.append(contentsOf: icons)
            }
        }
        if result.isEmpty {
            result = all.filter { normalized($0).contains(query) }
        }

        var seen = Set<String>()
        return result.filter { seen.insert($0).inserted }
    }

    /// Filtruje knihovnu podle hledaného výrazu. Prázdný dotaz vrací vše.
    static func matches(_ icon: String, query: String) -> Bool {
        let needle = normalized(query)
        guard !needle.isEmpty else { return true }
        if normalized(icon).contains(needle) { return true }
        return keywords.contains { word, icons in
            icons.contains(icon) && normalized(word).contains(needle)
        }
    }
}
