# Osa 0.5.8 — systémová lišta, systémové menu, prázdniny

Nepodepsaná IPA pro sideloading (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Lišta a plus

- Dolní lišta je zase systémová. Kreslí ji iOS, včetně skla a animací.
- Plus je skleněné kolečko u pravého okraje lišty.
- Klepnutí na plus otevře **systémové menu** (`Menu`), ne spodní seznam akcí.
  Menu má ikony, otevírá se u tlačítka a vypadá jako zbytek systému.

## Prázdniny podle bydliště

Nastavení → Trvalé bydliště → vyber kraj. Aplikace pak sama dopočítá volno:

- letní, vánoční, podzimní, pololetní a velikonoční prázdniny,
- státní svátky (1. 1., 1. 5., 8. 5., 5. 7., 6. 7., 28. 9., 28. 10., 17. 11., 24.–26. 12.).

V tyto dny se rozvrh sám zruší, na ose zůstanou jen vlastní události a nepřijdou
ani připomínky hodin. V seznamu volna mají dopočítané položky štítek „auto“.
Ručně zadané volno se nemění.

Jarní prázdniny se v každém kraji liší, proto je zadej ručně v Prázdniny a volno.

## Známá omezení

- Widgety a Apple Watch potřebují App Group `group.com.osa.app` v podpisu.
- Notifikace vyžadují povolení; bez podpisu aplikace po čase vyprší.
