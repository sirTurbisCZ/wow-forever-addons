# Auctionwell – specifikace (stav 1.1.0)

Klient: WoW Forever, `## Interface: 16001`, Lua 5.1. Ovládání pro hráče popisuje [GUIDE.cs.md](GUIDE.cs.md).

## Zásady
- Nic se nekupuje, nevystavuje ani neruší bez kliknutí nebo stisku klávesy; jeden stisk je nejvýš jedna chráněná akce.
- Sniper jen hledá a upozorňuje, ve výchozím stavu je vypnutý.
- Jména prodejců se neukládají, pošta se nevybírá.

## Chráněná volání
`StartCommoditiesPurchase`, `ConfirmCommoditiesPurchase`, `PlaceBid`, `PostCommodity`, `PostItem`, jejich potvrzení a `CancelAuction` se volají přímo v kliknutí: bez `pcall` na samotné funkci, bez `hooksecurefunc` a bez překreslení před voláním. S nimi v cestě hra nákup zablokovala.

## Chování klienta, na kterém addon stojí
- `AUCTION_CANCELED` nenese číslo aukce: zrušení se pozná z nově načteného seznamu vlastních aukcí.
- Po vystavení může první seznam vlastních aukcí být ještě starý.
- `GetOwnedAuctionInfo`: u suroviny je `buyoutAmount` cena za kus.
- `COMMODITY_PRICE_UPDATED(unit, total)`: `unit` je průměr na kus zaokrouhlený dolů.

## Pravidla výpočtů
- **Klíče:** surovina `c:<id>`, vybavení `i:<id>[:koncovka názvu]`. Každý kus vybavení v taškách je samostatný řádek.
- **Tržní cena:** vážený medián nejlevnějších 15 % kusů (aspoň 10), bez nabídek pod polovinou mediánu.
- **Průměr (100 %):** 14 dní, odlehlé dny pryč, novější váží víc; od 3 dnů dat.
- **Nákupní mez:** nejvýš `buy.pct` (80 %) průměru a vždy aspoň 5% zisk po provizi a záloze.
- **Cenové dno:** po provizi pokryje nákupní cenu a propadlé zálohy; nikdy pod prodej obchodníkovi.
- **Prodejnost:** odhad z kusů poblíž tržní ceny, které mezi pohledy zmizely, a z vlastních prodejů.
- **Provize:** 5 %, neutrální aukce 15 %, dokud se nenaučí ze dvou shodných faktur.

## Rada: prodat obchodníkovi, na aukci, nebo rozčarovat (#122)
Jen tooltip (GameTooltip a ItemRefTooltip přes `TooltipDataProcessor`), jen zbraně a armor zelené až epické, které pokrývá tabulka. Nic se neprovádí, do uložených dat se nic nezapisuje.

- **Tabulka** (`Data/Disenchant.lua`): vlastní, z veřejných Classic faktů (<https://warcraft.wiki.gg/wiki/Disenchanting_tables>), podle kvality, armor/zbraň a item level. **Na Forever neověřená**; některé addony například hlásí u zelených zbraní 21–30 Greater Magic Essence. Mimo pásma, košile, tabard, taška a munice: nic.
- **Cena materiálu:** vlastní průměr, jinak poslední cena; jinak `AuxForeverAPI.GetUsualPrice`. Starší než 7 dní (nebo bez údaje o stáří) neplatí.
- **D** (rozčarovat) = součet šance × střední množství × cena, po provizi. Chybí-li cena materiálu se šancí aspoň 20 %, je D neznámé a materiály se vypíšou; vzácnější materiál bez ceny se počítá jako 0.
- **A** (aukce) = s × cena × (1 − provize) − (1 − s) × záloha. Jen nesvázaný kus s vlastní čerstvou cenou; s = 1 (prodejnost aspoň 1 za den), 0,6 (nižší), 0,4 (neznámá nebo nula); záloha je odhad 15 % ceny obchodníka.
- **V** = cena obchodníka.
- **Doporučení:** aukce nebo rozčarování jen s náskokem aspoň 15 % a 10 stříbrných před obchodníkem i druhou možností, jinak obchodník. Když obě takto porazí obchodníka a navzájem jsou blízko: „aukce nebo rozčarovat“. Chybí-li cena potřebná k porovnání, doporučení není a řekne se proč.
- **Kdo rozčarovává:** `IsSpellKnown(13262)`, `C_SpellBook.IsSpellKnown`, nebo profese 333. Jinak je D jen informace.
- **Svázaný:** `bindType` při sebrání / úkolový, nebo text v tooltipu (Soulbound, Binds when picked up, …).

## Data
- `AuctionwellDB`: nastavení, ceny podle realmu a frakce (nebo neutrální aukce), oblíbené, krátká diagnostika.
- `AuctionwellCharDB`: zásoby a jejich cena, účetní kniha, vystavené aukce, rozjetý nákup, limit.

## Moduly
`AH/` volání aukce, `Data/` výpočty a ukládání (čistá logika je v `Market`, `Trend`, `Series`, `Liquidity`, `Queue`), `UI/` okno a záložky, `Action/` klávesa.

## Co není
Příhozy; vybavení v celém skenu a sniperu; fronta klávesy pro vystavení a rušení.

## Méně ověřené
Neutrální aukce (čísla map a provize jsou předpoklad), zápis prodeje z pošty, nákup nabídky ze sniperu (potřebuje ceny ze 3 dnů). Tabulka rozčarování, rozpoznání enchantera a svázaného kusu na Forever, odhad zálohy.
