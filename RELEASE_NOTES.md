# Osa 0.5.5 — podržení, iPad a konfety

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Tlačítko +

- **Dlouhé podržení zase funguje.** Systémová záložka se search rolí podržení
  neumí, proto je plus zase vlastní tlačítko se sklem. Klepnutí otevře nabídku,
  podržení spustí předvolenou akci.
- Na iPhonu stojí plus hned vedle záložek, na vlastním kusu skla.
- **Na iPadu je plus v pravém dolním rohu**, mimo záložky. Záložky zůstávají
  systémové.

## Konfety

Když odškrtneš domácí úkol, přes obrazovku přiletí konfety. Funguje to v Plánu
i v detailu hodiny. Kdo má zapnuté Omezení pohybu, konfety nedostane — je to
záměr, ne chyba.

## Widgety

Bez změny: widget pozná, jestli mu chybí App Group, nebo jen data.
Nastavení → Widgety ukáže stav sdíleného úložiště a umí data obnovit.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
