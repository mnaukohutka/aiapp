# Osa 0.7.1.1 — odstranění dlouhého podržení

Opravná verze navazuje na 0.7.1. Marketingová verze zůstává `0.7.1`,
build je `30`; veřejné označení vydání je `0.7.1.1`.

## Změny
- Odstraněno nefunkční nastavení akce pro dlouhé podržení tlačítka **+**
  z modelu nastavení.
- README už netvrdí, že dlouhé podržení **+** spouští zvolenou akci.
- Tlačítko **+** otevírá nabídku jedním klepnutím jako dosud.

## Ověření
- Logické testy prošly.
- CI archivuje `Osa` i `OsaFocus`, ověřuje Watch a widgety a vytváří IPA.
