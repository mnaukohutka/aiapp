# Osa 0.5.9 — plus v liště, odpadlá hodina, knihovna ikon

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Plus je zase v liště

Plus je systémová záložka se search rolí, takže stojí v liště vedle ostatních
záložek a iOS ho kreslí sám. Klepnutí otevře nabídku čtyř akcí.

Nabídka se teď kreslí nad vším ostatním a zavírací plocha je pod tlačítky,
takže klepnutí na akci nemůže zmizet. V 0.5.6 se nabídka vůbec nevykreslila,
proto plus „nic nedělalo“.

## Odpadlá hodina

Když zapneš „Odpadlá hodina“, formulář už nechce předmět ani učitele.
Hodina se jen škrtne a předmět se vezme z rozvrhu.

## Knihovna ikon

U každého výběru ikony je nové tlačítko **Další**. Otevře celou knihovnu
systémových ikon:

- nahoře **Doporučené** podle názvu předmětu nebo události (třeba „fyzika“
  nabídne atom, blesk a magnet),
- hledání podle anglického názvu ikony i českého slova (matematika, dějepis,
  tělocvik, oběd…),
- skupiny Škola, Matematika a věda, Příroda, Zeměpis a dějepis, Jazyky,
  Informatika, Umění a hudba, Sport, Lidé, Běžný den, Symboly.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
