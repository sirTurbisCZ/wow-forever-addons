# Wayfarer: návod pro hráče

English version: [GUIDE.md](GUIDE.md). Technická reference: [README.md](README.md).

## Co to je

Wayfarer je jeden doplněk s jedním tlačítkem u minimapy a jedním oknem nastavení. Označuje členy skupiny a raidu na nameplatech, ukazuje procs tvé třídy (a pro mágy ukazatel stacků Arcane Blast) v malém HUD a umožňuje rybařit jednou klávesou.

Nehraje za tebe: nikdy za tebe neseká rybu, neseslá rotaci a nemění zdravotní lišty ani tlačítka akčních lišt od Blizzardu.

## Prvních pět minut

1. Zkontroluj instalaci: na výběru postavy musí být Wayfarer zapnutý. Nově nainstalovaný doplněk vyžaduje úplný restart hry (`/reload` poprvé nestačí). Po přihlášení uvidíš v chatu `[Wayfarer] v0.4.0 · /wf` a malé kulaté tlačítko u minimapy.
2. Otevři nastavení: levý klik na tlačítko u minimapy nebo `/wf`. Vlevo jsou sekce Obecné (General), Značky skupiny (Party marks), Procs a Rybaření (Fishing). Po najetí myší na volbu se zobrazí vysvětlení.
3. Co stojí za změnu hned: v Značky skupiny vyber barvy, v Rybaření klávesu, v Procs zaškrtni buffy, které chceš jako ikony.
4. Ověř, že to funguje: vstup do skupiny a podívej se na nameplaty spoluhráčů; procs vyzkoušíš příkazem `/wf proc test` (mimo boj).
5. Jazyk se řídí klientem; změníš ho příkazem `/wf lang`.

## Postupy

### Chci vidět členy skupiny a raidu na nameplatech
1. Ve hře zapni nameplaty přátelských hráčů: Možnosti > Nameplaty. Dokud jsou vypnuté, okno nastavení ukazuje oranžovou nápovědu.
2. Buď ve skupině.
3. Každý člen dostane barevný obrys kolem lišty zdraví a malý štítek vlevo od ní: P pro skupinu, R pro raid.
4. Nastavení > Značky skupiny: Použít barvu třídy (Use the class colour, výchozí zapnuto) dá každé třídě její barvu. Vypni ji a použiješ jednu barvu pro skupinu a jednu pro raid (políčka barev se aktivují). Tloušťka obrysu je 1 až 4.
5. Zapnout a vypnout lze pravým klikem na tlačítko u minimapy nebo `/wf marks off` / `on`.

Když to nefunguje: nameplate poprvé spatřený v boji dostane značku až po boji.

### Chci používat tlačítko u minimapy
- Levý klik: okno nastavení. Pravý klik: značky skupiny zap/vyp. Tažení: přesun kolem minimapy (uloží se).
- Ztratilo se? `/wf minimap reset`. Skrýt nebo ukázat: `/wf minimap off` / `on`, nebo Nastavení > Obecné > Zobrazit tlačítko u minimapy.

### Chci ukazatel stacků Arcane Blast (mág)
1. Procs musí být zapnuté (výchozí) a zaškrtnutý Ukazatel stacků Arcane Blast (jen mág).
2. Sešli Arcane Blast. Ukazatel má 4 puntíky a vpravo odpočet (zbývající sekundy); objeví se s prvním Blastem a zmizí, když stacky dojdou.
3. Zatímco se Blast sesílá, další puntík je ztmavený (přicházející). Rozsvítí se po úspěšném seslání a zhasne při přerušení nebo selhání.
4. Při 4/4 ukazatel zlatě pulzuje a se zapnutou nápovědou ukáže ikony Arcane Wrath a Arcane Missiles.
5. V boji hra může skrýt skutečný počet stacků, proto ho Wayfarer odhaduje z tvých seslání a opraví, když je aura čitelná.

### Chci HUD přesunout, zamknout a vyzkoušet
1. Mimo boj zadej `/wf proc test` (nebo Nastavení > Procs > Testovací režim): falešné stacky 0 až 4 a postupně se rozsvítí všechny proc ikony. Skončí samo po 30 sekundách.
2. Klikni na Odemknout pozici (nebo `/wf proc unlock`) a HUD přetáhni. Po 90 sekundách se zamkne sám, nebo `/wf proc lock`.
3. Velikost % mění velikost (50 až 200). `/wf proc reset` vrátí pozici a velikost.

### Chci proc ikony, které fungují i v boji
V boji hra skrývá tvoje aury před doplňky. Proto ikony kreslí kontejner aur od Blizzardu (ikona, uplývání času, počet stacků); Wayfarer aury nečte. Missile Barrage a Shadow Trance navíc označí své kouzlo září procu, která je čitelná i v boji.
1. Nastavení > Procs > Proc ikony musí být zaškrtnuté.
2. Když v boji ikony nevidíš, spusť `/wf proc diag` v boji s aktivním procem a `/wf proc container off` vrátí staré ikony (mimo boj fungují vždy).
3. Omezení tohoto klienta: Wayfarer v boji nečte tvoje aury a kontejner se staví jen mimo boj (přihlášení, vstup do světa, konec boje), takže změny z boje se použijí až po něm.

### Chci vybrat, které buffy se zobrazí jako procs
1. Mimo boj otevři Nastavení > Procs a sjeď na Buffy, které teď vidím: jeden řádek pro každý buff, který na sobě máš.
2. Zaškrtni Zobrazit jako proc. Buff dostane ikonu, dokud je na tobě, v boji i mimo něj. Odškrtnutím ji odebereš.
3. Vestavěné procs tvé třídy jsou zaškrtnuté a zamčené. Uložených buffů je nejvýše 40.
4. V boji se seznam neobnovuje a drží poslední stav.
5. Ručně: `/wf proc add <spellId>`; id buffu, který máš, ukáže `/wf proc auras`. `/wf proc ids` vypíše sledovaná id.

### Chci procs pro jinou třídu
Šaman (Clearcasting z Elemental Focus, Flurry, Nature's Swiftness), druid (Clearcasting z Omen of Clarity, Nature's Grace, Nature's Swiftness), kněz (Inner Focus, Spirit Tap, Power Infusion) a černokněžník (Shadow Trance) mají ikonu, dokud buff trvá. Ukazatel stacků není. Tato id kouzel zatím nejsou na Forever ověřená: když ikona chybí, spusť `/wf proc auras`, dokud buff trvá, a nahlas id a jméno, nebo buff přidej sám podle předchozího postupu. Válečník, lupič, lovec a paladin vestavěné procs nemají, ale buffy zaškrtnout můžou.

### Chci rybařit jednou klávesou
1. Nastavení > Rybaření: Rybařit jednou klávesou je výchozí zapnuté, ale nic se nepřiřadí, dokud nezvolíš klávesu.
2. Klikni na tlačítko Klávesa rybaření, stiskni klávesu (nebo prostřední či boční tlačítko myši). Escape nebo levý/pravý klik zruší. Nebo `/wf fish key F` (`ALT-F`, `BUTTON4`). Smazat ji odebere.
3. Nasaď rybářský prut (klávesa se standardně použije jen s ním).
4. Stiskni klávesu: hodí udici. Když uvidíš nebo uslyšíš šplouchnutí, stiskni znovu: vytáhne. S vypnutým automatickým lootem další stisk vezme kořist. Jeden stisk je jedna akce.
5. Tvoje vlastní klávesy se nemění; Wayfarer klávesu přebíjí, dokud je rybaření zapnuto, a řekne ti, když přebije některou z tvých.

Když to nefunguje: SKTools Easy Fishing a jiné doplňky s rybařením jednou klávesou se překrývají. Na jedné klávese používej jen jeden; nastavení i `/wf fish status` upozorní, že je aktivní jiný.

### Chci zjistit, co se děje
`/wf status` ukáže, co je zapnuto. `/wf proc status` řekne, proč procs HUD běží či ne. `/wf proc diag` (v boji s aktivním procem) ukáže, co klient doplňku dovolí číst. `/wf fish status` ukáže klávesu a konflikty.

### Chci změnit jazyk
`/wf lang auto`, `/wf lang en` nebo `/wf lang cs`, nebo tlačítko Jazyk v Nastavení > Obecné. Automaticky znamená česky pro český klient nebo s načteným CzechForever. `/reload` netřeba. Diagnostické výpisy a hlášení problému zůstávají anglicky.

### Chci vše obnovit
Nastavení > Obnovit výchozí (Reset to defaults; dva kliky, první změní text na Opravdu obnovit? na 3 sekundy), nebo `/wf reset`. Zvolený jazyk zůstane.

## Nastavení vysvětleno

Žádné nastavení nevyžaduje `/reload`.

**Obecné** (General)

| Volba | Výchozí | Co dělá |
|---|---|---|
| Zobrazit tlačítko u minimapy | zapnuto | Ukáže nebo skryje kulaté tlačítko |
| Jazyk | Automaticky | Automaticky, English nebo Čeština |

**Značky skupiny** (Party marks)

| Volba | Výchozí | Co dělá |
|---|---|---|
| Označit členy skupiny a raidu na nameplatech | zapnuto | Celý modul |
| Barevný obrys kolem lišty zdraví | zapnuto | Obrys |
| Malý štítek (P / R) vlevo od lišty | zapnuto | Štítek |
| Použít barvu třídy | zapnuto | Vypnuto = dvě barvy níže |
| Barva skupiny / Barva raidu | zelená / oranžová | Jen bez barvy třídy |
| Tloušťka obrysu | 2 | 1 až 4 |

**Procs** (Procs a časovače)

| Volba | Výchozí | Co dělá |
|---|---|---|
| Zapnout procs a časovače | zapnuto | Celý modul |
| Ukazatel stacků Arcane Blast (jen mág) | zapnuto | Puntíky a časovač |
| Další stack ztmavený během sesílání | zapnuto | Přicházející puntík |
| Proc ikony | zapnuto | Ikony procs a zaškrtnutých buffů |
| Nápověda při max stacích | zapnuto | Arcane Wrath a Missiles při 4/4 |
| Záře na tlačítkách akčních lišt (vlastní překryv) | vypnuto | Extra záře přes tlačítka; tlačítka se nemění |
| Velikost % | 100 | 50 až 200 |
| Odemknout pozici, Testovací režim, Obnovit pozici | | Umístění HUD |
| Buffy, které teď vidím | | Zaškrtni Zobrazit jako proc |

**Rybaření** (Fishing)

| Volba | Výchozí | Co dělá |
|---|---|---|
| Rybařit jednou klávesou | zapnuto | Nic se nepřiřadí, dokud není klávesa |
| Klávesa rybaření / Smazat | nenastaveno | Zvolí nebo odebere klávesu |
| Jen s nasazeným rybářským prutem | zapnuto | Klávesa jen s prutem |
| Dosáhnout na splávek klávesou | zapnuto | Zvětší dosah interakce při hodu, poté vrátí |
| Hlasitější šplouchnutí | vypnuto | Zvukové efekty naplno při hodu, poté vrátí |

## Příkazy

Také `/wayfarer`.

| Příkaz | Co dělá |
|---|---|
| `/wf`, `/wf settings` | Otevře nebo zavře nastavení |
| `/wf marks on` / `off` | Značky skupiny a raidu |
| `/wf minimap on` / `off` / `reset` | Tlačítko u minimapy |
| `/wf proc on` / `off` | Procs a časovače |
| `/wf proc test` / `unlock` / `lock` / `reset` | Umístění HUD |
| `/wf proc add <spellId>` / `ids` | Přidá buff jako proc / vypíše sledovaná id |
| `/wf proc container on` / `off` / `refresh` | Kontejner pro ikony v boji, nebo jen staré ikony |
| `/wf fish on` / `off` / `key <KEY>` / `clear` | Rybaření jednou klávesou |
| `/wf lang auto` / `en` / `cs` | Jazyk |
| `/wf reset` | Výchozí nastavení |
| `/wf help` | Seznam příkazů |
| Diagnostika: `/wf status`, `/wf proc status`, `/wf proc diag`, `/wf proc auras`, `/wf proc debug`, `/wf fish status` | viz postup "Chci zjistit, co se děje" |

## Když něco nefunguje

1. Je Wayfarer zapnutý na výběru postavy? Po nové instalaci hru úplně restartuj; po aktualizaci `/reload`.
2. V boji hra omezuje, co mohou doplňky číst: proc ikony kreslí kontejner a některé změny (klávesa rybaření, kontejner) počkají na konec boje.
3. Konflikty: SKTools Easy Fishing nebo jiný doplněk s rybařením na stejné klávese.
4. Vypnutí části: `/wf marks off`, `/wf proc off`, `/wf fish off`, `/wf minimap off`.
5. Verze: v řádku po přihlášení, dole v okně nastavení (Wayfarer vX.Y.Z) a v `/wf status`.
6. Hlášení: Nastavení > Nahlásit problém (Report a problem) otevře text s verzemi a nastavením (bez osobních údajů). Stiskni Ctrl+C, vlož ho do nového issue na https://github.com/sirTurbisCZ/wow-forever-addons/issues a popiš, co jsi dělal.

## Omezení a co je dobré vědět

- Zatím neověřeno ve hře: že kontejner v boji ukáže tvoje vlastní aury na tomto klientu, okno Arcane Blast (předpoklad 18 s) a zda ho nové seslání obnoví (obojí se učí ze skutečné aury; `/wf proc status` ukáže default nebo learned) a proc id šamana, druida, kněze a černokněžníka.
- Procs bez záře (např. Clearcasting, Flurry) lze v boji ukázat jen přes kontejner.
- Značky potřebují nameplaty přátel a tvoří se mimo boj.
- Vestavěné procs se sledují jen pro tvou třídu.
- Nic se nikam neposílá; ukládá se jen nastavení doplňku.
<!-- screenshot: ukazatel Arcane Blast se 4 puntíky a odpočtem -->
<!-- screenshot: značky skupiny na nameplatech -->
