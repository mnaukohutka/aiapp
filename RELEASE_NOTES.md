# Osa 0.7.1 — detail na tabletu bez vyskakovacích oken

## Pravý sloupec na tabletu
- V Přehledu se po klepnutí na hodinu otevře celý detail v pravém sloupci.
  Žádné vyskakovací okno už není potřeba.
- Stejný sloupec používá i přidávání suplování, písemky, úkolu a úprava
  události. Formulář se otevře přímo vpravo a po uložení se vrátíš k detailu.
- V Plánu je nový pravý sloupec. Klepnutím na písemku nebo úkol se v něm
  zobrazí celý detail včetně data, hodiny, stavu a akcí pro úpravu či smazání.
- Na iPhonu zůstává původní chování s listem, pravý sloupec se zapíná jen na
  širokém tabletu na šířku.

## Předvyplnění z vybrané hodiny
- Když je v Přehledu vybraná hodina a otevřeš tlačítko **+**, suplování,
  domácí úkol i písemka se předvyplní na její datum, hodinu a předmět.
- Výběr se při změně dne nebo odchodu z Přehledu vyčistí, takže se stará
  hodina neplete do dalších formulářů.

## Režim učení
- Výchozí build `Osa` zůstává bez Family Controls entitlementu a bez rozšíření
  DeviceActivity. Režim učení je vidět a vysvětlí, že plná funkce vyžaduje
  build `OsaFocus`.
- Build `OsaFocus` má plné Screen Time blokování.

## Omezení
- Pravý sloupec je určený pro tablet na šířku. Na iPhonu a v úzkém okně se
  používá stávající list.
- Když rozšíření DeviceActivity na konci intervalu selže, štít může zůstat do
  dalšího otevření Osy.

## Ověření
- Logické testy střídání týdnů, prázdnin, českých tvarů a limitů režimu prošly.
- CI archivuje výchozí `Osa` i `OsaFocus`, ověřuje Watch ve focus buildu a
  kontrakty widgetů.
