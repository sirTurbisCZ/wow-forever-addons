# Seekwell – návod

Krok za krokem pro hráče. Úplný přehled (klíče nastavení, zdroje dat, licence) je v [README.md](README.md). Anglická verze: [GUIDE.md](GUIDE.md).

## Co to je

Seekwell odpovídá na otázku „co padá z tohoto mobu a kde seženu tenhle předmět?“. Zaměř moba, stiskni klávesu a uvidíš jeho tabulku dropů. V prohlížeči hledáš předměty a moby se zónovou mapou, vedeš seznam přání a dostaneš upozornění, když se objeví něco, co chceš. Učí se i z tvého vlastního lootu.

Nenese žádná data o dropech (čte **Tnny's Mob Loot** a volitelné datové addony), nemá zdroje receptů ani surovin a místa na mapě jsou přibližná a často neúplná.

## Prvních pět minut

1. Zkontroluj instalaci: složka je `World of Warcraft/_forever_/Interface/AddOns/Seekwell/` a addon je zapnutý při výběru postavy. NOVÁ instalace chce úplný restart hry (`/reload` nestačí).
2. Po přihlášení chat ukáže `[Seekwell] vX.Y.Z · /sw · Tinny data: yes`. Při úplně prvním přihlášení přibude jeden řádek o nastavení. „Tinny data not available“ znamená, že Tnny's Mob Loot chybí nebo je vypnutý.
3. Klikni na lupu u minimapy (levý klik otevře prohlížeč, pravý nastavení) nebo napiš `/sw`.
4. Hned stojí za to: nastavit klávesu (recept níže), nainstalovat **Tnny's Mob Loot** a v **Nastavení > Zdroje dat** (Data sources) zkontrolovat, co je nainstalované.
5. Ověření: zaměř jakéhokoli moba a zadej `/sw target`. Panel vypíše jeho dropy.

## Recepty

### Chci otevřít Seekwell
1. Levý klik na tlačítko u minimapy (nebo `/sw`): otevře se prohlížeč (Hledat, Seznam přání, Oblast, Questy).
2. Pravý klik na tlačítko (nebo `/sw settings`): nastavení. Tlačítka **Nastavení >** a **< Prohlížeč** dole přepínají mezi nimi.
3. Shift + levý klik na tlačítko: panel cíle. Tlačítko lze přetáhnout jinam.
4. Seekwell je i v nabídce AddOns u minimapy (levý klik: prohlížeč, pravý klik: nastavení) a v Možnosti > AddOns, kde **Otevřít nastavení** otevře totéž nastavení.

Když to nejde: nevidíš tlačítko? `/sw minimap reset`.

### Chci klávesu pro dropy cíle
1. Otevři nastavení, stránku **Cíl** (Target), klikni na **Nastavit klávesu** (Set key). Otevřou se klávesové zkratky hry.
2. V **AddOns > Seekwell** vyber klávesu pro „Zobrazit drop mého cíle“. (V boji se okno neotevře.)
3. Zaměř moba (nebo na něj najeď myší) a stiskni klávesu. Panel ukáže moba a u každého předmětu šanci, zdroj, fajfku, když ho máš, a hvězdu, když ho chceš. Klávesa panel přepíná, **Escape** ho zavře.
4. Klik na řádek = hvězda, pravý klik = kde padá, Shift+klik = odkaz do chatu. Panel funguje i v boji.

### Chci zjistit, kde padá předmět
1. `/sw`, na stránce Hledat napiš část jména (Enter hledá hned). Záložky **Vše / Předměty / Moby** ukazují počty.
2. Klikni na předmět. Vpravo je seznam mobů, kteří ho dropují (šance, původ, oblasti), obchodníci a odměny za úkoly.
3. **Ukázat na mapě** připne lov na mapu světa i minimapu. **Otevřít mapu světa** ji otevře (ne v boji). **Waypoint k nejbližšímu** nebo **Waypoint** u řádku nastaví waypoint.
4. Jinou oblast vybereš nad náhledem mapy; **Vymazat mapu** značky odstraní.

Když to nejde: „místo zatím neznáme“ znamená, že žádné místo není známé, viz oddíl 7.

### Chci zjistit, co dropuje mob
1. Najdi jméno mobu v záložce **Moby** a klikni na něj: ukáže se celá tabulka dropů. Nebo `/sw find <jméno>`.
2. Klik na předmět ho otevře, hvězda ho přidá do seznamu přání.

### Chci číst značky na mapě
- Stříbrná tečka: místo mobu; čím pravděpodobnější drop, tím větší tečka (10-30 % o trochu větší, nad 30 % větší s tlustým okrajem). Přesná šance je v tooltipu.
- Azurový okraj: místo ses naučil sám. Fialový portál: vchod do dungeonu. Číslo: sloučených několik blízkých míst (**Slučování míst na mapě** mění vzdálenost).
- Najetí myší ukáže tooltip, levý klik waypoint, pravý klik (mapa světa) skryje daného moba (`/sw map unhide` ho vrátí).
- Legendu ukazuje stránka Mapa v nastavení.

### Chci seznam přání
1. Otevři **Seznam přání** v prohlížeči. Do pole napiš jméno, odkaz nebo id, např. `linen cloth x20`, a dej **Přidat**. Odkaz a id fungují vždy; jméno může chtít druhý pokus.
2. Hvězdou lze přidávat i z panelu cíle a z detailu předmětu. Políčko v řádku je chtěný počet; fajfka znamená, že máš dost.
3. **Odebrat** předmět sundá. Klik na jméno ho otevře. `/sw wish list`.
4. Tooltipy předmětů ze seznamu mají zlatý řádek `Seekwell: seznam přání 3/20`.
5. Při vstupu do dungeonu vypíše jeden řádek v chatu chtěné předměty, které tam padají (potřebuje ForeverDungeonJournal; klik na předmět v něm ho otevře). Vypneš to v **Nastavení > Základní > Připomenout předměty ze seznamu přání při vstupu do dungeonu**.

### Chci upozornění
1. **Nastavení > Upozornění zapnutá** je hlavní vypínač (ve výchozím stavu zapnuto).
2. Chtěný mob: upozornění, když je tvým cílem nebo pod myší mob, který dropuje chtěný předmět (jednou za mob za 60 s). **Přidat cíl** přidá moba ručně.
3. Chtěný drop: „Získáno: <předmět>“, když dostaneš chtěný předmět. Roll: „Hledáno: <předmět> je v rollu“. Seekwell za tebe nikdy nehází.
4. **I nameplaty** (výchozí vypnuto) hlídá i nameplaty, ale reaguje na víc událostí. **Zkušební upozornění** ukáže ukázku.

### Chci předměty, které potřebují mé questy
1. Otevři **Questy** (Quest items) v prohlížeči (nebo `/sw needs`; vypíše i první řádky do chatu).
2. Každý řádek je předmět, který aktivní quest ještě chce a ty ho nemáš: ikona, jméno, kolik jich máš z kolika, quest a tři nejlepší moby, které ho dropují.
3. Klik na řádek předmět otevře (se zapnutým „Pin the selection“ za ním jdou značky na mapě). **Připnout** (Pin) ukáže lov na mapě.
4. Stránka čte deník questů při otevření a po jeho změně, ne neustále. Questy pod sbalenou záhlavím zóny v deníku se nečtou.
5. Řádek říká „no known source“, když Seekwell předmět zná, ale neví, kde padá. Říká „item not recognised“ (předmět nerozpoznán), když předmět podle jména nenajde: deník questů dává jen jméno a Seekwell ho hledá ve hře, v předmětech Tnny a v datech ForeverDB. Jsou-li data ForeverDB vypnutá, stránka napíše, ať zadáš `/sw fdb on`; to většinu případů opraví.

Když to nejde: prázdná stránka znamená „No quest in your log.“ nebo že questy žádné další předměty nechtějí. Předměty, které nosíš, se hledají podle jména v taškách.

### Chci připomínku při vstupu do dungeonu
1. Dej chtěné předměty do seznamu přání (recept výše).
2. Vstup do dungeonu nebo raidu. Seekwell jednou za vstup vypíše do chatu řádek `Wishlist items that drop in <dungeon>: [předmět] [předmět] ...` (nejvýš 6, pak `+N more`).
3. Klik na předmět v řádku ho otevře v prohlížeči. Bez herního `EventRegistry` se jména vypíšou jako prostý text, bez kliku.
4. Potřebuje **ForeverDungeonJournal**, aby věděl, co kde padá. Bez něj, nebo u instance, kterou deník nezná, Seekwell mlčí.
5. Vypneš to v **Nastavení > Základní > Připomenout předměty ze seznamu přání při vstupu do dungeonu** (výchozí zapnuto).

### Chci vidět svou oblast
Otevři **Oblast** (nebo `/sw zone`): moby, které tu znáš, tvá zabití, chtěné předměty dostupné tady a tady naučení obchodníci.

### Chci dungeony
1. V Hledat klikni na záložku **Dungeony** (nebo `/sw dungeon [jméno]`).
2. S **ForeverDungeonJournal**: bossové s lootem, úkoly s odměnami, vchod na mapě, **Otevřít v DungeonJournal**.
3. Bez něj se dungeony z dat forever-db ukážou jako stránky „jen vchod“ se značkou a waypointem. Vchody značí fialové značky.

### Chci víc dat
1. **Nastavení > Zdroje dat** ukáže u každého zdroje fajfku nebo šedý křížek a jak to napravit.
2. Data **forever-db** (mobové, předměty, spawny z Forever): soubory dej do `Interface/AddOns/ForeverDBData/`, jak popisuje README. Načtou se při prvním hledání, lovu nebo dotazu na cíl questu a zaberou asi 60-100 MB paměti. Přepínáš je `/sw fdb on` / `off` (nebo volba „Použít datový addon ForeverDB“ v Nastavení > Pokročilé); `/sw fdb status` ukáže stav. Když jsou vypnutá, nenajdeš předměty a moby jen z Forever a stránka Questy může psát u předmětů „item not recognised“. Na slabém počítači je nech vypnutá.
3. **Seekwell_Locations**: místa spawnů z Classicu, instaluje se jako Seekwell; `/sw locations on/off`.

### Chci zkontrolovat, že Seekwell v mé hře funguje
1. Napiš `/sw selftest` (mimo boj; části, které načítají data nebo tvoří okna, se v boji přeskočí).
2. Vypíše po jednom řádku PASS, WARN, FAIL nebo SKIP pro každou část a souhrn. Mimo jiné: kontrolu jazyka (české a anglické texty; tvůj režim se vrátí), odkaz v chatu pro připomínku dungeonu, funkce deníku questů za stránkou Questy a položku v nabídce AddOns.
3. Nic znatelně nemění (zkouška seznamu přání se vrátí zpět). WARN je rada, třeba že chybí nepovinný zdroj dat; FAIL je skutečný problém.
4. FAIL nebo WARN, kterému nerozumíš, vlož do issue spolu s `/sw status`.

### Chci vědět, co se naučil, a smazat to
Každé okno lootu učí Seekwell, který mob co upustil (jednou za mrtvolu; jen id předmětů, počty zabití a oblast). Stránka **Naučené** ukáže součty. **Smazat naučená data** nebo `/sw reset learned` vše zapomene (tlačítko se předtím zeptá).

### Chci sdílet, nebo změnit jazyk
1. Sdílení je ve výchozím stavu **vypnuté**. Stránka **Sdílení** nebo `/sw share on` pošle jen id npc, počty zabití a počty dropů skupině/raidu a gildě.
2. `/sw lang auto`, `en` nebo `cs` (nebo tlačítko **Jazyk** v Nastavení). Auto je česky s českým klientem nebo s CzechForever.

## Nastavení vysvětleno

Otevřeš pravým klikem na tlačítko u minimapy. Žádná volba nechce `/reload`. Najetím myši se zobrazí nápověda.

| Volba | Co dělá | Výchozí |
|-------|---------|---------|
| Zobrazit tlačítko u minimapy | Lupa | zap |
| Řádky „Padá z“ v tooltipech / Zdrojů v tooltipu | Řádky v tooltipech předmětů, 1-5 | zap / 3 |
| Ukázat „Seekwell: seznam přání 3/20“ | Zlatý řádek seznamu | zap |
| Seznam přání: nehlásit předměty, které už mám | Vlastněné předměty odfajfknuty a ignorovány | zap |
| Upozornění zapnutá | Všechna upozornění | zap |
| Připomenout předměty ze seznamu přání při vstupu do dungeonu | Jeden řádek v chatu při vstupu | zap |
| Jazyk | Auto / English / Čeština | Auto |
| Pokročilé: Přeskočit naše, když tooltip už má seznam „Padá z“ | Žádné dvojité řádky | zap |
| Zahrnout odhady Classic | Šedé odhady z dat Classicu | zap |
| Skrýt úkolové předměty v seznamech dropů | | vyp |
| Učit se dropy z mých oken lootu | Učení | zap |
| Sdílet naučená data se skupinou / gildou | Sdílení | vyp |
| I nameplaty (víc událostí) | Upozornění na nameplatech | vyp |
| Použít datový addon ForeverDB | Načte forever-db (60-100 MB) | zap, je-li nainstalován |
| Slučování míst na mapě (yardy) | Poloměr slučování, 10-100 | 40 |
| Ladicí výpisy v chatu | Diagnostika | vyp |

Další stránky: **Upozornění** (i chtěný drop, Odebrat ze seznamu přání při lootu: vyp, Přehrát zvuk: vyp, Jednou za mob každých (s): 60), **Mapa** (značky na mapě světa a minimapě, Minimální drop %: 0, **Lovit seznam přání**, **Zrušit lov**), **Oblast** (Učit se obchodníky, Učit se úkoly: zap), **Forever** (ForeverDungeonJournal, forever-db, Učit se vchody do dungeonů). **Obnovit výchozí** chce dva kliky do 3 s a seznam přání i naučená data nechá.

## Příkazy

| Příkaz | Co dělá |
|--------|---------|
| `/sw` | Otevře nebo zavře prohlížeč |
| `/sw settings` | Nastavení |
| `/sw target` | Dropy tvého cíle |
| `/sw find <jméno>`, `/sw browse [text]` | Otevře výsledek, nebo hledá |
| `/sw item <odkaz nebo id>` | Vypíše do chatu všechny známé zdroje předmětu |
| `/sw wish add/qty/del/list` | Seznam přání |
| `/sw hunt <předmět/mob>`, `/sw hunt off` | Značky na mapách |
| `/sw map [on/off/unhide]` | Značky na mapě zap/vyp; `unhide` vrátí skryté moby |
| `/sw zone`, `/sw dungeon [jméno]` | Stránka Oblast, dungeony |
| `/sw forever [on/off]` | Hledání ukáže jen obsah z Forever (bez argumentu: stav propojení Forever) |
| `/sw needs` | Stránka Questy (předměty pro aktivní questy) |
| `/sw alert on/off/test/status` | Upozornění (víc v README) |
| `/sw fdb on/off/status/reload`, `/sw locations on/off/status` | Datové addony |
| `/sw share on/off/status/clear` | Sdílení |
| `/sw lang auto/en/cs` | Jazyk |
| `/sw reset`, `/sw reset learned` | Obnoví nastavení / smaže naučená data |
| `/sw minimap on/off/reset` | Tlačítko |
| `/sw status`, `/sw probe`, `/sw selftest`, `/sw perf`, `/sw dev on/off` | Diagnostika |

## Když něco nefunguje

1. Je Seekwell zapnutý při výběru postavy? Restartovala se hra po NOVÉ instalaci? Po aktualizaci `/reload`.
2. `/sw status` ukáže verzi, zdroje dat a naučená data.
3. Žádná data o dropech: zapni **Tnny's Mob Loot** při výběru postavy. Podívej se na Nastavení > Zdroje dat.
4. Klávesa nic nedělá: znovu **Nastavit klávesu**. Pomalý loot: `/sw fdb off`, `/sw perf`.
5. U moba „hra skrývá identitu této jednotky“: hra to tam blokuje.
6. Nahlášení: **Nastavení > Nahlásit problém**, text zkopíruj (Ctrl+C) a vlož do issue na https://github.com/sirTurbisCZ/wow-forever-addons/issues. Neobsahuje osobní údaje.

## Limity a dobré vědět

- Napsáno podle kódu; ne každý krok byl vyzkoušen ve hře.
- Pozice pocházejí jen z tvého lootu a z volitelných spawnů z Classicu (asi 3770 NPC). Nepokryto: noví mobové z Forever bez forever-db, Alterac Valley, mobové v dungeonech a raidech, stahování kůží, světové dropy. Takový předmět hlásí „místo zatím neznáme“, dokud moba nevylootuješ.
- Odhady z Classicu mohou být pro Forever špatně. Neznámá šance se ukáže jako „—“; Seekwell žádnou nevymýšlí.
- Sdílená data se ukážou až od 5 zabití.
- Některá jména zůstávají anglicky. V boji nejde otevřít mapu světa, klávesové zkratky ani načíst data; panel cíle funguje.
- Pro tento návod neověřeno ve hře: připomínka dungeonu (potřebuje data ForeverDungeonJournal) a její klikací odkaz v chatu (závisí na herním `EventRegistry`). Stránka Questy se opravovala po dvou živých testech; cokoli divného nahlas.
- Questy: předměty se hledají podle jména, takže předmět s neobvyklým jménem může ukázat „item not recognised“, i když existuje.
- Paměť: data ForeverDB zaberou po načtení asi 60-100 MB. Jejich seznam, který mob co dropuje (asi 5 MB), se staví až při prvním dotazu na dropy moba (panel cíle, stránka moba), ne při hledání předmětů ani na stránce Questy. `/sw perf` ukáže paměť a CPU po addonech.

## Řešení potíží

- **Žádné dropy:** nainstaluj a zapni Tnny's Mob Loot (řádek při přihlášení říká `Tinny data: yes`); podívej se do Nastavení > Zdroje dat.
- **Klávesa nic nedělá:** Nastavení > Cíl > **Nastavit klávesu**, nebo Klávesové zkratky > AddOns > Seekwell.
- **Questy píšou „item not recognised“:** `/sw fdb on` (potřebuje datový addon ForeverDB); jinak je jméno hře i datům prostě neznámé.
- **Žádné značky na mapě („místo zatím neznáme“):** moba jsi nikdy nevylootoval a není v nepovinných datech; nainstaluj Seekwell_Locations nebo data ForeverDB.
- **Moc paměti nebo pomalý loot:** `/sw fdb off`, pak `/sw perf`.
- **Žádná připomínka dungeonu:** potřebuje ForeverDungeonJournal a předměty ze seznamu přání, které v dané instanci padají; zkontroluj **Připomenout předměty ze seznamu přání při vstupu do dungeonu**.
- **Chybí tlačítko u minimapy:** `/sw minimap reset`, nebo nabídka AddOns u minimapy.
- **Něco nesedí:** `/sw selftest` a `/sw status`, pak **Nastavení > Nahlásit problém**; vlož do issue. Chyby: `/felog`, pokud je nainstalovaný ForeverErrorLog.

<!-- screenshot: browser with item detail and zone map -->
