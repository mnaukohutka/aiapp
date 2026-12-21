# Osa 0.7.1.2 — nativní navigace a widgety

Opravná verze navazuje na 0.7.1.1. Marketingová verze zůstává `0.7.1`,
build je `31`; veřejné označení vydání je `0.7.1.2`.

## Změny
- iPad používá nativní `NavigationSplitView` s postranním panelem Přehled, Plán a
  Nastavení. Zmizela ručně vyráběná pravá lišta i dvě větve rozvržení.
- Detail hodiny, písemky a úkolu se otevírá v `NavigationStack`; formuláře
  se otevírají jako listy s výškami medium a large.
- Řádky v Plánu mají chevron a celá plocha kromě zaškrtávacího tlačítka
  vede na detail.
- Onboarding nabízí hledatelný výběr okresu místo dlouhého menu.
- Prázdný den má jedno výrazné tlačítko Přidat s volbou písemky, úkolu
  nebo události.
- Widget Dnešní rozvrh zobrazuje i vlastní události, které nejsou v rozvrhu,
  a používá systémovou typografii místo pevných velikostí písma.
- Widget Písemky a úkoly používá stejnou typografii a mono číslice u časů.
- Confetti se spustí až po splnění posledního otevřeného úkolu.

## Ověření
- Logické testy prošly.
- CI archivuje `Osa` i `OsaFocus`, ověřuje Watch a widgety a vytváří IPA.
