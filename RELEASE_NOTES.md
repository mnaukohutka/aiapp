# Osa 0.1

První zveřejněná verze školního plánovače Osa. Přiložená IPA je nepodepsaná,
určená k sideloadingu (AltStore, Sideloadly, Xcode) s vlastním Apple ID.

## Novinky

- Přehled dne s časovou osou: kolečka a ovály s ikonami předmětů, poměrové
  rozložení, čerchované mezery delší než 2 hodiny (zastropované na 2,5 h).
- Plynulé vybarvování osy podle aktuálního času, gradienty mezi hodinami
  a částečná inverze ikony podle pozice linky času.
- Přepínač dnů s prioritou barev: dnešek zeleně, písemka červeně, úkol oranžově,
  včetně teček při souběhu stavů.
- Úvodní pozdrav, který po chvíli přejde do přepínače dnů.
- Plán: chronologický seznam písemek a úkolů, filtr, odškrtávání splněných úkolů.
- Rychlé akce tlačítka +: suplování, domácí úkol, písemka, událost.
  Dlouhé podržení spustí akci zvolenou v nastavení.
- Suplování: výběr pouze z existujících předmětů, změna učitele a místnosti,
  možnost označit hodinu jako odpadlou.
- Písemka a úkol: automatický návrh hodiny podle rozvrhu na zvolený den.
- Událost: ikona, čas od–do, opakování, kontrola kolizí s výukou a našeptávání
  z dříve vytvořených událostí.
- **Prázdniny a volno**: v Nastavení nastavíš období, kdy se neučí. Osa pak
  nezobrazuje hodiny, písemky ani úkoly, neposílá připomínky a volno respektují
  i widgety a Apple Watch.
- Nastavení: časy zvonění, předměty, vyučovací hodiny s periodicitou 1–4 týdny,
  zkratky, akcentová barva, notifikace (víkend předem, den předem, hodina,
  událost) včetně volby „po návratu ze školy“.
- Onboarding s předvyplněným českým zvoněním a ukázkovými předměty.
- Dva widgety: Dnešní rozvrh (včetně zamykací obrazovky) a Písemky a úkoly.
- Apple Watch: aktuální a následující hodina, dnešní program.
- Světlý a tmavý režim, Liquid Glass při sestavení s iOS 26 SDK.

## Známá omezení

- IPA není podepsaná. Notifikace, widgety a synchronizace s hodinkami vyžadují
  podpis s platným provizním profilem.
- Synchronizace přes CloudKit není v této verzi zapnutá, data jsou lokální.
- Widgety čtou App Group kontejner; bez podpisu mohou být prázdné.
