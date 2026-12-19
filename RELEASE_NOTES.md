# Osa 0.7.0.2 — režim učení je zase vidět

Opravná verze k 0.7.0.1. Výchozí build už režim učení netají, ale zároveň kvůli
němu nevyžaduje Family Controls entitlement.

## Režim učení
- V Nastavení → Soustředění je vždy vidět **Režim učení**.
- Ve výchozím buildu `Osa` se po otevření vysvětlí, že Screen Time vyžaduje
  samostatný build `OsaFocus`; nic se tiše neskrývá.
- V Plánu a v detailu písemky/úkolu jsou akce **Učit se** a **Soustředit se**
  vidět i ve výchozím buildu. Otevřou stejné vysvětlení.
- Build `OsaFocus` má plnou funkci: výběr aplikací, blokování a ukončení přes
  DeviceActivity.
- Odebrán mrtvý `isFocusBuild` a chyba `unavailable`, protože celý
  `FocusService` se kompiluje jen s `FOCUS_MODE`.

## Časování
- Minimum zůstává 15 minut, maximum 180 minut.
- Pokud by relace skončila po půlnoci, formulář to ukáže předem a tlačítko
  **Spustit** se vypne. DeviceActivity interval přes půlnoc nepodporuje.
- Po 23:45 už tedy režim nespustíš; je to vidět ve formuláři, ne až jako chyba.

## Ověření Watch
- `OsaFocus` používá stejný `embed_watch_app.sh` jako běžný build.
- CI log pro `OsaFocus` potvrzuje vložení do
  `OsaFocus.app/Watch/OsaWatch.app`; skript název aplikace nepředpokládá.

## Widgety
- V 0.7.0.1 se widgety neměnily. Opravy přišly už v 0.7.0.
- Ověřeno, že `TasksWidget` používá `label(at:)` s datem vykreslené položky a
  filtruje úkoly podle `entry.date`, takže popisky „Dnes“ a „Zítra“ nezastarají
  po půlnoci.
- Sedmidenní okno a varování po jeho vypršení zůstávají.

## Omezení
- Když rozšíření DeviceActivity na konci intervalu selže, štít může zůstat do
  dalšího otevření Osy. iOS nedává aplikaci spolehlivý budík pro přesné
  ukončení na pozadí.
- Skutečné Screen Time blokování je potřeba ověřit na zařízení s schváleným
  Family Controls entitlementem pro aplikaci i rozšíření.

## Ověření
- Logické testy střídání týdnů, prázdnin, českých tvarů a limitů režimu prošly.
- CI archivuje výchozí `Osa` i `OsaFocus` a ověřuje, že se DeviceActivity
  rozšíření vloží do focus buildu.
