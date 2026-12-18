# Osa 0.5.7 — funkční plus, delší opakování, viditelný Plán

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Tlačítko + a nabídka

Nabídku teď kreslí systém (`confirmationDialog`). Je to nativní seznam akcí,
který nemůže spolknout klepnutí — tím trpěla všechna předchozí vlastní menu.
Klepnutí na + otevře nabídku čtyř akcí, výběr otevře formulář.

## Suplování

Formulář nově napíše, když chybí hodina: „Vyber hodinu, bez ní se suplování
neuloží.“ Dřív bylo jen zašedlé Uložit a nebylo poznat proč.

## Opakování

Více možností a delší intervaly:

- rozvrh: každý týden, každé 2, 3, 4, 6, 8 nebo 12 týdnů, plus „Vlastní…“
  s volbou 1–20 týdnů,
- události: každý den, každý týden, každé 2, 3, 4, 6, 8 nebo 12 týdnů,
  plus „Vlastní…“ s volbou 1–20 týdnů.

## Plán

Nadpis „Plán“ byl schovaný pod filtrem. Filtr je teď první řádek seznamu,
takže velký nadpis je vidět.

## Beze změny

- iPad: plus v pravém dolním rohu.
- Konfety po odškrtnutí domácího úkolu.
- Widgety: widget pozná, jestli mu chybí App Group, nebo jen data.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
