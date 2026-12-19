# Osa 0.7.0.1 — bezpečnější režim učení a dopilované uvítání

Opravná verze k 0.7.0. Hlavní změna je, že běžný build už kvůli Screen Time
neblokuje sideload a režim učení je dostupný jen v samostatném podepsaném
buildu.

## Režim učení a Screen Time
- Minimální délka relace je **15 minut**. Kratší interval DeviceActivity
  odmítá jako `intervalTooShort`, takže už se nenabízí.
- Výchozí délky se v nastavení i při spuštění automaticky zvednou na 15 minut.
- Otevření nastavení režimu už požádá o Screen Time oprávnění, pokud ještě
  nebylo uděleno.
- Výchozí build `Osa` **neobsahuje** Family Controls entitlement ani rozšíření
  DeviceActivity. Režim učení se v něm nezobrazí a sideload s běžným Apple ID
  zůstává možný.
- Režim učení je v samostatném schématu **OsaFocus**. To přidá entitlement
  aplikaci i rozšíření a vyžaduje placený Apple Developer účet se schváleným
  Family Controls oprávněním pro oba identifikátory.
- `make focus-ipa` sestaví variantu s režimem učení.
- Bez schváleného entitlementu se focus build nepodepíše; to je záměrné, aby
  se nerozbil běžný build.

## Uvítání
- Počáteční stav se nastaví už při vytvoření pohledu, takže při startu
  neposkočí obsah.
- Klepnutí kamkoli do přehledu uvítání sbalí, ne jen tažení.
- Ikona písemky se řídí skutečným souhrnem, ne mrtvou větví v titulku.
- „Páteční odpoledne“ se ukáže jen ve skutečný pátek, ne při prohlížení pátku
  v jiný den.

## Widgety a souhrn
- Widgety používají `label(at:)` s datem vykreslené položky, takže popisky
  „Dnes“ a „Zítra“ nezastarají po půlnoci.
- Seznam úkolů se filtruje podle dne, pro který se widget vykresluje.
- Sedmidenní okno zůstává; po sedmi dnech bez otevření aplikace widget ukáže
  varování.
- Souhrn dne a české tvary zůstávají společným zdrojem pro uvítání i stavový
  text.

## Ověření
- Logické testy střídání týdnů, prázdnin a českých tvarů běží v CI.
- CI nově ověřuje i build `OsaFocus`, takže se kompiluje Screen Time varianta.
- Před distribucí je potřeba na zařízení ověřit Screen Time se schváleným
  Family Controls entitlementem, chování po uspání aplikace a instalaci
  výchozího buildu přes sideload.
