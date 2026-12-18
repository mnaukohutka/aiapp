# Osa 0.5.4 — plus jako systémová záložka

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Spodní lišta

Tlačítko + je nově záložka se systémovou rolí `search`. iOS 26 ji sám
vysází jako samostatný kus skla na konci lišty — přesně ten vzor, který
Apple popisuje pro iOS 26: záložky na jedné kapsli, poslední akce sama
v kolečku hned vedle.

- Klepnutí na + otevře nabídku čtyř akcí, aniž by se změnila záložka.
- Podržení na starším systému otevře rovnou předvolenou akci.
- Na iOS 17 a 18 zůstává plovoucí skleněné tlačítko nad lištou.

## Widgety

Bez změny proti 0.5.3: widget pozná, jestli mu chybí App Group, nebo jen
data, a v Nastavení → Widgety je stav sdíleného úložiště.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
