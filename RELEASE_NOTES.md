# Osa 0.5.2 — systémové menu a widgety

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Spodní menu

- Zpět je systémová lišta záložek (`TabView`). Na iOS 26 ji systém kreslí
  vlastním Liquid Glass efektem, takže vypadá přesně jako v ostatních
  aplikacích.
- Tlačítko + je samostatné skleněné kolečko na stejné úrovni jako lišta,
  kousek stranou. Sklo je systémové (`glassEffect`), ale kreslené jako podklad,
  takže nepolyká doteky — nabídka i záložky reagují.

## Widgety

- Snímek se ukládá dvakrát: do sdílených `UserDefaults` a do souboru
  `osa-widget.json` ve sdíleném kontejneru. Když jedno selže, widget zkusí
  druhé.
- Widget rozliší „volný den“ od „nemám data“. Prázdný den ukáže Volný den,
  chybějící data ukážou „Otevři Osu“.
- V Nastavení je nová sekce Widgety: stav sdíleného úložiště, čas posledních
  dat a tlačítko Obnovit widgety.

### Proč widgety pořád ukazují „Otevři Osu“

Widget nemůže číst data aplikace bez App Group. Nepodepsaná IPA ji nemá, takže
widget běží v prázdném sandboxu. V Nastavení to uvidíš jako „Sdílené úložiště:
chybí“. Řešení je podepsat aplikaci i widget profilem, který App Group
obsahuje:

1. V Xcode otevři projekt Osa.
2. U cílů Osa i OsaWidgets jdi na Signing & Capabilities.
3. Přidej App Groups a zapni `group.com.osa.app` u obou.
4. Spusť aplikaci z Xcode na zařízení.

V simulátoru App Group funguje i bez podpisu.

## Z 0.5.1

- Žádná předvybraná hodina, odpadlá hodina mezi hodinami.
- Zrušení suplování a mazání událostí v detailu.
- Denní opakování událostí.
- Formuláře se po uložení zavřou samy.

## Známá omezení

- Bez podpisu s App Group widgety data neuvidí.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
