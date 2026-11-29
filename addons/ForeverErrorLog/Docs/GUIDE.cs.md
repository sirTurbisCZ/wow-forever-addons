# Forever Error Log - průvodce pro hráče

Stručně a prakticky. Úplný popis je v [README.md](README.md). Anglická verze: [GUIDE.md](GUIDE.md).

## Co to je

Forever Error Log (FElog) zachytává Lua chyby všech tvých addonů a ukládá je do okna, ze kterého jde kopírovat, takže je můžeš poslat autorovi addonu a nemusíš bojovat s oknem chyb od Blizzardu. **Neopravuje** chyby, nic sám nikam neposílá a neumí zapisovat soubory (klient nemá přístup k souborům).

## Prvních pět minut

1. Na výběru postavy otevři seznam addonů a zkontroluj, že je **ForeverErrorLog** zapnutý. Čerstvě nainstalovaný addon vyžaduje plný restart hry, `/reload` nestačí.
2. Přihlas se. V chatu čekej řádek `[ForeverErrorLog] v0.5.0 · /felog`. Pokud končí `zachytávání VYPNUTO (/felog on)`, zachytávání je vypnuté: napiš `/felog on`.
3. Po úplně nové instalaci se jednou objeví i `Poprvé s ForeverErrorLog? /felog otevře okno s chybami.`
4. Napiš `/felog`. Otevře se okno s chybami (prázdné je dobře: `Žádné uložené chyby.`). Samostatné okno nastavení neexistuje; volby jsou příkazy (viz Nastavení vysvětleno).
5. Výchozí hodnoty nech: okno chyb od Blizzardu je vypnuté, chyby se sbírají potichu a tlačítko na minimapě bliká při nové chybě.

## Postupy

### Chci vědět, co to zaznamenává a proč

Zaznamenává Lua chyby všech addonů (zprávu, zásobník volání, jméno addonu, kolikrát se opakovala) a volitelně blokované akce addonů. Hodí se, když něco nefunguje, addon se chová divně, nebo se autor zeptá, jestli ti chodí nějaké chyby.

### Chci otevřít okno s chybami

1. Napiš `/felog` (otevře i zavře okno; fungují i `/ferrors` a `/forevererrors`), nebo klikni levým tlačítkem na tlačítko na minimapě.
2. Okno i tlačítko přesuneš tažením. Esc okno zavře.
3. Pravý klik na tlačítko jen vypíše nápovědu do chatu.
4. Bez tlačítka? ForeverErrorLog je i v seznamu doplňků u tlačítka doplňků na minimapě a v Možnosti > AddOns > Forever Error Log je tlačítko **Otevřít nastavení**; obojí otevře stejné okno.

### Chci přečíst chybu

Chyby jsou seřazené od nejnovější, 20 na stranu; strany přepínají tlačítka `<` a `>`. Každá vypadá takto: `1. [JménoAddonu] ×3 zpráva`: číslo, addon, počet opakování (jen když je víc než jedno), zpráva a pod ní zásobník. Stejné chyby se počítají, neopakují. Nahoře je hlavička hlášení a řádek „Zobrazení: ... - chyb: N - strana X/Y".

### Chci zkopírovat celé hlášení a poslat ho

1. `/felog`, klikni do textu, stiskni Ctrl+A a pak Ctrl+C.
2. Vlož do zprávy nebo nového issue. Hlavička už obsahuje odkaz na issues, verzi FElog, build klienta, jazyk klienta a verze načtených Forever addonů.

### Chci hotový text pro GitHub issue

1. V seznamu klikni do chyby, kterou chceš (jinak se vezme první chyba na straně).
2. Klikni na **Copy for GitHub issue** (tlačítko zůstává anglicky).
3. V malém okně stiskni Ctrl+C. Esc ho zavře.
4. Před zveřejněním zkontroluj text, jestli neobsahuje jména postav, guildy a realmu (připomíná to i okénko a text samotný: „Check for character, guild and realm names before posting publicly“). Otevři nové issue na odkazu Issues a vlož. První řádek je `Title: <addon>: <první řádek chyby>`; použij ho jako název issue.

### Chci pochopit řádek „Blizzard combat restriction“
1. Některé chyby dostanou v okně i v textu „Copy for GitHub issue“ jeden řádek navíc: `Bojové omezení od Blizzardu v <addon>; nahlas to autorovi toho addonu` (v anglickém textu issue: `Blizzard combat restriction in <addon>; report it to that addon's author`).
2. Objeví se, když chyba zmiňuje tajné hodnoty (secret values), taint, nebo blokovanou či zakázanou akci (`ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN`). Znamená to, že hra sama odmítla něco, o co se ten addon pokusil, obvykle v boji.
3. Je to jen poznámka: FElog žádný addon nikdy nevypíná. Chybu nahlas autorovi addonu uvedeného v řádku, i se zkopírovaným textem.

### Chci zkontrolovat, že zachytávání chyb funguje (selftest)
1. Napiš `/felog selftest`.
2. FElog pošle jednu záměrnou chybu skutečným handlerem a ověří, že se uloží pod addon ForeverErrorLog a že handler, který byl aktivní před ním, ji dál dostane. Za ten handler zastoupí zkušební náhrada, takže se neobjeví okno chyb. Zkušební chyba se pak zase odstraní; tvůj seznam zůstane, jak byl.
3. Ověří také, že jsou zaregistrované události blokovaných akcí, že `debugstack` vrací zásobník a že text issue u obří chyby zůstane do 60000 znaků.
4. Výsledek je po jednom řádku PASS, FAIL nebo SKIP a souhrn (anglicky). Všechno PASS = zachytávání funguje. FAIL vlož do issue.

### Chci vidět chyby jen jednoho addonu

Klikni na tlačítko **Filtr** (dole v okně). Každý klik přepíná mezi „Všechny addony" a addony, které mají chyby v zobrazeném seznamu. Seznam i kopírovaný text se řídí filtrem.

### Chci vidět tuto relaci nebo předchozí

Klikni na **Tato relace** nebo **Předchozí**. Nový seznam začíná při každém přihlášení a `/reload`; předchozí se uchová (archivuje se posledních 8, **Předchozí** ukazuje nejnovější). V chatu `/felog list` ukáže posledních 15 chyb této relace a `/felog archive` shrne starší.

### Chci chyby smazat

1. Klikni na **Smazat**. Na **Tato relace** se smaže hned (seznam se předtím archivuje, takže ho najdeš pod **Předchozí**).
2. Na **Předchozí** se tlačítko změní na **Opravdu?**; do 3 sekund klikni znovu pro potvrzení. Tohle je nevratné.
3. V chatu `/felog clear` dělá totéž co Smazat na aktuální relaci.

### Chci zachytávání vypnout nebo zapnout

1. `/felog off` zachytávání zastaví; chyby pak jdou jen do výchozího handleru.
2. `/felog on` ho zase spustí.
3. Stav poznáš z řádku po přihlášení: `zachytávání VYPNUTO (/felog on)` znamená vypnuto.

### Chci zpět okno chyb od Blizzardu

`/felog ui on` ho zobrazí, `/felog ui off` skryje. Volba se uloží i přes `/reload` a nové přihlášení. Samotné `/felog ui` vypíše aktuální hodnotu. Zachytávání běží v obou případech.

### Chci vidět blokované akce addonů (taint)

`/felog taint on` (výchozí) zaznamená, když hra addonu zablokovala nebo zakázala nějakou akci. V seznamu jsou jako `[blocked] <addon> tried <function>` (nebo `[forbidden] ...`). Znamená to, že se addon pokusil o chráněnou akci, obvykle v boji nebo z „znečištěného" kódu; je to nápověda pro autora, ne vždy viditelný problém. `/felog taint off` záznam vypne.

### Chci, aby tlačítko na minimapě přestalo blikat

Při nové chybě a zavřeném okně se na asi 2 sekundy rozsvítí. `/felog blink off` to vypne, `/felog blink on` zapne. `/felog minimap` skryje nebo zobrazí samotné tlačítko.

### Chci změnit jazyk

Klikni na **Jazyk** dole v okně nebo napiš `/felog lang auto`, `/felog lang en` nebo `/felog lang cs`. Auto použije češtinu s českým klientem nebo při načteném addonu CzechForever. Chybové zprávy, zásobníky a hlavička hlášení zůstávají vždy anglicky.

### Chci poznat, jestli chyba patří Forever addonu, a nahlásit ji

1. Podívej se na jméno addonu v hranatých závorkách: `ForeverErrorLog`, `BetterBackpack`, `Plateband`, `Wayfarer`, `Seekwell`, `Seekwell_Locations` jsou addony z monorepa.
2. Použij **Copy for GitHub issue** a vlož do nového issue na https://github.com/sirTurbisCZ/wow-forever-addons/issues.
3. Chyby jiných addonů nahlas autorovi daného addonu spolu se zkopírovaným hlášením.

Když to nejde: ověř, že chyba nastala až po přihlášení (seznam se při každém načtení maže) a že je zachytávání zapnuté.

## Nastavení vysvětleno

Okno nastavení není. Vše jsou příkazy a ukládá se (u všech se projeví hned, `/reload` není třeba).

| Nastavení | Výchozí | Co mění |
|---|---|---|
| Zachytávání (`/felog on` / `off`) | zapnuto | Zaznamenává chyby. Vypnuto je předává běžnému handleru. |
| Okno od Blizzardu (`/felog ui on` / `off`) | vypnuto | Zobrazí výchozí okno chyb. |
| Zachytávání taintu (`/felog taint on` / `off`) | zapnuto | Zaznamená blokované/zakázané akce addonů. |
| Blikání na minimapě (`/felog blink on` / `off`) | zapnuto | Tlačítko se rozsvítí při nové chybě. |
| Tlačítko na minimapě (`/felog minimap`) | zobrazeno | Skryje nebo zobrazí tlačítko. |
| Jazyk (`/felog lang auto` / `en` / `cs`) | auto | Jazyk okna, tooltipu a chatu. |

## Příkazy

| Příkaz | Co dělá |
|---|---|
| `/felog` | Otevře nebo zavře okno s chybami |
| `/felog help` | Nápověda a stav |
| `/felog list` | Posledních 15 chyb této relace (chat) |
| `/felog clear` | Vymaže seznam chyb (nejdřív ho archivuje) |
| `/felog on` / `off` | Zapne nebo vypne zachytávání |
| `/felog ui on` / `off` | Okno od Blizzardu |
| `/felog taint on` / `off` | Zachytávání taintu |
| `/felog blink on` / `off` | Blikání na minimapě |
| `/felog minimap` | Zobrazí nebo skryje tlačítko na minimapě |
| `/felog lang auto` / `en` / `cs` | Jazyk |
| `/felog reset` | Obnoví výchozí nastavení a vymaže záznam |

Diagnostika (hlavně pro autory): `/felog dump`, `/felog session`, `/felog archive [dump]`, `/felog dev on` / `off` (vývojářská telemetrie, výchozí vypnuto), `/felog selftest` (zkontroluje části v běžící hře a vypíše řádek PASS / FAIL / SKIP na každou; uložený seznam zůstane beze změny).

## Když něco nefunguje

- Je **ForeverErrorLog** zapnutý na výběru postavy? Po nové instalaci restartuj hru úplně; po aktualizaci stačí `/reload`.
- Složka se musí jmenovat přesně `ForeverErrorLog` a `.toc` být uvnitř.
- Nevidíš žádné chyby: zkontroluj v řádku po přihlášení `zachytávání VYPNUTO`, zadej `/felog on` a ověř, že jsi na **Tato relace**, ne na **Předchozí**, a že filtr je „Všechny addony".
- Jiný addon na chyby: je-li nainstalovaný **BugGrabber**, FElog ho poslouchá, místo aby nahrazoval handler chyb.
- Verze: je v řádku po přihlášení a v patičce okna.
- Nahlášení problému: patička okna ukazuje odkaz na issues; použij **Copy for GitHub issue** (nebo zkopíruj celé hlášení) a vlož na https://github.com/sirTurbisCZ/wow-forever-addons/issues. Tlačítko „Report a problem" addon nemá.
- Když se seznam nezapsal na disk, jednou `/reload` nebo se odhlas; soubor je `WTF/Account/<Účet>/SavedVariables/ForeverErrorLog.lua`.

## Omezení a co je dobré vědět

- Vidí jen chyby, které projdou Lua handlerem chyb; nevidí pády hry ani chyby před svým načtením.
- Zprávy a zásobníky jsou omezené na 1500 znaků; velmi dlouhá strana se ořízne řádkem `... (strana zkrácena, použij další stranu)`. Uchovává se jen posledních 8 dřívějších seznamů.
- Pro tento průvodce nebylo ve hře ověřeno: přesný vzhled okna a záře na minimapě; text byl ověřen proti kódu.
- Nic nikam neodesílá.
- Řádky o taintu a „bojovém omezení“ vycházejí z vlastních událostí hry; co znamenají pro konkrétní addon, posoudí jeho autor.
- Pro tento průvodce neověřeno ve hře: že každý druh chyby se do seznamu dostane (například chyby před načtením FElog se nezachytí).

## Řešení potíží

- **Seznam je prázdný:** řádek po přihlášení nesmí říkat `zachytávání VYPNUTO`; `/felog on`. Jsi na **Tato relace** a filtr je „Všechny addony“? Seznam začíná znovu při každém přihlášení a `/reload`.
- **Chybí tlačítko na minimapě:** `/felog minimap`, nebo seznam doplňků u tlačítka doplňků na minimapě, či Možnosti > AddOns > Forever Error Log > **Otevřít nastavení**.
- **Okno chyb od Blizzardu se vrátilo nebo chybí:** `/felog ui on` / `off`.
- **Chyba zmiňuje bojové omezení od Blizzardu:** nahlas ji autorovi addonu uvedeného v řádku.
- **Nejsi si jistý, že to funguje:** `/felog selftest`.
- **Zveřejnění chyby:** použij **Copy for GitHub issue** a text nejdřív zkontroluj, jestli neobsahuje jména postav, guildy a realmu.

<!-- screenshot: okno s chybami s jednou chybou, vidět Filtr a Copy for GitHub issue -->
