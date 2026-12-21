# Osa 0.7.1.1 — přístupnost, barvy a widgety

Opravná verze navazuje na 0.7.1. Marketingová verze zůstává `0.7.1`,
build je `30`; veřejné označení vydání je `0.7.1.1`.

## Změny
- Odstraněno nefunkční nastavení akce pro dlouhé podržení tlačítka **+**
  z modelu nastavení i z README. Tlačítko **+** je nyní plovoucí a otevírá
  nabídku jedním klepnutím.
- Časová osa a hlavička Přehledu lépe rostou s Dynamic Type. Časy jsou
  čitelnější, texty se mohou zlomit do dvou řádků.
- Z nabídky akcentů zmizely zelená, oranžová a červená, aby nesplývaly
  s dneškem, písemkou a úkolem. Vybraný den má navíc výrazný obrys a písemka
  s úkolem používají ikony místo barevných teček.
- Větší dotykové plochy a popisky pro VoiceOver: zaškrtávání úkolů, focus
  tlačítka, výběr ikon a akcentů.
- Reduce Transparency nahrazuje průhledné sklo plnou plochou.
- Watch rozlišuje volno od chybějících dat a zobrazí samostatný stav „Volno“.
- Pozdrav zůstává 7 sekund, nezkracuje se při zapnutém VoiceOveru a po sbalení
  zůstane kompaktní řádek s datem a souhrnem dne.
- Přehled se po půlnoci nebo návratu z pozadí sám posune na dnešek, pokud
  uživatel neměl vybraný jiný den. Denní pás ukáže měsíc na prvním dni.
- Widgety filtrují úkoly po termínu, respektují volno, spojují dvouhodinovky
  a obnovují se až o půlnoci. Překreslení proběhne jen při skutečné změně dat.
- Watch snapshot také spojuje dvouhodinovky.
- Reduce Motion je respektován u animace osy, odškrtávání a nabídky.

## Ověření
- Logické testy prošly.
- CI archivuje `Osa` i `OsaFocus`, ověřuje Watch a widgety a vytváří IPA.
