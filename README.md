# Osa

Nativní plánovač pro iPhone, iPad a Apple Watch určený školákům. Stojí na rozvrhu hodin, ke kterému se
připojují písemky, domácí úkoly, suplování a běžné události.

Středobodem aplikace je časová osa dne. Kolečka a ovály na levém okraji nesou
ikonu předmětu, barva se generuje deterministicky z názvu a osa se v průběhu dne
plynule vybarvuje podle aktuálního času.

## Co aplikace umí

- **Přehled** – denní časová osa, přepínač dnů se zeleným dneškem, červenými
  písemkami a oranžovými úkoly a úvodní pozdrav, který se po chvíli sbalí a
  uvolní místo rozvrhu.
- **Detail hodiny** – klepnutí na hodinu na ose otevře detail předmětu: učitel,
  místnost, pořadí hodiny a seznam písemek i úkolů k danému dni. Odsud lze
  písemku nebo úkol rovnou přidat s předvyplněným předmětem, datem i hodinou.
  Na tabletu se celý detail otevírá v pravém sloupci a formuláře se v něm
  otevírají také bez vyskakovacího okna.
- **Plán** – všechny písemky a úkoly chronologicky, filtr Vše / Písemky / Úkoly,
  odškrtávání úkolů. Na tabletu má Plán pravý sloupec s celým detailem
  vybrané písemky nebo úkolu.
- **Nastavení** – časy zvonění, předměty, vyučovací hodiny s periodicitou,
  prázdniny a volno, zkratky, akcentová barva, notifikace a režim učení
  se Screen Time.
- **Tlačítko +** – plovoucí tlačítko vpravo dole nad lištou záložek. Klepnutí
  otevře nabídku (Suplování, Domácí úkol, Písemka, Událost).
- **Našeptávání** – formuláře nabízejí dřívější témata písemek a zadání úkolů
  u stejného předmětu a u vybraného předmětu rovnou ukážou učitele a místnost.
- **Widgety** – Dnešní rozvrh a Písemky a úkoly se aktualizují po každé změně
  dat (sdílený JSON snímek v app group), nesou snímek na sedm dní dopředu a
  podporují všechny velikosti: malý, střední, velký, extra velký na iPadu a
  kruhový, obdélníkový i řádkový náhled na zamykací obrazovce.
- **iPad** – rozhraní se přizpůsobí šířce: postranní lišta místo spodní lišty
  záložek, časová osa zůstává v čitelné šířce a Přehled i Plán mají pravý
  sloupec s detailem. Widgety mají extra velkou mřížku.
- **Apple Watch** – aktuální a následující hodina, dnešní program.
- **Režim učení a soustředění** – jen v buildu `OsaFocus`. U písemky lze
  spustit učení, u úkolu soustředění. V nastavení vybereš aplikace přes Screen
  Time, Osa je na zvolenou dobu zablokuje a po skončení sama odblokuje.

## Živá Osa

- **Pulzující teď**: v místě, kde právě stojí čas, dýchá světelný bod.
- **Haptika a pružina**: odškrtnutí úkolu cvakne a ikona poskočí.
- **Kontextový pozdrav**: „Dneska čistý štít“, „Dnes jedna písemka“ nebo
  v pátek „Ještě kousek a je víkend“.
- **Atmosféra dne**: pozadí se jemně zabarvuje podle denní doby.
- **Odpočet svobody**: pod osou běží „Do konce školy 1 h 15 min“, v pátek
  „Do víkendu“.

## Požadavky

- macOS s Xcode 16 nebo novějším (iOS 17 SDK, watchOS 10 SDK).
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) – `brew install xcodegen`.
- Cílové systémy: iOS 17+, iPadOS 17+, watchOS 10+.

Liquid Glass se použije automaticky, když projekt sestavíš Xcode 26 a novějším
(SDK s iOS 26). Na starším SDK se použije systémový materiál.

## Sestavení

```bash
brew install xcodegen
xcodegen generate
open Osa.xcodeproj
```

Nebo z terminálu:

```bash
make project   # vygeneruje Osa.xcodeproj
make build     # build pro simulátor
make archive   # release archiv bez podpisu
make ipa       # zabalí archiv do build/Osa-0.7.1.3.ipa
make focus-ipa # varianta s povoleným Screen Time (vyžaduje Family Controls)
```

## Nepodepsaná beta (IPA)

Release `v0.7.1.3` obsahuje nepodepsané `Osa-0.7.1.3.ipa`. Marketingová
verze uvnitř IPA je `0.7.1` (build `32`); čtyřčíselné označení zůstává jen
v názvu vydání a tagu. Takové IPA nenainstaluješ pouhým klepnutím. Použij nástroj pro sideloading (AltStore,
Sideloadly, Xcode) a podepiš ji svým Apple ID. Bez platného vývojářského účtu
platí omezení Applu: aplikace po nějaké době vyprší a je nutné ji podepsat znovu.

Výchozí build `Osa` **neobsahuje** Family Controls entitlement ani rozšíření
DeviceActivity. Režim učení je v něm vidět, ale místo spuštění vysvětlí, že je
potřeba build `OsaFocus`; běžný sideload tak funguje stejně jako dřív. Pro
skutečné Screen Time je potřeba samostatný build:

```bash
make focus-ipa   # schéma OsaFocus
```

Build `OsaFocus` přidává `com.apple.developer.family-controls` aplikaci i
rozšíření DeviceActivity. To vyžaduje placený Apple Developer účet a schválené
Family Controls oprávnění pro oba identifikátory. S bezplatným Apple ID tento
build nenainstaluješ. Ověř to v Apple Developer portálu ještě před prvním
sideloadem; projekt má čtyři podepisované cíle (aplikace, widgety, Watch a
DeviceActivity), což může narazit i na limity počtu App ID.

Notifikace, widgety a Apple Watch fungují naplno až po podpisu s platným
provizním profilem. U nepodepsané bety se data ukládají do lokálního úložiště
aplikace místo sdíleného App Group kontejneru, takže widgety mohou být prázdné.

## Struktura

```
Sources/
  Shared/        modely SwiftData, logika rozvrhu, barvy, notifikace, snapshot pro Watch
  iOS/           SwiftUI aplikace (Přehled, Plán, Nastavení, formuláře, onboarding)
  Widgets/       dva widgety (WidgetKit)
  Watch/         watchOS aplikace + příjem dat přes WatchConnectivity
Resources/       assety, Info.plist a entitlements (generuje XcodeGen)
Tools/           generátor ikony
scripts/         build IPA, vložení watch aplikace do bundlu
project.yml      definice projektu pro XcodeGen
```

## Architektura

- **SwiftData** – `Subject`, `BellTime`, `TimetableEntry`, `Substitution`,
  `Exam`, `Homework`, `EventItem`, `Holiday`. Úložiště je v App Group
  `group.com.osa.app`, aby ho viděly widgety.
- **Deterministické barvy** – FNV-1a hash normalizovaného názvu (bez diakritiky
  a mezer) namapovaný na paletu s dobrým kontrastem.
- **Časová osa** – `TimelineLayout` počítá poměrové výšky prvků a mezer.
  Mezera delší než 2 h se kreslí čerchovaně a zastropuje se na 2,5 h.
  Vybarvování je čistá funkce času, takže běží plynule v `TimelineView`.
- **Watch** – iPhone posílá zjednodušený `WatchSnapshot` přes
  `updateApplicationContext`, hodinky si ho drží v `UserDefaults`.

## Prázdniny a volno

V Nastavení → Rozvrh → Prázdniny a volno nastavíš libovolné období (prázdniny,
ředitelské volno, svátek). O volnu se neučí: hodiny, písemky ani úkoly se na ose
dne nezobrazí, vlastní události zůstávají. Notifikace, widgety i hodinky volno
respektují.

## Testy logiky

Čistou logiku (kalendář, barvy, rozvržení osy, plánování dne, notifikace,
snapshot) lze ověřit i mimo Xcode, protože nezávisí na SwiftUI ani SwiftData.
