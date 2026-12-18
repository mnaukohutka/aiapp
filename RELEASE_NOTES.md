# Osa 0.6.1 — jemné animace, lepší průvodce, suplování z detailu

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Indikátor „teď“ na hodině

Když čas stojí uvnitř hodiny nebo události, pulzující bod se rozdělí na dvě
menší tečky spojené strunou. Tečky kloužou po obvodu kolečka nebo oválu,
rychlostí jedné otáčky za 14 s. Na spojnicích mezi prvky zůstává jeden
dýchající bod.

## Jemné animace

- Přepnutí dne prolne osu a posune ji o pár bodů.
- Nabídka plus vyjíždí zdola a tlačítko se překlopí na křížek.
- Přechod mezi stránkami průvodce je plynulý, tlačítka se posouvají.
- Filtr na Plánu, odškrtnutí úkolu i změna okresu v průvodci mají krátkou animaci.
- Vše respektuje nastavení Omezit pohyb.

## Úvodní pozdrav

Pozdrav má ikonu podle denní doby (svítání, slunce, měsíc), objeví se s jemným
přiblížením a zůstane na obrazovce 3,2 s místo 1,6 s.

## Průvodce nastavením

Nový krok s výběrem okresu. Hned ukáže skupinu a termín jarních prázdnin.
Úvodní stránka má tři řádky s tím, co aplikace umí, poslední stránka shrnuje,
kde co najdeš.

## Suplování z detailu hodiny

V detailu hodiny je nové tlačítko **Nastavit suplování** (u existujícího
suplování **Upravit suplování**). Otevře formulář s předvyplněným datem,
hodinou i předmětem.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
