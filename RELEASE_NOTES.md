# Osa 0.6.1.3 — výraznější barvy předmětů a Přehled na iPadu

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Barvy předmětů

Automatická paleta má teď 48 odstínů rozložených po celém barevném kruhu.
Předměty, které dřív vycházely skoro stejně — třeba Němčina, Chemie a Zeměpis —
mají výrazně odlišné barvy.

Při kreslení Přehledu se navíc barvy pro daný den porovnají. Když by dva
předměty vyšly podobně, druhý dostane vzdálenější odstín. Stejná barva se
použije i v detailu hodiny.

## iPad na šířku

Na širokém iPadu se Přehled rozdělí na dvě části:

- vlevo zůstává osa dne,
- vpravo je detail vybrané hodiny a seznam nadcházejících písemek a úkolů.

Klepnutím na hodinu v ose se hodina vybere. Šipka v kartě otevře plný detail.
Na iPhonu a v úzkém okně zůstává jednosloupcový pohled.

## Dvouhodinovky a tečky

Dvě stejné hodiny za sebou se spojí do jednoho bloku i přes přestávku.
Uvnitř bloku zůstávají dvě tečky přítomnosti; o přestávce se stáhnou
do středu a splynou v jednu, na začátku druhé hodiny se zase rozdělí.

Tečky kloužou po obvodu hodiny nebo události a plynule reagují na přítomnost.

## Přepnutí dne

Osa se jen neprolne. Prvky si drží identitu podle předmětu, takže se posouvají,
roztahují a smršťují. Co na dni chybí, zmizí; co přibylo, se objeví.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
