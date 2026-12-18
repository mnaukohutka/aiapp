# Osa 0.6.0 — jarní prázdniny podle okresu, plynulejší běh

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Jarní prázdniny se dopočítají samy

Nastavení → Trvalé bydliště → vyber **okres**, kde sídlí škola. Aplikace zná
šest skupin okresů a pravidlo posunu:

- základ je první pondělí od 1. února,
- skupina se každý další rok posune o týden, po šesté se vrací na začátek,
- týden = ((skupina − 1 + rok − 2027) mod 6) + 1.

Výsledek se ukáže hned v nastavení (okres, skupina, termín) a zapíše se jako
volno se štítkem „auto“, takže se v ten týden rozvrh zruší sám.

Příklad: Brno-město je skupina 4. V roce 2028 vyjde 6.–12. 3., v roce 2027
22.–28. 2. Termín pro roky po 2027 je odhad z pravidla posunu, oficiálně ho
MŠMT vyhlašuje pro každý školní rok.

## Plynulost a animace

- Přepnutí dne na Přehledu plynule prolne osu místo skoku.
- Osa se překresluje po 30 s místo 20 s, časová linka tím plynule dorůstá.
- Filtr na Plánu a odškrtnutí úkolu mají krátkou animaci.
- Přepnutí záložky cvakne hapticky.
- Plus se při otevření nabídky plynule překlopí na křížek.

## Kontrola funkčnosti

- Volno z bydliště se maže při změně okresu i při vypnutí automatiky.
- Ručně zadané volno zůstává nedotčené.
- Připomínky hodin, písemek a úkolů se v den volna neplánují.
- Widgety a Apple Watch dostávají stejný seznam volna.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
