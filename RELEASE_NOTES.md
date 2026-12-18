# Osa 0.5.6 — zpět systémové plus

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Tlačítko +

- Zpět je systémová záložka se search rolí. Plus tak kreslí iOS sám jako
  samostatné kolečko vedle záložek a nic se nemůže rozejít s lištou.
- **Dlouhé podržení je pryč.** Systémová záložka ho neumí a ruční otevření
  formuláře je stejně rychlé. Z Nastavení zmizela i volba „Podržení tlačítka +“.
- Na iPadu zůstává plus v pravém dolním rohu mimo záložky.

## Beze změny

- Konfety po odškrtnutí domácího úkolu.
- Widgety: widget pozná, jestli mu chybí App Group, nebo jen data.
- Nastavení → Widgety ukáže stav sdíleného úložiště a umí data obnovit.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
