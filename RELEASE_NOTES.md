# Osa 0.7.1.5 — boční panel bez vlastního gradientu

Opravná verze odstraňuje samostatný gradient v postranním panelu.
Marketingová verze zůstává `0.7.1`, build je `34`; veřejné označení vydání
je `0.7.1.5`.

## Změny
- Detail v postranním panelu Přehledu je průhledný a používá společný
  ambientní podklad celé obrazovky. Nevzniká tak druhý gradient.
- Detail v postranním panelu Plánu znovu používá běžné pozadí seznamu.
- Detail hodiny otevřený jako sheet si ponechává ambientní pozadí, takže
  záře z Přehledu zůstává viditelná.
- Plus zůstává na iPhonu s iOS 26 v hlavním menu jako search záložka.

## Ověření
- Logické testy projdou.
- CI archivuje `Osa` i `OsaFocus`, ověřuje Watch a widgety a vytváří IPA.
