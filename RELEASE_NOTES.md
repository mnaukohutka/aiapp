# Osa 0.5.1 — dotažení detailů

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Opravy

- **Tlačítko + je součástí menu, ale oddělené.** Spodní lišta má tři záložky
  ve skleněném pouzdře a hned vedle stojí samostatné kolečko s +. Stejný vzor,
  jaký Apple používá pro Hledat v iOS 26.
- **Nabídka u + funguje.** Sklo se už nekreslí přímo na tlačítka, ale jako
  podklad, který nepřijímá doteky. Dřív skleněná vrstva polykala klepnutí,
  takže se menu otevřelo, ale položky nereagovaly.
- **Okna se po uložení zavřou sama.** Formulář suplování a události dřív
  `dismiss()` vůbec nevolal. Teď zavírání jistí i samotný rám formuláře.
- **Žádná předvybraná hodina.** Formuláře začínají na „Vybrat hodinu“ a hodinu
  doplní až návrh z rozvrhu podle předmětu a data. Suplování už nenabízí
  předvyplněný první předmět.
- **Odpadlá hodina mezi hodinami.** Přepínač je hned pod výběrem hodiny,
  ne až na konci formuláře.
- **Zrušit suplování.** Detail suplované hodiny má tlačítko „Zrušit suplování“;
  hodina se vrátí k původnímu rozvrhu.
- **Události v detailu.** Klepnutí na událost v ose otevře detail s tlačítky
  Upravit a Smazat.
- **Denní opakování událostí.** Opakování nabízí Každý den, Každý týden
  a každé 2, 3 nebo 4 týdny.

## Z 0.5

- Widgety čtou sdílený JSON snímek a obnovují se po každé změně dat.
- Prázdný widget pozná chybějící data a poradí otevřít aplikaci.

## Známá omezení

- Widgety a Apple Watch potřebují app group `group.com.osa.app` v podpisovém
  profilu. V simulátoru to funguje bez podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
