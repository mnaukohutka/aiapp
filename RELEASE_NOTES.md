# Osa 0.6.2.1 — spolehlivější widgety, rozvrh a kalendář

Tato opravná verze navazuje na 0.6.2 a řeší regrese z prvního kola.

## Widgety
- Snímek z jiného dne se už nevydává za dnešní data.
- Widget výslovně ukáže „Data nejsou aktuální“.
- Po půlnoci tak nezůstane viset včerejší rozvrh bez varování.

## Rozvrh
- Kontrola kolizí respektuje střídavé týdny a začátek cyklu.
- Dvě hodiny ve stejném slotu v opačných týdnech už nejdou zakázat.
- Kolize různých hodin se ověřuje podle skutečného překryvu časů zvonění.
- Při úpravě lze nastavit začátek opakování.

## Kalendář
- Podzimní prázdniny 2026 jsou 29.–30. října.
- Vánoční prázdniny 2026/2027 končí 3. ledna 2027.
- Přibylo Velikonoční pondělí.

## Data a ovládání
- Detail události hledá záznam podle UUID, ne podle názvu a času.
- Animace osy používá UUID události.
- Přejmenování předmětu přenese i zkratku.
- Samostatné písemky a úkoly se už nepočítají jako vyučovací hodiny.
- Hodinky nevybírají odpadlou ani konfliktní položku jako aktuální.
- Neúspěšný přenos na hodinky zůstane připravený k opakování.
- Kritické upozornění na dočasné úložiště nejde skrýt.
- Při chybě uložení úkolu se nespustí oslava.
- Smazání používaného času zvonění se odmítne s vysvětlením.

## Ověření
- Projekt je připravený pro build 25.
- Před vydáním je potřeba projít plný Xcode build a ruční scénáře na zařízení.
