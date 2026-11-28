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
1. Levý klik na tlačítko u minimapy (nebo `/sw`): otevře se prohlížeč (Hledat, Seznam přání, Oblast).
2. Pravý klik na tlačítko (nebo `/sw settings`): nastavení. Tlačítka **Nastavení >** a **< Prohlížeč** dole přepínají mezi nimi.
3. Shift + levý klik na tlačítko: panel cíle. Tlačítko lze přetáhnout jinam.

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
- Stříbrná tečka: místo mobu. Azurový okraj: místo ses naučil sám. Fialový portál: vchod do dungeonu. Číslo: sloučených několik blízkých míst (**Slučování míst na mapě** mění vzdálenost).
- Najetí myší ukáže tooltip, levý klik waypoint, pravý klik (mapa světa) skryje daného moba (`/sw map unhide` ho vrátí).
- Legendu ukazuje stránka Mapa v nastavení.

### Chci seznam přání
1. Otevři **Seznam přání** v prohlížeči. Do pole napiš jméno, odkaz nebo id, např. `linen cloth x20`, a dej **Přidat**. Odkaz a id fungují vždy; jméno může chtít druhý pokus.
2. Hvězdou lze přidávat i z panelu cíle a z detailu předmětu. Políčko v řádku je chtěný počet; fajfka znamená, že máš dost.
3. **Odebrat** předmět sundá. Klik na jméno ho otevře. `/sw wish list`.
4. Tooltipy předmětů ze seznamu mají zlatý řádek `Seekwell: seznam přání 3/20`.

### Chci upozornění
1. **Nastavení > Upozornění zapnutá** je hlavní vypínač (ve výchozím stavu zapnuto).
2. Chtěný mob: upozornění, když je tvým cílem nebo pod myší mob, který dropuje chtěný předmět (jednou za mob za 60 s). **Přidat cíl** přidá moba ručně.
3. Chtěný drop: „Získáno: <předmět>“, když dostaneš chtěný předmět. Roll: „Hledáno: <předmět> je v rollu“. Seekwell za tebe nikdy nehází.
4. **I nameplaty** (výchozí vypnuto) hlídá i nameplaty, ale reaguje na víc událostí. **Zkušební upozornění** ukáže ukázku.

### Chci vidět svou oblast
Otevři **Oblast** (nebo `/sw zone`): moby, které tu znáš, tvá zabití, chtěné předměty dostupné tady a tady naučení obchodníci.

### Chci dungeony
1. V Hledat klikni na záložku **Dungeony** (nebo `/sw dungeon [jméno]`).
2. S **ForeverDungeonJournal**: bossové s lootem, úkoly s odměnami, vchod na mapě, **Otevřít v DungeonJournal**.
3. Bez něj se dungeony z dat forever-db ukážou jako stránky „jen vchod“ se značkou a waypointem. Vchody značí fialové značky.

### Chci víc dat
1. **Nastavení > Zdroje dat** ukáže u každého zdroje fajfku nebo šedý křížek a jak to napravit.
2. Data **forever-db** (mobové, předměty, spawny z Forever): soubory dej do `Interface/AddOns/ForeverDBData/`, jak popisuje README. Načtou se při prvním hledání nebo lovu a zaberou asi 60-100 MB paměti. Moc? `/sw fdb off`.
3. **Seekwell_Locations**: místa spawnů z Classicu, instaluje se jako Seekwell; `/sw locations on/off`.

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
| `/sw wish add/qty/del/list` | Seznam přání |
| `/sw hunt <předmět/mob>`, `/sw hunt off` | Značky na mapách |
| `/sw zone`, `/sw dungeon [jméno]` | Stránka Oblast, dungeony |
| `/sw alert on/off/test/status` | Upozornění |
| `/sw fdb on/off/status`, `/sw locations on/off` | Datové addony |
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

<!-- screenshot: browser with item detail and zone map -->
