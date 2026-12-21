# Osa 0.7.1.4 — plus zpět v liště a čistší detail

Opravná verze vrací plus do hlavního menu na iPhonu a odstraňuje šedý
obdélník za detailem hodiny. Marketingová verze zůstává `0.7.1`, build je
`33`; veřejné označení vydání je `0.7.1.4`.

## Změny
- Na iPhonu s iOS 26 je plus znovu součástí hlavního menu jako systémová
  záložka se search rolí. Na iPadu a starších systémech zůstává plovoucí
  tlačítko.
- Detail hodiny v Přehledu už nemá šedé pozadí. Používá stejné ambientní
  pozadí jako Přehled, takže záře zůstává viditelná i za detailem.
- Detail v postranní liště v Plánu používá stejné ambientní pozadí.
- Ostatní opravy z 0.7.1.2 a návrat postranní lišty z 0.7.1.3 zůstávají.

## Ověření
- Logické testy projdou.
- CI archivuje `Osa` i `OsaFocus`, ověřuje Watch a widgety a vytváří IPA.
