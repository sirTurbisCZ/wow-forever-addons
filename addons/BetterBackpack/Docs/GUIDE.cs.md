# Průvodce BetterBackpack

English version: [GUIDE.md](GUIDE.md) · Referenční popis: [README.md](README.md)

Názvy tlačítek a nastavení jsou uvedeny anglicky, tak jak je addon ukazuje; česky v závorce, když ho addon má v csCZ.

## Co to je

BetterBackpack nahradí společné okno tašek jedním oknem, kde jsou předměty roztříděné do pojmenovaných sekcí (Odpad, Spotřeba, Výbava a další). Navíc umí prodat odpad jedním klikem, má sekci Koš, která předměty ničí, hledání a zobrazení úrovně předmětu a BoE.

Nemá tlačítko u minimapy, nezakládá za tebe aukce a nenahrazuje okna jednotlivých tašek otevřená z lišty tašek.

## Prvních pět minut

1. Kontrola instalace: při výběru postavy otevři AddOns a zkontroluj, že je **BetterBackpack** zapnutý. NOVĚ nainstalovaný addon vyžaduje úplný restart hry; u pozdějších aktualizací stačí `/reload`. Po přihlášení uvidíš `[BetterBackpack] v1.8.0 · /bb`.
2. Stiskni **B** (nebo napiš `/bb`). Tašky se otevřou jako jedno okno se sekcemi. Kliknutím na záhlaví sekci sbalíš nebo rozbalíš.
3. Nastavení otevřeš příkazem `/bb settings` nebo tlačítkem ozubeného kola na tašce (také v seznamu doplňků u tlačítka doplňků na minimapě a tlačítkem **Otevřít nastavení** v Možnosti > AddOns > BetterBackpack). Vlevo: Lanes (Sekce), Custom lanes (Vlastní sekce), Trash (Koš), Lane rules (Pravidla sekcí), Features (Funkce). Žádné nastavení nevyžaduje `/reload`.
4. Stojí za změnu hned: ve **Features** zapni **Auto-sell grey items at vendor** (Auto-prodej šedých předmětů), pokud chceš šedé předměty prodávat automaticky (ve výchozím stavu vypnuto), a v **Lanes** odškrtni sekce, které nechceš (jejich předměty půjdou do Ostatních).
5. Ověření: zavři tašky druhým **B**, jdi k libovolnému obchodníkovi a hledej tlačítko **Sell** (Prodat) na záhlaví sekce Odpad.
<!-- screenshot: okno tašky se sekcemi, ozubené kolo a záhlaví Odpadu s tlačítkem Prodat -->

## Postupy

### Chci otevřít tašky a pochopit rozložení
1. Stiskni **B** nebo `/bb`.
2. Předměty jsou v sekcích: Odpad, Spotřeba, Recepty, Materiály, Drahokamy, Výbava, Úkoly, Klíče, Tašky, Ostatní. Koš je ve výchozím stavu vypnutý.
3. Kliknutím na záhlaví sekci sbalíš. `Esc` tašku zavře.

Když to nejde: B otevírá tašky Blizzardu? Běží jiný addon na tašky, nebo klávesa ještě nebyla navázaná (přihlášení v boji); zkus `/bb bagkey` (`override keys=` má být 1 nebo víc).

### Chci přesunout předmět do jiné sekce
1. Vezmi předmět a pusť ho na **záhlaví** cílové sekce. Pustíš-li ho na předmět, oba se prohodí, jako v taškách hry.
2. Předmět zůstane na svém místě; volba se pamatuje pro tuto postavu.
3. Pustíš-li ho znovu na záhlaví jeho výchozí sekce, pravidlo se zapomene.
4. Pozdější odebrání pravidla: `/bb settings` > **Lane rules** (Pravidla sekcí) > **Remove** (Odebrat) u předmětu (nebo **Remove all**, Odebrat vše). Předmět se vrátí do výchozí sekce.

Funguje to i v boji.

### Chci vlastní sekci
1. `/bb settings` > **Custom lanes** (Vlastní sekce) > **New lane** (Nová sekce), napiš název (nebo `/bb custom add <název>`).
2. Přetáhni předměty na záhlaví nové sekce.
3. Přejmenovat nebo smazat ji lze ve stejné části; její předměty se vrátí do výchozích sekcí.

### Chci připnout předmět, který ještě nemám
1. Napiš `/bb pin <itemID>` (nebo drž předmět na kurzoru či na něj ukaž myší a napiš `/bb pin`).
2. V tašce se objeví červený duch předmětu; kliknutím ho odepneš. Neblokuje žádný slot.

### Chci prodat odpad obchodníkovi
1. Otevři obchodníka. Mimo boj je na záhlaví sekce Odpad malé tlačítko **Sell** (Prodat).
2. Klikni na **Sell** (totéž jako Ctrl+Shift+pravý klik na záhlaví). Tooltip ukáže, co se prodá, a hodnotu.
3. V chatu se objeví `Sold N items for Xg Ys Zc` (Prodáno předmětů: N za ...); `(N unknown)` znamená, že část dat o předmětech ještě nebyla načtená.
4. Pravý klik prodá jeden stack. U sloučené ikony (více stacků v jedné) se mimo boj prodají i ostatní; další stacky úkolových a zelených či lepších předmětů mimo sekci Odpad zůstanou.

Sekce Odpad prodá všechno, co v ní je, bez ohledu na kvalitu, takže ji nejdřív zkontroluj. Ostatní sekce při hromadném přesunu přeskočí úkolové předměty a zelené či lepší; Koš se neprodává nikdy.

### Chci natrvalo ničit předměty (sekce Koš)
1. `/bb settings` > **Lanes** (Sekce), zaškrtni Trash (Koš; ve výchozím stavu vypnuto).
2. Pusť předmět na záhlaví Koše a potvrď. Předmět se zničí a jeho další loot se zničí při dalším levém kliknutí v tašce. Nejde vrátit.
3. Seznam uvidíš a upravíš v **Settings > Trash**; **Keep** (Ponechat) předmět ze seznamu odebere.

Nikdy neničí úkolové předměty, zelené a lepší předměty ani Hearthstone. Funguje jen mimo boj. Chceš-li prodávat, použij Odpad.

### Chci hledat nebo zobrazit jednu sekci
1. Piš do vyhledávacího pole tašky, nebo `/bb search <text>` (název nebo id; samotné `/bb search` hledání smaže).
2. `/bb filter <sekce>` zobrazí jednu sekci (klíče jako `junk`, `consumable`, `gear`); `/bb filter all` všechny.
3. Prázdný výsledek ukáže `Nothing matches` (Nic nevyhovuje).

### Chci rozdělit stack a obchodovat jen část
1. Shift+levý klik na stack a zadej počet; nový stack je na kurzoru.
2. Klikni na zlaté tlačítko **+ drop in free slot** (+ do volného slotu) dole v tašce, nebo kamkoli do okna tašky. Skončí v prvním volném slotu.
3. Oddělený stack zůstane vlastní ikonou, takže jen jeho část můžeš přetáhnout do okna obchodu. Znovu se sloučí po změně počtu nebo po `/reload`.

### Chci používat a přesouvat předměty v boji
1. **B** (nebo tlačítko na liště tašek) tašku v boji otevře i zavře. Zavře ji také **X** a **Esc**. Zavřená taška nepřijímá kliky.
2. Pravý klik předmět použije; levý klik zvedne, položí a vymění. Obojí podle pravidel samotné hry.
3. Můžeš sbalovat sekce, hledat a naučit sekci puštěním předmětu na její záhlaví.
4. Dokud je taška otevřená, nic se nepřeskládává: po spotřebovaném předmětu zůstane prázdné místo, nový loot jde na konec své sekce (nebo na prázdné místo). Po boji se taška zase srovná.
5. Jen mimo boj: třídění (`/bb sort`), ničení v Koši, hromadné akce na záhlaví, tlačítko Sell, Reset to defaults, přetahování okna tašky.

Když to nejde: přepni na předchozí tašku, viz další postup.

### Chci zpět předchozí tašku
1. Napiš `/bb native off` a pak `/reload`.
2. `/bb native on` a `/reload` přepnou zpět na novou tašku; `/bb native` ukáže, která je zapnutá.
3. Volba se ukládá. **Reset to defaults** (`/bb reset`) znovu zapne novou tašku.
4. Předchozí taška je v boji omezená: sekce nejdou sbalit, nový loot se ukáže až po boji a zavřená taška do konce boje dál přijímá kliky. **Shift+pravý klik** přesune všechny sloučené stacky a v aukci pravý klik předmět jen vezme do ruky.

### Chci zjistit, co taška dělala v boji
Použij to, když se taška v souboji chovala divně (neotevřela se, klik nic neudělal, hra napsala „Interface action failed“).
1. Po souboji napiš `/bb combat`. Chat vypíše časovou osu posledních 40 událostí v boji: začátek a konec boje, otevření a zavření tašky, Esc, kontrolu po boji a každou akci, kterou hra zablokovala. Každý řádek ukazuje stav tašky a slot tlačítek v tu chvíli.
2. Zkopírovat ji můžeš příkazem `/bb combat copy`: otevře se okno se stejným textem; stiskni Ctrl+C a vlož ho do issue. `/bb combat clear` osu vymaže.
3. Stejný text obsahuje i **Report a problem** v nastavení. Neobsahuje názvy předmětů, sekcí ani postav.
4. Čekaný výsledek: běžné souboje dají jen pár řádků a `blocked=0`. `/bb slots` navíc vypíše `blocked=` (akce, které hra odmítla).

### Chci zkontrolovat, že taška v mé hře funguje
1. Mimo boj (v boji se část kontrol přeskočí) napiš `/bb selftest`.
2. Vypíše kontroly zapojení a pak po jednom řádku PASS, FAIL nebo SKIP pro: slot tlačítka po boji, tlačítka předmětů nové tašky, obsluhu Esc, blokované akce (0), jestli jsou funkce tašek Blizzardu nezkažené (**Blizzard bag globals**, **bank-open path untainted**: FAIL jmenuje addon, který některou nahradil) a herní funkce, které taška potřebuje (`DeleteCursorItem`, `C_Container.PickupContainerItem`, čitelná pole předmětu). Poslední řádek je souhrn.
3. Jen čte: nic neprodává, nepřesouvá ani neničí.
4. Pokud některý řádek říká FAIL, vlož celý výpis do issue. U předchozí tašky znamená `esc=replaced` nebo FAIL u Esc, že jiný addon obalil Esc až po nás: stiskni jednou Esc a spusť `/bb selftest` znovu.

### Chci hromadně přesunout předměty do banky, pošty nebo aukce
1. Otevři banku, poštu nebo aukci. Pravý klik uloží, přiloží nebo dá předmět do prodejního políčka, jako v taškách hry; nic se nenasadí.
2. V bance nebo u pošty Ctrl+Shift+pravý klik na záhlaví sekce přesune celou sekci (mimo boj). V bance se zastaví u prvního slotu, který se nezměnil.
3. U pošty i v bance pravý klik na sloučenou ikonu přesune všechny její stacky (mimo boj; bez filtru kvality). Shift+levý klik stack rozdělí (u sloučené ikony ten největší pod ní).

BetterBackpack aukce nezakládá a hromadný přesun tam není: cenu nastav a aukci založ v okně aukce hry.

### Chci slučovat stacky (nebo ne)
`/bb merge` přepíná, `/bb merge on` / `off` nastaví. Totéž je **Visual stack merge** (Vizuální slučování stacků) ve Features. Mění se jen zobrazení.

### Chci zapnout nebo vypnout úroveň předmětu a BoE
Settings > **Features**: **Show item level on weapons and armor** (Úroveň předmětu u zbraní a zbroje; vlevo nahoře ve slotu) a **Show BoE on unbound bind-on-equip gear** (BoE u nenavázané výbavy BoE; zlaté BoE, zelená a lepší). V boji se ukážou jen už známé hodnoty.

### Chci změnit jazyk
`/bb lang auto`, `/bb lang en` nebo `/bb lang cs`, nebo tlačítko **Language** ve Features. Auto = čeština s českým klientem nebo s CzechForever.

### Chci vše vrátit na výchozí
Settings > **Reset to defaults** (Obnovit výchozí), klikni dvakrát (první klik se zeptá `Really reset?`, Opravdu obnovit?). Totéž co `/bb reset`; týká se jen této postavy a jazyk zůstane. `/bb reset all` smaže všechny postavy.

### Chci nahlásit problém
Settings > **Report a problem** (Nahlásit problém), zkopíruj text a vlož ho do issue (viz níže).

## Nastavení vysvětleno

Vše platí hned, bez `/reload`. Najetím na zaškrtávátko se ukáže krátká nápověda.

| Část | Volba | Výchozí | Co dělá |
|---|---|---|---|
| Lanes (Sekce) | zaškrtávátko pro každou sekci | vše zapnuto, Koš vypnut | Vypnuté sekce se vlijí do Ostatních. Ostatní jsou vždy zapnuté. |
| Custom lanes (Vlastní sekce) | New lane, Rename, Delete | žádné | Tvoje vlastní sekce. |
| Trash (Koš) | Don't ask again (Příště se neptat) | vypnuto | Přeskočí potvrzení. Ukazuje, co tato postava ničí; Keep to vrátí. |
| Lane rules (Pravidla sekcí) | Remove, Remove all | žádná | Předměty naučené přetažením. |
| Features (Funkce) | Show item level on weapons and armor | zapnuto | Číslo v rohu slotu. |
| Features | Show BoE on unbound bind-on-equip gear | zapnuto | Zlaté BoE. |
| Features | Visual stack merge | zapnuto | Jedna ikona s celkovým počtem. |
| Features | Auto-sell grey items at vendor | vypnuto | Pro postavu, po otevření obchodníka. |
| Features | Auto-sell: include Junk lane (non-grey) | vypnuto | Prodá i zbytek sekce Odpad. |
| Features | Dense layout (more columns) | vypnuto | Těsnější rozložení. |
| Features | Language | Auto | Auto / English / Čeština. |

Features má i plochu, kam přetáhneš předměty, které se u obchodníka prodají vždy (pro tuto postavu).

## Příkazy

| Příkaz | Co dělá |
|---|---|
| `/bb` | Otevře nebo zavře tašky |
| `/bb settings` | Okno nastavení |
| `/bb search <text>` | Filtr podle názvu nebo id |
| `/bb filter <sekce nebo all>` | Zobrazí jednu sekci |
| `/bb pin <itemID>` | Přepne připnutí ducha |
| `/bb custom add <název>` / `del <id>` | Vytvoří nebo odebere vlastní sekci |
| `/bb assign <itemID> <sekce nebo clear>` | Nastaví nebo zruší pravidlo sekce |
| `/bb merge [on nebo off]` | Slučování stacků |
| `/bb sort` nebo `/bb tidy` | Úklid (mimo boj) |
| `/bb layout [lanes nebo dense]` | Režim rozložení |
| `/bb resetpos` | Vrátí okno tašky na výchozí místo |
| `/bb native on` / `/bb native off` | Nová taška (výchozí) nebo předchozí, po `/reload` |
| `/bb combat` / `/bb combat copy` / `/bb combat clear` | Časová osa boje (diagnostika): vypsat, ukázat v okně ke kopírování, vymazat |
| `/bb selftest` | Zkontroluje, že taška v této hře funguje (diagnostika, jen čte) |
| `/bb lang auto/en/cs` | Jazyk |
| `/bb reset` / `/bb reset all` | Obnovit tuto postavu / vše |
| `/bb safe` / `/bb on` | Vrátit tašky Blizzardu / pokračovat |
| `/bb help` | Úplný seznam |

Jen diagnostika: `/bb combat` a `/bb selftest` (viz postupy výše), `/bb dump`, `/bb bagkey`, `/bb slots`, `/bb bags`, `/bb frame`, `/bb debug`, `/bb trashtest` (zničí jeden šedý stack). Dále `/bb stack` (sloučí neúplné stacky, mimo boj) a `/betterbackpack` jako alias `/bb`.

## Když něco nefunguje

1. Je BetterBackpack zapnutý při výběru postavy?
2. Nově nainstalovaný? Úplně restartuj hru. Aktualizovaný? `/reload`.
3. Jsi v boji? Viz níže.
4. Neběží jiný addon na tašky (třeba BagShelves nebo CombinedBags)? Vypni ho; `/bb bagkey` ukáže, jestli je B navázané na naši tašku a jestli není některá funkce tašek Blizzardu zkažená (tainted).
5. Divné rozložení nebo chyby: `/bb safe` vrátí tašky Blizzardu; `/bb on` pokračuje. "Mizí" předmět? `/bb assign <itemID> clear` a zkontroluj Lane rules.
6. Verze: patička nastavení, řádek při přihlášení, nebo `/bb help` (poslední řádek).
7. Hlášení: Settings > **Report a problem**, vlož text (verze, jazyk, nastavení; bez názvů předmětů) do issue na https://github.com/sirTurbisCZ/wow-forever-addons/issues a napiš, co jsi dělal a co jsi čekal.

## Omezení a dobré vědět

- Ve hře zatím s novou taškou nepotvrzeno: pošta, značka úkolu, loot zobrazený během boje a `/reload` v boji.
- Dokud je taška otevřená v boji, políčka zůstávají na místě; po boji se srovnají.
- Úroveň předmětu a BoE u nových předmětů se ukážou po boji.
- Aukce se za tebe nezakládají; pravý klik v aukci jen dá předmět do prodejního políčka.
- Taška se v boji chová divně? Po souboji zadej `/bb combat` (nebo `/bb combat copy`, text se ukáže v okně) a vlož ho do issue; obsahuje ho i **Report a problem**. Vypíše posledních pár událostí v boji se stavem tašky a slotů a akce, které hra zablokovala.
- Chování v boji je popsané podle kódu a testů; ne každý případ je ověřený v živé hře. Cokoli divného nahlas.
- Přesné umístění vyhledávacího pole a ozubeného kola zde není popsáno (bez screenshotů).

## Řešení potíží

- **B otevře tašku Blizzardu:** běží jiný addon na tašky (BagShelves, CombinedBags). Vypni ho, zkus `/bb bagkey` (`override keys=`) a pak `/reload` mimo boj.
- **Po `/bb safe` žádné okno:** `/bb on` to obnoví.
- **Taška zlobí:** `/bb combat copy`, vlož text do issue a spusť `/bb selftest`. Mezitím `/bb native off` a `/reload` vrátí předchozí tašku.
- **Esc tašku nezavře:** spusť `/bb selftest` a podívej se na řádek **Esc handler**. U předchozí tašky ukáže `/bb slots` hodnotu `esc=`; `replaced` znamená, že Esc převzal jiný addon.
- **Předmět chybí nebo je v jiné sekci:** `/bb assign <itemID> clear`, nebo Settings > **Lane rules** > **Remove**.
- **Předmět se nepřodá Ctrl+Shift klikem na sekci:** mimo Odpad jsou úkolové a zelené či lepší předměty chráněné; přetáhni ho nejdřív do Odpadu.
- **Pravý klik v aukci aukci nezaloží:** záměrně; dá předmět do prodejního políčka, založíš ji ty.
- **Chyby:** `/felog`, pokud je nainstalovaný ForeverErrorLog; klikni na Copy for GitHub issue. Jinak Settings > **Report a problem**.
