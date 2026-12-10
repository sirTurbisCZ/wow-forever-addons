# Začínáme

Krátký průvodce pro hráče **World of Warcraft Forever**: co který addon dělá, které potřebuješ, jak je nainstalovat, aktualizovat a odstranit, kde jsou nastavení, jak zkontrolovat, že se všechno načetlo, a co dělat, když něco nefunguje. Anglická verze: [GETTING-STARTED.md](GETTING-STARTED.md).

## Co který addon dělá

| Addon | Co dělá |
|-------|---------|
| **BetterBackpack** | Nahrazuje společné tašky taškami s kategoriemi (Junk, Consumables, Gear, ...), s kategorií Junk, ze které se prodává, a volitelným košem na automatické ničení. Taška se v boji otevírá, zavírá a používá předměty jako tašky hry. Aukce se za tebe nezakládají. |
| **Plateband** | Jedna řada ikon aur nad jménem na každém nameplatu: tvoje debuffy, debuffy ostatních hráčů, buffy nepřátel k dispelu, krátké buffy na přátelích. Druh efektu poznáš i z tvaru okraje (tenký = debuff, tlustý = přínosný, tlustý se značkou v rohu = buff nepřítele k rozptýlení). Volba **My debuffs first** ukáže na nepřátelích jen tvé vlastní debuffy. |
| **Wayfarer** | Jedno tlačítko na minimapě a jedno okno nastavení: značky party a raidu na nameplatech, ikony procků a časovače pro každou třídu (ukazatel Arcane Blast pro mága), rybaření jedním tlačítkem, volitelné zvýraznění questových předmětů a míst sběru. |
| **Seekwell** | Hledání předmětů a mobů: co padá z tvého cíle, prohlížeč s hledáním a mapou zóny, seznam přání s upozorněními, stránka **Quest items** (co tvé questy ještě chtějí a kde to padá), připomínka předmětů ze seznamu přání při vstupu do dungeonu, učení z tvé vlastní kořisti. |
| **Seekwell_Locations** | Volitelná data pro Seekwell: původní spawny mobů z Classicu, aby měly piny na mapě i moby, které jsi nikdy neokradl. Nemá vlastní okno. |
| **ForeverErrorLog** | Sbírá Lua chyby ze všech addonů do jednoho okna, které zkopíruješ do hlášení chyby; označí chyby z bojových omezení Blizzardu a připomene soukromí. |
| **Auctionwell** | Aukční okno: hledání, nákup, prodej a rušení na tvá kliknutí, historie a trend cen, dno bez ztráty, sniper, který jen upozorní, zisk a ztráta a rada v tooltipu u výbavy: prodat obchodníkovi, dát na aukci, nebo rozčarovat. |

### Který potřebuji?

| Chci... | Nainstaluj |
|---------|------------|
| uklidit tašky a rychle prodat šrot | BetterBackpack |
| vidět debuffy na nameplatech | Plateband |
| na nameplatech poznat členy party a raidu | Wayfarer |
| rybařit jedním tlačítkem nebo vidět procky své třídy | Wayfarer |
| vědět, co padá z mobu nebo kde padá předmět | Seekwell (a Tnny's Mob Loot pro data) |
| vidět polohu mobů na mapě, i když jsem je neokradl | Seekwell + Seekwell_Locations |
| poslat užitečné hlášení chyby | ForeverErrorLog |
| obchodovat na aukci a vědět, jestli se to vyplatí | Auctionwell |

Addony jsou nezávislé: nainstaluj jen to, co chceš. ForeverErrorLog není pro žádný z nich povinný, ale hlášení chyb hodně usnadní.

## Instalace

1. Stáhni zip addonu ze stránky [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases).
2. Rozbal ho tak, aby existovala složka `World of Warcraft/_forever_/Interface/AddOns/<NázevAddonu>/` a soubor `.toc` byl přímo v ní (například `.../AddOns/Plateband/Plateband.toc`).
3. Na výběru postavy otevři **AddOns** a zkontroluj, že je addon zapnutý.
4. **Nově nainstalovaný addon vyžaduje úplný restart hry.** Napoprvé nestačí `/reload`.

Po přihlášení uvidíš v chatu řádek jako `[Plateband] v... · /pb`. Když chybí, addon se nenačetl: zkontroluj název složky.

## Aktualizace

Stáhni nový zip, rozbal ho přes starou složku a ve hře napiš `/reload`. Úplný restart je potřeba jen u nového addonu. Nastavení zůstane.

## Odinstalace

Zavři hru a smaž složku addonu z `Interface/AddOns/`. Jeho uložené nastavení zůstává v `World of Warcraft/_forever_/WTF/Account/<Účet>/SavedVariables/` (soubor se jménem addonu), dokud ho taky nesmažeš.

## První kroky

| Addon | Udělej jako první |
|-------|-------------------|
| BetterBackpack | Stiskni **B**. U obchodníka prodáš šedé předměty pravým klikem; `/bb settings` otevře nastavení. |
| Plateband | Zaměř nepřítele s tvým debuffem. `/pb` nebo tlačítko na minimapě otevře nastavení. |
| Wayfarer | Klikni na tlačítko na minimapě. Pro značky party zapni v nastavení hry nameplaty přátelských hráčů. Rybaření: nastav klávesu v Nastavení > Rybaření nebo `/wf fish key F`. |
| Seekwell | Zaměř moba a použij `/sw target` (nebo nastav klávesu tlačítkem **Set key** v `/sw settings`). `/sw` otevře prohlížeč. |
| Seekwell_Locations | Nic: Seekwell ho načte, když ho potřebuje. |
| ForeverErrorLog | `/felog` otevře okno s chybami. |
| Auctionwell | Otevři aukci: okno se otevře vedle okna hry. `/aw` otevře nastavení. |

## Kde najdeš nastavení

Ke každému addonu vedou tři cesty. Vyber, která se ti hodí.

1. **Esc > Options > AddOns**, pak jméno addonu: jedno tlačítko **Open settings** (Otevřít nastavení) otevře vlastní okno addonu. Stránka existuje, jen když ji hra nabízí; když chybí, použij další cesty.
2. **Nabídka AddOns u minimapy** (tlačítko vedle minimapy se seznamem addonů): klikni na položku addonu. Seekwell: levý klik otevře prohlížeč, pravý nastavení.
3. **Vlastní tlačítko nebo příkaz addonu**:

| Addon | Vlastní tlačítko | Příkaz |
|-------|------------------|--------|
| BetterBackpack | bez tlačítka na minimapě; ozubené kolo na tašce | `/bb settings` |
| Plateband | tlačítko na minimapě | `/pb` |
| Wayfarer | tlačítko na minimapě (levý klik nastavení, pravý značky party zap/vyp) | `/wf` |
| Seekwell | lupa na minimapě (levý klik prohlížeč, pravý nastavení) | `/sw settings` |
| ForeverErrorLog | tlačítko na minimapě | `/felog` (nastavení nemá: **Open settings** otevře okno s chybami, volby jsou příkazy) |
| Seekwell_Locations | žádné | `/sw locations on` / `off` / `status` |
| Auctionwell | tlačítko s mincí u minimapy | `/aw` |

Ztratilo se tlačítko na minimapě? `/wf minimap reset`, `/sw minimap reset`, `/pb minimap` (přepíná), `/felog minimap` (přepíná).

## Zkontroluj, že se všechno načetlo

1. Po přihlášení vypíše každý addon do chatu jeden řádek se svou verzí. U současných vydání uvidíš:
   - `[BetterBackpack] v<version> · /bb`
   - `[Plateband] v<version> · /pb`
   - `[Wayfarer] v<version> · /wf`
   - `[Seekwell] v<version> · /sw · Tinny data: yes` (`Tinny data not available` znamená, že chybí Tnny's Mob Loot)
   - `[ForeverErrorLog] v<version> · /felog` (při vypnutém zachytávání přibude `capture OFF (/felog on)`)
2. Seekwell_Locations nic nevypisuje; `/sw locations status` ukáže, jestli ho Seekwell vidí.
3. Napiš `/felog`. Hlavička nahoře v okně vypisuje verze všech načtených addonů z této sbírky (`Addons: ...`). Addon, který v řádku chybí, se nenačetl.
4. Chybí řádek? Zkontroluj, že je addon zapnutý na výběru postavy, že se složka jmenuje přesně jako addon a `.toc` je v ní, a že jsi po nové instalaci úplně restartoval hru.
5. Verze se liší od seznamu výše? Máš starší nebo novější vydání; aktualizuj ze stránky [Releases](https://github.com/sirTurbisCZ/wow-forever-addons/releases).

## Když něco nefunguje

Každý addon má kontrolu, která jen čte: ověří části v běžící hře a vypíše do chatu po jednom řádku PASS, FAIL nebo SKIP a souhrn. SKIP jen znamená, že kontrola nejdřív potřebuje něco připravit (třeba cíl nebo být mimo boj). Výpis je vždy anglicky.

| Příkaz | Co kontroluje | Poznámky |
|--------|---------------|----------|
| `/bb selftest` | zapojení tašky, slot tlačítka po boji, obsluhu Esc, blokované akce, herní funkce, které taška potřebuje | nic neprodává ani nepřesouvá |
| `/bb combat` (nebo `/bb combat copy`) | časovou osu posledních 40 událostí v boji se stavem tašky | použij po souboji, ve kterém taška zlobila; `copy` otevře okno ke kopírování |
| `/wf selftest` | id spellů procs tvé třídy, kontejner ikon v boji, klávesu rybaření, kolidující rybářský addon, blokované akce | FAIL u id procu znamená, že je to id na Forever špatně |
| `/pb selftest` | zapojení a čtyři živé kontroly (kontejner aur nameplatu, tajné aury, funkce tooltipu aury, blokované akce) | nejdřív zaměř nepřítele s nameplatem |
| `/sw selftest` | všechny části Seekwellu včetně jazyka, odkazu v chatu, funkcí deníku questů a položky v nabídce AddOns | WARN je jen rada (třeba chybí nepovinný zdroj dat) |
| `/felog selftest` | že se záměrná zkušební chyba zachytí a předá dál, a limity textu issue | zkušební chyba se zase odstraní |

Co vložit do issue (vše v jednom příspěvku):

1. Co jsi dělal, co jsi čekal a co jsi viděl, a řádek s verzí addonu.
2. Text **Report a problem** daného addonu (BetterBackpack, Plateband, Wayfarer a Seekwell mají tlačítko v okně nastavení; ForeverErrorLog místo toho **Copy for GitHub issue**).
3. Výpis selftestu toho addonu, zkopírovaný z chatu nebo jako snímek obrazovky chatu. Při problému tašky v boji přidej text z `/bb combat copy`.
4. Každou Lua chybu: `/felog`, klikni na chybu, **Copy for GitHub issue**.

Před zveřejněním zkontroluj text, jestli neobsahuje jména postav, guildy a realmu. Texty **Report a problem** se skládají z verzí, jazyka a nastavení a žádné takové jméno nemají, ale zkopírovaný řádek z chatu nebo text chyby mít může.

## Úplné návody

Každý addon má návod s postupy krok za krokem, anglicky i česky:

| Addon | Anglicky | Česky |
|-------|----------|-------|
| BetterBackpack | [GUIDE.md](addons/BetterBackpack/Docs/GUIDE.md) | [GUIDE.cs.md](addons/BetterBackpack/Docs/GUIDE.cs.md) |
| Plateband | [GUIDE.md](addons/Plateband/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Plateband/Docs/GUIDE.cs.md) |
| Wayfarer | [GUIDE.md](addons/Wayfarer/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Wayfarer/Docs/GUIDE.cs.md) |
| Seekwell | [GUIDE.md](addons/Seekwell/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Seekwell/Docs/GUIDE.cs.md) |
| Seekwell_Locations | [README](addons/Seekwell_Locations/Docs/README.md) | (stejný) |
| ForeverErrorLog | [GUIDE.md](addons/ForeverErrorLog/Docs/GUIDE.md) | [GUIDE.cs.md](addons/ForeverErrorLog/Docs/GUIDE.cs.md) |
| Auctionwell | [GUIDE.md](addons/Auctionwell/Docs/GUIDE.md) | [GUIDE.cs.md](addons/Auctionwell/Docs/GUIDE.cs.md) |

## Volitelné doplňky

- **Tnny's Mob Loot**: data o kořisti, která Seekwell čte. Bez něj Seekwell ukáže jen to, co jsi sám získal.
- **ForeverDungeonJournal**: dungeony, bossové a jejich kořist; Seekwell je ukazuje na záložce Dungeons.
- **forever-db** ([repozitář](https://github.com/foreverfraddons/forever-db)): velká databáze Forever npc, předmětů a poloh, kterou Seekwell umí použít. Jak ji nainstalovat, je v README Seekwellu.
- **CzechForever**: české uživatelské rozhraní a písma s českými písmeny. Addony se po jeho načtení (nebo na českém klientu) přepnou do češtiny.

## Paměť a výkon

Data forever-db jsou velká: načtené tabulky zabírají zhruba 60 až 100 MB paměti, takže na slabším počítači je vypni příkazem `/sw fdb off`. `/sw perf` ukáže paměť a CPU po addonech.

## Nahlášení problému

- Ve hře: okno nastavení BetterBackpack, Plateband, Wayfarer a Seekwell má tlačítko **Report a problem**, které otevře text ke zkopírování (Ctrl+C) do issue. Obsahuje verze, jazyk a nastavení, žádná jména postav, guild ani realmů.
- Chyby: otevři `/felog` (ForeverErrorLog), klikni na **Copy for GitHub issue** a text vlož do hlášení. Jeho okénko připomíná zkontrolovat jména postav, guild a realmů před zveřejněním.
- Pak založ nové issue na stránce [Issues](https://github.com/sirTurbisCZ/wow-forever-addons/issues) a popiš, co jsi dělal a co jsi viděl; co dalšího vložit, je v části „Když něco nefunguje“ výše.

## Omezení a co zatím není ověřeno

Tyto poznámky vznikly z kódu, changelogů a vlastních testů addonů; ne každý krok byl potvrzen v živé hře.

- **Procky Wayfarer:** id kouzel pro proc ikony všech tříd kromě otestovaných mágových (Clearcasting, Missile Barrage, Presence of Mind) pocházejí z veřejného zdroje a na Forever nejsou ověřená. Ikona může chybět; `/wf proc auras` při aktivním buffu ukáže skutečné id, nahlas ho prosím. Ani to, zda kontejner ikon v boji ukáže tvé vlastní aury, není ověřeno.
- **Rada s rozčarováním (Auctionwell):** šance a materiály jsou z tabulky pro Classic a na Forever nejsou ověřené.
- **Aukce:** BetterBackpack aukce nezakládá. Pravý klik tam dá předmět do prodejního políčka, jako v taškách hry; aukci založíš sám.
- **Taška v boji:** dokud je taška otevřená, políčka zůstávají do konce souboje na místě; třídění, ničení a hromadné přesuny počkají na konec boje. Pošta a značka úkolu zatím nejsou ve hře potvrzené.
- **Bojová omezení:** v boji hra před addony skrývá část informací (aury, identity jednotek, „secret values“). Některé změny počkají na konec souboje a něco se tam ukázat nedá; ForeverErrorLog takové chyby označí jako omezení Blizzardu.
- **Seekwell:** připomínka dungeonu potřebuje ForeverDungeonJournal a její odkaz v chatu není ve hře potvrzený; předměty z questů se hledají podle jména, takže některé ukážou „item not recognised“, dokud nezapneš data ForeverDB (`/sw fdb on`); polohy na mapě jsou neúplné.

## Časté otázky

**Klávesa pro tašky nic nedělá, nebo otevírá tašky Blizzardu.** Pravděpodobně je aktivní jiný addon na tašky (například BagShelves nebo CombinedBags); vypni ho. `/bb bagkey` ukáže, jestli je klávesa BetterBackpacku. Když zlobí sama taška, `/bb safe` vrátí tašky Blizzardu.

**Nainstaloval jsem addon a nic se neděje.** Nový addon potřebuje úplný restart hry, ne `/reload`. Zkontroluj taky, že se složka jmenuje přesně jako addon, soubor `.toc` je v ní a addon je zapnutý na výběru postavy.

**Česká písmena jsou čtverečky nebo chybí.** Výchozí písma hry nemusí mít česká písmena. Nainstaluj CzechForever, který má písma s českou diakritikou. Bez něj na nečeském klientu zůstanou addony v angličtině. Jazyk vynutíš příkazem `/bb lang`, `/pb lang`, `/wf lang`, `/sw lang` nebo `/felog lang` (`auto`, `en` nebo `cs`).

**Na nameplatech chybí značky (P / R).** V nastavení hry (Options > Nameplates) musí být zapnuté nameplaty přátelských hráčů a musíš být v partě nebo raidu. Nameplat poprvé spatřený v boji dostane značku až po boji.

**Plateband nezobrazuje ikony.** `/pb diagnose` s cílem na nameplatu ukáže `enabled=`. Pokud je tam false, uložilo se dřívější `/pb off`: napiš `/pb on`. Debuffy seslané NPC a moby se nikdy nezobrazují.

**Seekwell nezobrazuje žádnou kořist.** Bez Tnny's Mob Loot zná Seekwell jen to, co jsi sám získal, takže ho nainstaluj (řádek Seekwellu po přihlášení říká `Tinny data: yes` nebo `Tinny data not available`). Některá místa skrývají identitu jednotky před addony (takzvané „secret values“); tam se nedá nic dohledat. Hráči a mazlíčci dostanou krátkou zprávu místo seznamu.

**Klávesa Seekwellu nic nedělá.** Klikni na **Set key** na stránce Target v `/sw settings`, nebo ji nastav v Game Menu > Options > Key Bindings > AddOns > Seekwell.

**Quest items píše „item not recognised“.** Deník questů dává jen jméno předmětu a Seekwell ho hledá ve hře, v datech Tnny a v datech ForeverDB. Napiš `/sw fdb on` (potřebuje datový addon ForeverDB, viz výše); „no known source“ znamená, že Seekwell předmět zná, ale neví, kde padá.

**Proc ikona Wayfarer se nikdy neukáže.** Její id kouzla může být na Forever špatně. Dokud buff trvá, spusť `/wf proc auras` a pak nahlas id a jméno, nebo buff zaškrtni v Settings > Procs > Buffs I can see now.

**Seekwell zabírá hodně paměti.** To jsou data forever-db. Vypni je příkazem `/sw fdb off`.

**Předmět zmizel z kategorie nebo je v nesprávné.** Pravděpodobně jsi BetterBackpack naučil pravidlo přetažením na jinou hlavičku. `/bb assign <itemID> clear` ho zruší, nebo ho odstraň v Settings > Lane rules. Hromadný prodej prodává celou kategorii jen u Junk; ostatní kategorie přeskočí questové předměty a zelené a lepší vybavení.

**Chybí tlačítko na minimapě.** Použij reset příslušného addonu: `/wf minimap reset`, `/sw minimap reset`, nebo `/pb minimap` pro přepnutí tlačítka Plateband.
