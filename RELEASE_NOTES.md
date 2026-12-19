# Osa 0.6.1.2 — dvouhodinovky přes přestávku a plynulejší osa

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Dvouhodinovky

Když jsou za sebou dvě stejné hodiny ve stejné místnosti, spojí se na ose
do jednoho bloku i přes přestávku. Čas se vypíše celý (třeba 8:00–9:40)
a písemka nebo úkol z kterékoli z nich blok označí.

Uvnitř bloku zůstávají dvě tečky přítomnosti. O přestávce se stáhnou
do středu a splynou v jednu; na začátku druhé hodiny se zase rozdělí.

## Přepnutí dne přeskládá osu

Osa se jen neprolne. Prvky si drží identitu podle předmětu, takže se posouvají,
roztahují a smršťují. Když se předmět v jiném dni přesune na jinou hodinu,
prvek se přesune s ním. Ikona se překlopí, text se přelije a barva přejde.
Co na dni chybí, zmizí; co přibylo, se objeví.

## Tečky přítomnosti

Uvnitř hodiny nebo události jsou dvě tečky, každá na jedné straně obvodu.
Plynule kloužou dolů s přítomností a pulzují stejně jako jediná tečka
na spojnicích. Na přestávce uvnitř dvouhodinovky se spojí do jedné.

## Nabídka plus

Vysouvá se zdola, jednotlivé akce naskakují po sobě s rostoucí viditelností.

## Pozadí

Barevný přeliv na Přehledu se pomalu vlní: tři světelné skvrny mají různou
fázi, rychlost i dosah, ale zůstávají u horního okraje. Barvy se drží podle
denní doby.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
