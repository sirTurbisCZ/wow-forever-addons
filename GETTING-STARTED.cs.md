# Začínáme

Krátký průvodce pro hráče **World of Warcraft Forever**: co který addon dělá, které potřebuješ, jak je nainstalovat, aktualizovat a odstranit a co udělat jako první. Anglická verze: [GETTING-STARTED.md](GETTING-STARTED.md).

## Addony

| Addon | Co dělá |
|-------|---------|
| **BetterBackpack** | Nahrazuje společné tašky taškami s kategoriemi (Junk, Consumables, Gear, ...), s kategorií Junk, ze které se prodává, a volitelným košem na automatické ničení. |
| **Plateband** | Jedna řada ikon aur nad jménem na každém nameplatu: tvoje debuffy, debuffy ostatních hráčů, buffy nepřátel k dispelu, krátké buffy na přátelích. |
| **Wayfarer** | Jedno tlačítko na minimapě a jedno okno nastavení: značky party a raidu na nameplatech, ikony procků a časovače, rybaření jedním tlačítkem. |
| **Seekwell** | Hledání předmětů a mobů: co padá z tvého cíle, prohlížeč s hledáním a mapou zóny, seznam přání s upozorněními, učení z tvé vlastní kořisti. |
| **Seekwell_Locations** | Volitelná data pro Seekwell: původní spawny mobů z Classicu, aby měly piny na mapě i moby, které jsi nikdy neokradl. |
| **ForeverErrorLog** | Sbírá Lua chyby ze všech addonů do jednoho okna, které zkopíruješ do hlášení chyby. |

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

## Volitelné doplňky

- **Tnny's Mob Loot**: data o kořisti, která Seekwell čte. Bez něj Seekwell ukáže jen to, co jsi sám získal.
- **ForeverDungeonJournal**: dungeony, bossové a jejich kořist; Seekwell je ukazuje na záložce Dungeons.
- **forever-db** ([repozitář](https://github.com/foreverfraddons/forever-db)): velká databáze Forever npc, předmětů a poloh, kterou Seekwell umí použít. Jak ji nainstalovat, je v README Seekwellu.
- **CzechForever**: české uživatelské rozhraní a písma s českými písmeny. Addony se po jeho načtení (nebo na českém klientu) přepnou do češtiny.

## Paměť a výkon

Data forever-db jsou velká: načtené tabulky zabírají zhruba 60 až 100 MB paměti, takže na slabším počítači je vypni příkazem `/sw fdb off`. `/sw perf` ukáže paměť a CPU po addonech.

## Nahlášení problému

- Ve hře: okno nastavení každého addonu má tlačítko **Report a problem**, které otevře text ke zkopírování (Ctrl+C) do issue. Obsahuje verze, jazyk a nastavení, žádné osobní údaje.
- Chyby: otevři `/felog` (ForeverErrorLog), klikni na **Copy for GitHub issue** a text vlož do hlášení.
- Pak založ nové issue na stránce [Issues](https://github.com/sirTurbisCZ/wow-forever-addons/issues) a popiš, co jsi dělal a co jsi viděl.

## Časté otázky

**Klávesa pro tašky nic nedělá, nebo otevírá tašky Blizzardu.** Pravděpodobně je aktivní jiný addon na tašky (například BagShelves nebo CombinedBags); vypni ho. `/bb bagkey` ukáže, jestli je klávesa BetterBackpacku. Když ses přihlásil v boji dřív, než se taška postavila, **B** otevře tašku Blizzardu, dokud neuděláš `/reload` mimo boj.

**Nainstaloval jsem addon a nic se neděje.** Nový addon potřebuje úplný restart hry, ne `/reload`. Zkontroluj taky, že se složka jmenuje přesně jako addon, soubor `.toc` je v ní a addon je zapnutý na výběru postavy.

**Česká písmena jsou čtverečky nebo chybí.** Výchozí písma hry nemusí mít česká písmena. Nainstaluj CzechForever, který má písma s českou diakritikou. Bez něj na nečeském klientu zůstanou addony v angličtině. Jazyk vynutíš příkazem `/bb lang`, `/pb lang`, `/wf lang`, `/sw lang` nebo `/felog lang` (`auto`, `en` nebo `cs`).

**Na nameplatech chybí značky (P / R).** V nastavení hry (Options > Nameplates) musí být zapnuté nameplaty přátelských hráčů a musíš být v partě nebo raidu. Nameplat poprvé spatřený v boji dostane značku až po boji.

**Plateband nezobrazuje ikony.** `/pb diagnose` s cílem na nameplatu ukáže `enabled=`. Pokud je tam false, uložilo se dřívější `/pb off`: napiš `/pb on`. Debuffy seslané NPC a moby se nikdy nezobrazují.

**Seekwell nezobrazuje žádnou kořist.** Bez Tnny's Mob Loot zná Seekwell jen to, co jsi sám získal, takže ho nainstaluj (řádek Seekwellu po přihlášení říká `Tinny data: yes` nebo no). Některá místa skrývají identitu jednotky před addony (takzvané „secret values“); tam se nedá nic dohledat. Hráči a mazlíčci dostanou krátkou zprávu místo seznamu.

**Klávesa Seekwellu nic nedělá.** Klikni na **Set key** na stránce Target v `/sw settings`, nebo ji nastav v Game Menu > Options > Key Bindings > AddOns > Seekwell.

**Seekwell zabírá hodně paměti.** To jsou data forever-db. Vypni je příkazem `/sw fdb off`.

**Předmět zmizel z kategorie nebo je v nesprávné.** Pravděpodobně jsi BetterBackpack naučil pravidlo přetažením na jinou hlavičku. `/bb assign <itemID> clear` ho zruší, nebo ho odstraň v Settings > Lane rules. Hromadný prodej prodává celou kategorii jen u Junk; ostatní kategorie přeskočí questové předměty a zelené a lepší vybavení.

**Chybí tlačítko na minimapě.** Použij reset příslušného addonu: `/wf minimap reset`, `/sw minimap reset`, nebo `/pb minimap` pro přepnutí tlačítka Plateband.
