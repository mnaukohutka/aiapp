# Osa 0.6.2 — spolehlivá data, klidnější formuláře

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Data vydrží

- Ukládání je transakční. Když se zápis nepovede, aplikace změny vrátí a ukáže
  srozumitelnou chybu místo tichého selhání.
- Když hlavní databázi nejde otevřít, aplikace zkusí záložní umístění a potom
  dočasné úložiště. Stav úložiště je vidět v Nastavení a v horním banneru.
- Záznamy mají stabilní UUID. Opraví se i starší data, kde by po migraci
  vznikly duplicitní identifikátory.
- Přejmenování předmětu se propíše do rozvrhu, suplování, písemek i úkolů.
  Chybějící vazby se doplní podle názvu předmětu.

## Formuláře

- Písemka, úkol, událost, předmět, hodina i volno hlásí chybu při ukládání.
- Nový předmět nebo hodina se nevytvoří dvakrát. Duplicitní název předmětu
  a duplicitní hodina zvonění se odmítnou s vysvětlením.
- Událost nejde uložit s prázdným názvem nebo s koncem před začátkem.
- Formuláře se už neukládají rozpracované. Zavírají se až po úspěšném zápisu.
- Prázdný den nabídne rychlé přidání písemky, úkolu nebo události.

## Přehled a značky

- Tečky písemek a úkolů respektují prázdniny a svátky.
- V ose dne jsou vidět ikony písemky, úkolu a suplování přímo u hodiny.
- Souhrn dne ukáže počet hodin, písemek a úkolů, nebo „Volný den“.
- Barvy předmětů jsou stejné v seznamu, ose, detailu, widgetu i na Watch.

## Plynulejší běh

- Osa se překresluje jednou za minutu místo dvakrát za sekundu.
- Přechodová uvítací obrazovka zmizela. Den začíná rovnou přehledem.
- Vzhledové doplňky zůstávají jen tam, kde pomáhají orientaci.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
