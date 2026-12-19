# Osa 0.7.0 — režim učení, soustředění a připravené widgety

Tato verze přidává Screen Time režim pro písemky a domácí úkoly a dokončuje
opravy z předchozí kontroly.

## Režim učení a soustředění
- U písemky lze spustit **režim učení**, u domácího úkolu **režim soustředění**.
- V Nastavení → Režim učení se přes systémový výběr Screen Time zvolí aplikace
  a kategorie, které se mají zablokovat.
- Délka se volí při spuštění, výchozí hodnoty jdou nastavit zvlášť pro učení a
  soustředění.
- Blokování začne okamžitě a po uplynutí zvolené doby ho ukončí rozšíření
  DeviceActivity, i když je Osa na pozadí.
- Režim jde kdykoli ručně ukončit v Nastavení → Režim učení.
- Funkce vyžaduje povolení Screen Time a schválené Family Controls oprávnění
  v podpisovém profilu. Bez něj se režim nabídne, ale nepůjde spustit.

## Uvítání a souhrn dne
- Uvítání zůstává nad přepínačem dnů a po čtyřech sekundách se plynule sbalí.
- Sbalí se také při rolování nebo výběru jiného dne a znovu se neotevře.
- Další kalendářní den se může ukázat znovu.
- Souhrn dne používá skutečné počty písemek a úkolů, ne jen příznaky u hodin.
- České tvary jsou správně pro 1, 2–4 a 5 a více (hodina/hodiny/hodin,
  úkol/úkoly/úkolů, písemka/písemky/písemek).
- Souhrn rozlišuje „Dnes“, „Zítra“ a konkrétní den, takže se „Dnes“ neplete
  u jiného vybraného dne.

## Widgety
- Snímek obsahuje rozvrh, události a termíny na sedm dní dopředu.
- Widget si sám vybere správný den, takže další den nepotřebuje ranní otevření
  aplikace.
- Timeline má položky na půlnoc jednotlivých dnů.
- Kruhový widget úkolů už nezobrazuje starý počet bez upozornění.
- Popisky termínů se počítají vzhledem k zobrazenému dni.

## Další opravy
- Změna čísla používaného zvonění se odmítne, dokud na něj vedou záznamy.
- Kritický stav úložiště má přednost před běžnou chybou a nejde přepsat ani
  skrýt.
- Omezení pohybu už nepozastavuje minutové aktualizace času.
- Přejmenování předmětu přenese i změnu samotné zkratky.
- Podzimní a vánoční prázdniny používají ověřenou tabulku pro známé roky;
  u ostatních let je odhad výslovně označený v kódu.
- Logika střídavých týdnů je mimo SwiftUI a má automatické testy.
- CI nově spouští logické testy před archivací aplikace.

## Ověření
- Logické testy pro střídání týdnů, prázdniny a české tvary procházejí.
- Je potřeba projít plný Xcode build, Screen Time na skutečném zařízení a
  schválení Family Controls entitlementu před distribucí.
