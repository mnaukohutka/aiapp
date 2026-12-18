# Osa 0.5.3 — plus vedle záložek a diagnostika widgetů

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Spodní lišta

- Tři záložky leží na jednom kusu skla, tlačítko + stojí hned vedle nich
  na vlastním kusu skla. Stejné schéma, jaké Apple popisuje pro iOS 26:
  záložky v jedné kapsli, poslední akce sama v kolečku.
- Sklo kreslí systémový `glassEffect` (Liquid Glass). Vrstva skla nepřijímá
  doteky, takže záložky i nabídka reagují.
- Nabídka se otevírá nad lištou jako součást spodní oblasti.

## Widgety

Widget nemůže číst data aplikace bez App Group. Nepodepsaná IPA ji nemá,
proto widget běží v prázdném sandboxu. Nově to widget řekne přímo:

- „Chybí App Group“ + „Widget nemá přístup k datům.“ = chybí oprávnění.
- „Otevři Osu“ + „Rozvrh se načte po otevření aplikace.“ = oprávnění je,
  jen se ještě neuložil snímek.

Jak App Group zapnout:

1. Otevři projekt Osa v Xcode.
2. U cílů Osa i OsaWidgets jdi na Signing & Capabilities.
3. Přidej App Groups a zapni `group.com.osa.app` u obou.
4. Spusť aplikaci z Xcode na zařízení.

V simulátoru App Group funguje i bez podpisu. Stav ověříš v aplikaci:
Nastavení → Widgety (sdílené úložiště, čas posledních dat, tlačítko Obnovit).

Dále: snímek se ukládá do sdílených UserDefaults i do souboru
`osa-widget.json`, dekódování je tolerantní ke starším snímkům.

## Z 0.5.2

- Systémová lišta záložek a samostatné tlačítko +.
- Diagnostika widgetů v Nastavení.

## Známá omezení

- Bez podpisu s App Group widgety data neuvidí.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
