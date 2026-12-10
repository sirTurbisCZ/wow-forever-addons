# Wayfarer: návod pro hráče

English version: [GUIDE.md](GUIDE.md). Technická reference: [README.md](README.md).

## Co to je

Wayfarer je jeden doplněk s jedním tlačítkem u minimapy a jedním oknem nastavení. Označuje členy skupiny a raidu na nameplatech, ukazuje procs tvé třídy (a pro mágy ukazatel stacků Arcane Blast) v malém HUD a umožňuje rybařit jednou klávesou.

Nehraje za tebe: nikdy za tebe neseká rybu, neseslá rotaci a nemění zdravotní lišty ani tlačítka akčních lišt od Blizzardu.

## Prvních pět minut

1. Zkontroluj instalaci: na výběru postavy musí být Wayfarer zapnutý. Nově nainstalovaný doplněk vyžaduje úplný restart hry (`/reload` poprvé nestačí). Po přihlášení uvidíš v chatu `[Wayfarer] v0.5.2 · /wf` a malé kulaté tlačítko u minimapy.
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
- Bez tlačítka? Wayfarer je i v seznamu doplňků u tlačítka doplňků na minimapě (klik: nastavení) a v Možnosti > AddOns > Wayfarer otevře stejné okno tlačítko **Otevřít nastavení**.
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
Každá třída má vestavěné proc ikony, které se ukážou, dokud buff trvá. Mimo mága není ukazatel stacků.

| Třída | Proc | Co ti říká | Id |
|---|---|---|---|
| Mág | Clearcasting | další kouzlo nestojí manu | otestováno |
| Mág | Missile Barrage | Arcane Missiles je posílené (hra toto kouzlo i rozsvítí) | otestováno |
| Mág | Presence of Mind | další kouzlo je okamžité | otestováno |
| Mág | Heating Up | krity se sčítají a další Pyroblast je rychlejší (hra rozsvítí Pyroblast) | neověřeno |
| Mág | Fingers of Frost | 2 náboje na 15 s | neověřeno |
| Šaman | Clearcasting (Elemental Focus) | další útočné kouzlo stojí méně many | neověřeno |
| Šaman | Flurry | rychlejší útoky po kritu | neověřeno |
| Šaman | Nature's Swiftness | další kouzlo přírody je okamžité | neověřeno |
| Šaman | Maelstrom Weapon | stackuje do 5, každý zrychlí a zlevní Lightning Bolt o 20 % | neověřeno |
| Druid | Clearcasting (Omen of Clarity) | další kouzlo nestojí manu | neověřeno |
| Druid | Nature's Grace | další kouzlo se sesílá rychleji | neověřeno |
| Druid | Nature's Swiftness | další kouzlo přírody je okamžité | neověřeno |
| Druid | Eclipse | Wrath nabije další Starfiry, nejvýš 4 | neověřeno |
| Kněz | Inner Focus | další kouzlo nestojí manu a víc kritá | neověřeno |
| Kněz | Spirit Tap | rychlejší regenerace many po zabití | neověřeno |
| Kněz | Power Infusion | na chvíli víc síly kouzel a levnější kouzla | neověřeno |
| Kněz | Holy Purpose (Searing Light) | další Holy Nova nestojí manu | neověřeno |
| Černokněžník | Shadow Trance (Nightfall) | další Shadow Bolt je okamžitý (hra rozsvítí Shadow Bolt) | neověřeno |
| Černokněžník | Decimation | 10 s okno, které posílí Soul Fire | neověřeno |
| Paladin | Infusion of Light | další Holy Light je rychlejší | neověřeno |
| Paladin | Redoubt | po zásahu 10 s větší šance na blok | neověřeno |
| Válečník | Enrage | buff Enrage, který se může spustit po zranění | neověřeno |
| Válečník | Flurry | +10 % rychlosti útoku na 15 s | neověřeno |
| Lovec | Quick Shots | +30 % rychlosti střelby na 12 s | neověřeno |
| Lovec | Rapid Killing | další výstřel po zabití zasáhne silněji, 20 s | neověřeno |
| Lupič | Remorseless | po zabití 20 s větší šance na kritický zásah dalšího úderu | neověřeno |

Ikona jen ukazuje, že buff na tobě je; Wayfarer nemění, co buff dělá. Krátké popisy jsou obvyklý význam z Classicu nebo poznámky z kódu doplňku, takže přesná čísla na Forever se mohou lišit. „Neověřeno“ znamená, že id kouzla pochází z veřejného zdroje a na Forever ho zatím nikdo nepotvrdil: id neověřena, zkontroluj `/wf proc auras`, dokud buff trvá. Wake of Fire, Revelation a Vengeance jsou vynechané schválně (nejistota) a také schopnosti, které se jen stanou použitelnými (Overpower, Revenge, Riposte, Mongoose Bite), a buffy na cooldowny.

Když ikona chybí: spusť `/wf proc auras`, dokud buff trvá, a nahlas id a jméno, nebo buff přidej sám podle předchozího postupu.

### Chci rybařit jednou klávesou
1. Nastavení > Rybaření: Rybařit jednou klávesou je výchozí zapnuté, ale nic se nepřiřadí, dokud nezvolíš klávesu.
2. Klikni na tlačítko Klávesa rybaření, stiskni klávesu (nebo prostřední či boční tlačítko myši). Escape nebo levý/pravý klik zruší. Nebo `/wf fish key F` (`ALT-F`, `BUTTON4`). Smazat ji odebere.
3. Nasaď rybářský prut (klávesa se standardně použije jen s ním).
4. Stiskni klávesu: nahodí. Až splávek zabere (uvidíš nebo uslyšíš), stiskni tutéž klávesu znovu: chytí rybu. Dokud je vlasec ve vodě, klávesa znovu nenahazuje. Při vypnutém automatickém lootu další stisk sebere kořist. Jeden stisk je jedna akce.
5. Tvoje vlastní klávesy se nemění; Wayfarer klávesu přebíjí, dokud je rybaření zapnuto, a řekne ti, když přebije některou z tvých.

Když to nefunguje: SKTools Easy Fishing a jiné doplňky s rybařením jednou klávesou se překrývají. Na jedné klávese používej jen jeden; nastavení i `/wf fish status` upozorní, že je aktivní jiný.

### Chci vidět questové předměty a místa sběru
1. Nastavení > Obecné: zaškrtni **Zvýraznit questové předměty a místa sběru** (Highlight quest items and gathering nodes), nebo napiš `/wf highlight on`. Ve výchozím stavu je to vypnuté.
2. Questové předměty ve světě jiskří.
3. S bylinkářstvím nebo těžbou dojdi k bylině nebo rudě a otoč se k ní (asi 20 yardů). Stoupají z ní zlaté jiskry a nad nimi je herní ikona krumpáče nebo byliny. Hra vybírá vždy jeden objekt, takže označený je jen nejbližší před tebou; v boji se nic neukazuje.
4. Mění se tím nastavení hry (jiskření kořisti a cílení interakce), takže hra může vybírat i jiné objekty kolem tebe. Odškrtnutím se vrátí tvoje hodnoty; udělej to, než Wayfarer odebereš.

Když to nefunguje: názvy bylin a rud se poznají jen na anglickém klientu hry. `/wf highlight` ukáže nalezené profese.

### Chci zjistit, co se děje
`/wf status` ukáže, co je zapnuto. `/wf proc status` řekne, proč procs HUD běží či ne. `/wf proc diag` (v boji s aktivním procem) ukáže, co klient doplňku dovolí číst. `/wf probe cdm` (jen čte) vypíše řádky PASS / INFO o tom, co klient doplňku dovolí vidět z Cooldown Manageru; `/wf probe cdm arm` udělá stejný odběr 2 s po začátku příštího boje a na jeho konci a oba výpisy zobrazí až po boji. `/wf fish status` ukáže klávesu a konflikty. `/wf selftest` zkontroluje části v běžící hře (id spellů procs, kontejner ikon v boji, nastavení a zrušení klávesy rybaření, překryv se SKTools Easy Fishing, blokované akce) a vypíše řádek PASS / FAIL / SKIP na každou; při potížích ho vlož do issue.

### Chci zkontrolovat, že Wayfarer v mé hře funguje (selftest)
1. Mimo boj napiš `/wf selftest`.
2. Vypíše po jednom řádku PASS, FAIL nebo SKIP pro: id spellů procs tvé třídy (zda se přeloží na čekané jméno), kontejner ikon v boji, klávesu rybaření (zkušební klávesa se nastaví a zase zruší), překryv se SKTools Easy Fishing a počet akcí, které hra zablokovala (má být 0). Poslední řádek je souhrn. Výpis je anglicky.
3. FAIL u id procu pojmenuje id a co hra odpověděla: takové id je na Forever špatně, nahlas ho s výpisem `/wf proc auras`. SKIP znamená, že kontrola potřebuje něco navíc (třeba být mimo boj).
4. Nic znatelně nemění. Při potížích výpis vlož do issue.

### Chci nahlásit problém
1. Otevři nastavení (`/wf`), dole klikni na **Nahlásit problém** (Report a problem) a v okně stiskni Ctrl+C.
2. Text obsahuje: odkaz na issues, verzi Wayfarer, build klienta, jazyk, tvou třídu (např. MAGE), verze načtených doplňků z této sbírky a tvé nastavení jako řádky `klíč=hodnota`. Neobsahuje jména postav, gild ani realmů: vypisují se jen známé klíče nastavení, hodnota jen když je to krátké prosté slovo nebo číslo (jinak `?`) a seznamy ukazují jen čísla.
3. Vlož ho do nového issue na https://github.com/sirTurbisCZ/wow-forever-addons/issues, přidej výpis `/wf selftest` a napiš, co jsi dělal. I tak si svou zprávu před zveřejněním projdi, jestli v ní nejsou jména.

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
| Zvýraznit questové předměty a místa sběru | vypnuto | Questové předměty jiskří; tvoje byliny a rudy dostanou zlaté jiskry |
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
| Jen šplouchnutí | vypnuto | Dokud je vlasec ve vodě: zvuk zapnutý (i když jinak hraješ bez něj), efekty a hlavní hlasitost naplno, hudba, okolí a dialogy ztlumené. Po hodu se vše vrátí. Naplno budou i ostatní herní efekty v okolí |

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
| `/wf proc auras` | Vypíše buffy a debuffy na tobě i s id (na kontrolu nebo nahlášení id procu) |
| `/wf proc container on` / `off` / `refresh` | Kontejner pro ikony v boji, nebo jen staré ikony |
| `/wf fish on` / `off` / `key <KEY>` / `clear` | Rybaření jednou klávesou |
| `/wf highlight on` / `off` | Questové předměty a místa sběru |
| `/wf lang auto` / `en` / `cs` | Jazyk |
| `/wf reset` | Výchozí nastavení |
| `/wf help` | Seznam příkazů |
| Diagnostika: `/wf status`, `/wf proc status`, `/wf proc diag`, `/wf proc auras`, `/wf proc debug`, `/wf probe cdm`, `/wf fish status`, `/wf selftest` | viz postup "Chci zjistit, co se děje" |

## Když něco nefunguje

1. Je Wayfarer zapnutý na výběru postavy? Po nové instalaci hru úplně restartuj; po aktualizaci `/reload`.
2. V boji hra omezuje, co mohou doplňky číst: proc ikony kreslí kontejner a některé změny (klávesa rybaření, kontejner) počkají na konec boje.
3. Konflikty: SKTools Easy Fishing nebo jiný doplněk s rybařením na stejné klávese.
4. Vypnutí části: `/wf marks off`, `/wf proc off`, `/wf fish off`, `/wf minimap off`.
5. Verze: v řádku po přihlášení, dole v okně nastavení (Wayfarer vX.Y.Z) a v `/wf status`.
6. Hlášení: Nastavení > Nahlásit problém (Report a problem) otevře text s verzemi a nastavením (bez osobních údajů). Stiskni Ctrl+C, vlož ho do nového issue na https://github.com/sirTurbisCZ/wow-forever-addons/issues a popiš, co jsi dělal.

## Omezení a co je dobré vědět

- Zatím neověřeno ve hře: že kontejner v boji ukáže tvoje vlastní aury na tomto klientu, okno Arcane Blast (předpoklad 18 s) a zda ho nové seslání obnoví (obojí se učí ze skutečné aury; `/wf proc status` ukáže default nebo learned) a proc id všech tříd kromě otestovaných mágových (Clearcasting, Missile Barrage, Presence of Mind). Některý proc proto nemusí mít ikonu, dokud se id nepotvrdí.
- Procs bez záře (např. Clearcasting, Flurry) lze v boji ukázat jen přes kontejner.
- Značky potřebují nameplaty přátel a tvoří se mimo boj.
- Vestavěné procs se sledují jen pro tvou třídu.
- Nic se nikam neposílá; ukládá se jen nastavení doplňku.
## Řešení potíží

- **Proc nemá ikonu:** id může být na Forever špatně. Získej buff, spusť `/wf proc auras` a nahlas id a jméno, nebo buff zaškrtni v Nastavení > Procs > Buffy, které teď vidím.
- **Žádné proc ikony v boji:** `/wf proc diag` v boji s aktivním procem, pak `/wf proc container off` vrátí staré ikony.
- **Žádné značky na nameplatech:** zapni nameplaty přátelských hráčů (Možnosti > Nameplaty) a buď ve skupině; nameplate poprvé spatřený v boji dostane značku až po boji.
- **Klávesa rybaření nic nedělá:** zvol klávesu (`/wf fish key F`), nasaď prut, `/wf fish status`; jiný doplněk s rybařením jednou klávesou (SKTools Easy Fishing) na stejné klávese se překrývá.
- **Chybí tlačítko u minimapy:** `/wf minimap reset`, nebo použij seznam doplňků u tlačítka doplňků na minimapě či Možnosti > AddOns > Wayfarer.
- **Něco nesedí:** `/wf selftest`, pak **Nahlásit problém** a obojí vlož do issue. Chyby: `/felog`, pokud je nainstalovaný ForeverErrorLog.

<!-- screenshot: ukazatel Arcane Blast se 4 puntíky a odpočtem -->
<!-- screenshot: značky skupiny na nameplatech -->
