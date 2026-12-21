# Osa 0.7.1.3 — návrat postranního panelu a menu

Opravná verze vrací navigaci z 0.7.1.2 zpět na podobu 0.7.1.1.
Marketingová verze zůstává `0.7.1`, build je `32`; veřejné označení vydání
je `0.7.1.3`.

## Změny
- Hlavní menu je znovu `TabView` se záložkami Přehled, Plán a Nastavení.
- Na iPadu se vrací pravá postranní lišta s detailem hodiny, písemky nebo
  úkolu. Výběr v ose a v seznamu znovu otevírá detail v liště.
- Detail se už neotevírá přes `NavigationStack`; vrací se původní sheet
  v Přehledu a inline detail v Plánu.
- Zůstávají widgety s událostmi, hledatelný okres v onboardingu, formuláře
  s výškami medium/large a jedno tlačítko Přidat v prázdném dni.
- Confetti se stále spouští až po splnění posledního otevřeného úkolu.

## Ověření
- Logické testy projdou.
- CI archivuje `Osa` i `OsaFocus`, ověřuje Watch a widgety a vytváří IPA.
