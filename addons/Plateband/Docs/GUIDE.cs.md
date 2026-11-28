# Průvodce Plateband

Návod krok za krokem pro hráče. Úplný přehled (všechny klíče nastavení, pravidla, tabulka potíží) je v [README.md](README.md). Anglická verze: [GUIDE.md](GUIDE.md).

## Co to je

Plateband vykreslí nad jméno na nameplatech jednu přehlednou řadu efektů, na kterých záleží (tvé debuffy, debuffy jiných hráčů, HoTy a štíty party, buffy nepřátel, které můžeš rozptýlit nebo ukrást). Vlastní seznamy buffů a crowd-controlu od Blizzardu se skryjí, aby se nezdvojovaly.

Neobléká nameplaty, nebarví lišty zdraví, nehýbe jménem, nemá okno tašek ani party a nepoužívá combat log. Debuffy seslané NPC/moby se nezobrazují.

## Prvních pět minut

1. Zkontroluj instalaci: složka musí být přesně `World of Warcraft/_forever_/Interface/AddOns/Plateband/` a Plateband musí být zapnutý při výběru postavy. NOVÁ instalace chce úplný restart hry (`/reload` nestačí).
2. Po přihlášení uvidíš v chatu `[Plateband] v0.9.0 · /pb`. Zcela nová instalace napíše i „First time with Plateband? Settings: the minimap button or /pb." (v češtině „Poprvé s Plateband? Nastavení: tlačítko u minimapy nebo /pb.").
3. Okno nastavení otevřeš příkazem `/pb` nebo levým klikem na tlačítko u minimapy.
4. Hned stojí za pohled: **Přátelské nameplaty**, **Řada buffů nepřátel** a **Max. ikon v řadě**. Výchozí hodnoty vyhovují většině hráčů.
5. Ověření ve hře: zapni nameplaty, označ nepřítele a nasaď debuff. Nad jménem se objeví malá ikona s červeným okrajem.

## Postupy

### Chci vědět, co ukazuje řada nad jménem
1. Podívej se na nameplate s nějakým efektem: nad jménem je jedna řada malých ikon zarovnaná se lištou zdraví.
2. Červený okraj: debuff. Zelený: přínosný efekt na přátelské jednotce (HoT, štít, krátký buff). Zlatý: buff nepřítele, který můžeš rozptýlit nebo ukrást.
3. Nepřátelé: tvé debuffy, debuffy jiných hráčů a jejich mazlíčků a buffy k rozptýlení. Přátelé: každý debuff do 5 minut a přínosné efekty do 60 sekund. Jídlo, pití a dlouhé buffy se nepřidávají.

### Chci otevřít nastavení
1. Napiš `/pb` (nebo `/pb settings`), nebo klikni levým tlačítkem na tlačítko u minimapy. Tažením ho přesuneš.
2. Tlačítko chybí? `/pb minimap` ho zobrazí nebo skryje.

### Chci vypnout nebo zapnout řadu aur, nebo se vrátit k aurám od Blizzardu
1. Jen řada: `/pb merge off` (zůstanou jen aury nameplatů od Blizzardu), zpět `/pb merge on`.
2. Celý addon: odškrtni **Zapnout Plateband** nebo `/pb off` / `/pb on`. Ukládá se, po testování ho tedy zase zapni.
3. Nouzově: `/pb safe` vypne modul a vrátí seznamy od Blizzardu. `/pb on` ho obnoví.

### Chci zapnout nebo vypnout přátelské nameplaty
1. Otevři `/pb` a zaškrtni nebo odškrtni **Přátelské nameplaty**. Projeví se hned.
2. Vypnuto = řada je jen na nameplatech nepřátel.

### Chci zapnout nebo vypnout řadu buffů nepřátel
1. Zaškrtni nebo odškrtni **Řada buffů nepřátel (rozptýlit / ukrást)**.
2. Okno ukáže „Potřeba /reload". Napiš `/reload`, aby se změna projevila.

### Chci zapnout nebo vypnout tooltipy při najetí
1. Zaškrtni nebo odškrtni **Tooltipy při najetí**. Vypnuto = ikony ignorují myš.
2. Kliknutí vždy projde na nameplate, jednotku tedy označíš dál.
3. Změna v boji se projeví až po boji.

### Chci víc nebo míň ikon v řadě
1. Posuň posuvník **Max. ikon v řadě** (1 až 16, výchozí 12).
2. Napiš `/reload`: už postavené řady se nepřestavují. Nameplaty vytvořené po reloadu použijí novou hodnotu.

### Chci přečíst barvy okrajů
1. Otevři `/pb`. Pod volbami je náhled se třemi skutečnými barvami a řádkem textu ke každé: červená = debuff na jednotce, zelená = přínosný efekt na přátelské jednotce, zlatá = buff nepřítele k rozptýlení nebo ukradení.

### Chci vidět debuffy party a Weakened Soul v boji
1. Nech zapnuté **Přátelské nameplaty**. Řadu kreslí AuraContainer od Blizzardu, který v boji na přátelských jednotkách funguje (výchozí).
2. Ověř příkazem `/pb ac status`. Pokud klient kontejner nemá, použije se starší řada, která aury přátel v boji číst nemusí.
3. `/pb ac off` nepoužívej, pokud tě o to nikdo nepožádá: přepne na starší řadu.
4. Nezobrazí se: debuffy delší než 5 minut (třeba Resurrection Sickness).

### Nameplaty vypadají divně
1. `/pb safe` vrátí seznamy od Blizzardu. Zmizel problém? Pak je to řada Plateband.
2. `/pb reset` obnoví výchozí nastavení.
3. Jiný addon na nameplaty (Plater, Platynator, SKTools a podobné) může bojovat o stejné aury. Vypni jeho zobrazení aur nebo celý addon. Řadu aur na nameplatu vlastní Plateband.
4. `/pb tree` vypíše, který rámec kreslí kterou ikonu nameplatu cíle.

### Chci změnit jazyk
1. `/pb lang cs`, `/pb lang en` nebo `/pb lang auto`, případně tlačítko **Jazyk** (Auto, English, Čeština).
2. Auto = česky s českým klientem nebo při načteném CzechForever, jinak anglicky.

### Chci vše obnovit do výchozího stavu
1. V okně klikni na **Obnovit výchozí**; text se na 3 sekundy změní na „Opravdu obnovit?"; klikni znovu. Nebo `/pb reset`.

### Chci nahlásit problém
1. Označ problémový nameplate. Spusť `/pb tree` a `/pb diagnose` a řádky z chatu zkopíruj.
2. Otevři `/pb`, klikni na **Nahlásit problém**, v okénku stiskni Ctrl+C a vlož do nového issue: https://github.com/sirTurbisCZ/wow-forever-addons/issues

## Nastavení vysvětleno

| Volba | Co dělá | Výchozí | /reload |
|-------|---------|---------|---------|
| Zapnout Plateband | Řada aur zap/vyp (jako `/pb on`/`/pb off`) | zapnuto | ne |
| Přátelské nameplaty | Řada i na nameplatech přátel a party | zapnuto | ne |
| Řada buffů nepřátel (rozptýlit / ukrást) | Buffy nepřátel se zlatým okrajem | zapnuto | ano |
| Tooltipy při najetí | Tooltip kouzla při najetí; vypnuto = ikony ignorují myš | zapnuto | ne (v boji: po boji) |
| Max. ikon v řadě | 1 až 16 | 12 | ano |
| Jazyk | Auto / English / Čeština | Auto | ne |

Patička ukazuje verzi, **Obnovit výchozí** a **Nahlásit problém**.

## Příkazy

| Příkaz | Co dělá |
|--------|---------|
| `/pb`, `/pb settings` | Otevře okno nastavení |
| `/pb help` | Nápověda a stav |
| `/pb minimap` | Zobrazí nebo skryje tlačítko u minimapy |
| `/pb on` / `/pb off` | Zapne nebo vypne (ukládá se) |
| `/pb merge on` / `/pb merge off` | Řada aur zap/vyp |
| `/pb safe` | Vypne a vrátí seznamy od Blizzardu |
| `/pb reset` | Výchozí nastavení |
| `/pb lang auto` / `en` / `cs` | Jazyk rozhraní |
| `/pb size <12-32>` | Doporučená velikost ikon (obvykle se řídí ikonami Blizzardu) |
| `/pb ac on` / `off` / `status` | Řada AuraContainer (výchozí zapnuto) |
| `/pb diagnose`, `/pb tree`, `/pb dump`, `/pb selftest` | Diagnostika pro hlášení chyb |
| `/pb watch on` / `off`, `/pb dev on` / `off` | Diagnostika, výchozí vypnuto |

Alias: `/plateband`.

## Když něco nefunguje

- Je Plateband zapnutý při výběru postavy a složka se jmenuje přesně `Plateband`?
- Restartovala se hra po NOVÉ instalaci? Po aktualizaci stačí `/reload`.
- Nic se nezobrazuje: `/pb diagnose` má říct `enabled=true`; jinak `/pb on` (dřívější `/pb off` se ukládá).
- Chybí debuff: debuffy seslané NPC se nezobrazují nikdy.
- Divné nameplaty: `/pb safe`, pak zkontroluj jiné addony na nameplaty (viz výše). S Forever Error Log vypíše Lua chyby `/felog list`.
- Verze: řádek po přihlášení, patička okna nebo `/pb help`.
- Hlášení: tlačítko **Nahlásit problém**, text vlož do https://github.com/sirTurbisCZ/wow-forever-addons/issues a popiš, co jsi viděl.

## Omezení a dobré vědět

- Boj: řada přes AuraContainer je ověřená ve hře na nameplatech nepřátel i přátel v boji. Starší řada (`/pb ac off`) má v boji na přátelských jednotkách omezení.
- Konflikty s Plater, Platynator nebo SKTools nejsou testované; rada vypnout jejich zobrazení aur je obecná.
- Buffy nepřátel a počet ikon chtějí `/reload`, protože se rámce nameplatů recyklují.
- Příkazy, `/pb tree`, `/pb dump` a text hlášení zůstávají i v češtině anglicky.
