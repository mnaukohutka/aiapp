# Osa 0.2

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Novinky

- **iPad**: aplikace se hlásí jako iPhone + iPad, na iPadu podporuje všechny
  orientace, postranní lištu záložek (iOS 18+) a čitelnou šířku časové osy.
- **Widgety ve všech velikostech**: malý, střední, velký a extra velký (iPad)
  pro oba widgety, nově i kruhový náhled na zamykací obrazovce.
- Extra velký widget skládá hodiny a úkoly do dvou sloupců.
- Widgety respektují přebarvování na zamykací obrazovce (`widgetAccentable`,
  `widgetRenderingMode`), nespoléhají jen na barvu.
- Prázdniny a volno zůstávají: bez hodin, písemek, úkolů i připomínek.
- **Přístupnost**: VoiceOver popisuje každou hodinu celou větou (čas, předmět,
  učitel, písemka, úkol, suplování), přepínač dnů hlásí stavy a den v týdnu,
  tlačítka ikon mají popisky. Přepínač dnů roste s Dynamic Type.
- **Reduce Motion**: pozdrav, nabídka i přechody respektují omezení pohybu.
- **Deep links**: klepnutí na widget otevře Přehled, na widget úkolů Plán.
- Build 4.

## Z 0.1

- Časová osa dne s poměrovým rozložením, čerchovanými mezerami a plynulým
  vybarvováním podle aktuálního času.
- Přepínač dnů s prioritou barev, úvodní pozdrav.
- Plán písemek a úkolů s filtrem a odškrtáváním.
- Rychlé akce tlačítka + včetně dlouhého podržení.
- Nastavení zvonění, předmětů, hodin s periodicitou, zkratek, akcentu
  a notifikací.
- Apple Watch s aktuální a následující hodinou.

## Známá omezení

- IPA není podepsaná. Notifikace, widgety a synchronizace s hodinkami vyžadují
  podpis s platným provizním profilem.
- CloudKit synchronizace není zapnutá, data jsou lokální.
