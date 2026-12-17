# Osa 0.5 — oprava widgetů a návrat nativní lišty

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Opravy

- **Widgety**: aplikace po každé změně dat zapíše snímek do sdíleného úložiště
  (app group) a zavolá `WidgetCenter.reloadAllTimelines()`. Widget už neotvírá
  databázi, čte hotový JSON, takže se načte rychle a nepadá.
  Snímek se obnovuje při startu, po každém uložení, po návratu do aplikace
  a po přepnutí zkratek. Widgety respektují nastavení zkratek předmětů.
- **Hlavní nabídka**: zpět nativní lišta záložek (TabView). Tlačítko + sedí na
  její úrovni; na iOS 26 se zarovná k plovoucí liště, na starším systému je
  o kus výš, aby nepřekrývalo záložku Nastavení.
- Nabídka rychlých akcí se otevírá nad tlačítkem +.
- Snímek pro widgety se počítá znovu, když je z jiného dne, takže widget
  nezůstane viset na včerejším rozvrhu.
- Prázdný widget už neříká „Volný den“, ale poradí „Otevři Osu“ — pozná totiž
  rozdíl mezi volným dnem a chybějícími daty.
- Build 8.

## Z 0.4

- Pulzující bod aktuálního času, haptika a pružinové odškrtnutí úkolů.
- Kontextový pozdrav, atmosféra dne, odpočet do konce školy a do víkendu.

## Z 0.3

- Detail hodiny, našeptávání témat a zadání, předvyplnění písemky i úkolu.

## Z 0.2

- iPad, všechny velikosti widgetů, deep linky, VoiceOver, Dynamic Type.

## Známá omezení

- Widgety a Apple Watch potřebují app group `group.com.osa.app` v podpisovém
  profilu. U nepodepsané bety se data do widgetů nedostanou, protože systém
  sdílený kontejner nepovolí.
- Notifikace vyžadují povolení; bez podpisu je aplikace po čase vyprší.
