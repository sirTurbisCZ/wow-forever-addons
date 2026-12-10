# Auctionwell – návod

Nastavení: tlačítko u minimapy nebo `/aw`. Obchodní okno se otevře u aukce (`/aw show`).

## Co s tímhle předmětem?
Najeď na zelenou, modrou nebo epickou zbraň či armor. Odpoví tři řádky:
- **Průměr z rozčarování:** kolik rozčarování vynese v průměru. Dole je každý materiál s množstvím, šancí a průměrnou hodnotou, když padne.
- **Aukce** a **Obchodník:** kolik vynese vystavení (po provizi a s rizikem ztráty zálohy) a kolik dá obchodník.
- **Nejlepší:** Obchodník, Aukce, nebo Rozčarovat. Aukce nebo rozčarování musí porazit obchodníka i druhou možnost o 15 % a 10 stříbrných; když obě porazí obchodníka a jsou si blízko, řekne, že je to nastejno. Rozčarování doporučí jen enchanterovi, aukci nikdy u svázaného kusu.

Pod doporučením jsou vypsané všechny materiály s ikonkou, šancí a množstvím. `?` znamená, že cena chybí nebo je starší než 7 dní: vyhledej na aukci ten předmět nebo vypsaný materiál (materiály doplní i **Celý sken**) a najeď znovu. Tabulka rozčarování je z Classicu a na Forever není ověřená. Řádky vypneš v nastavení (**Rada: prodat, nebo rozčarovat**).

## Hledání
Vyber kategorii nebo napiš název a stiskni Enter. **Filtr** omezí úroveň a kvalitu. Klik na záhlaví řadí, posouvá kolečko nebo posuvník. Hvězdička na konci řádku přidá nebo odebere oblíbené; tlačítko s hvězdou nahoře je ukáže. **Celý sken** uloží ceny všeho skládatelného zboží (zhruba jednou za 15 minut, může trvat minuty).

## Nákup
- **Suroviny:** klikni, nastav počet, **Koupit** zjistí cenu, **Potvrdit** zaplatí. Vyšší cena než zobrazená nic nekoupí.
- **Vybavení a jiné jednotlivé věci:** klikni na předmět, vpravo vyber aukci, **Koupit za …** a potom **Potvrdit**. Jen okamžitá cena, bez příhozů.
- **Limit obchodování** (v nastavení, pro postavu): nejvíc, co smí být vloženo ve zboží koupeném tady.

## Ceny
100 % je průměr za 14 dní (potřebuje ceny ze 3 dnů). Zelená: na nákupní mezi nebo pod ní; bílá: do 100 %; červená: nad ním. Šipka sleduje poslední 3 změny ceny (šedá čárka: tři pohledy beze změny). V detailu je graf, jeden sloupek za změnu ceny za 3 dny. Varianty vybavení („of the Bear“) se vedou zvlášť podle názvu.

## Nákupní seznam a sniper
Sniper zapneš na záložce **Nákupní seznam**. Prohledává oblíbené a levné zboží a jen upozorňuje. Nabídka je pod tvou nákupní mezí **a** zdá se, že se prodává; hra prodeje nehlásí, takže je to odhad. Tlačítko u nabídky koupí všechny levné kusy, na které stačí peníze a limit (volitelný strop v nastavení). **Klávesa akce** (nastavíš v nastavení) dělá totéž: jeden stisk zjistí cenu, druhý potvrdí; lišta nad oknem ukazuje, co přijde, pravý klik přeskočí.

## Prodej
1. Koupené zboží přijde poštou; v chatu se objeví, že je připravené. **Nákupní seznam > Zobrazit: k prodeji** ho vypíše.
2. Záložka **Prodat**: vyber cenu (podrazit o 1, stejná, průměr, dno) nebo ji napiš a klikni **Vystavit**. Dno je to, co jsi zaplatil(a), plus propadlé zálohy, po provizi; pod dno addon nevystaví. Velký verdikt řekne, když by prodej byl ztrátový nebo dá obchodník víc.
3. Záložka **Aukce**: **Zkontrolovat ceny**, **Zrušit** to, co se vyplatí. Zrušení nebo propadnutí znamená ztrátu zálohy a vyšší dno.
4. Prodej se zapíše, jakmile ho ukáže seznam tvých aukcí, nebo z mailu o prodeji (otevři ho dřív, než vybereš peníze). **Moje obchody** ukazují zboží a výsledek. Když prodej unikl: `/aw forget <odkaz>`.

## Omezení
- Provize je 5 % (u neutrální aukce 15 %), dokud se nenaučí z mailů o prodeji.
- Maily o propadlých a zrušených aukcích vyřizuj normálně, addon čte jejich předmět.

## Hlášení problému
`/aw selftest`. Diagnostika: `/aw probe api` (žádné aukční akce).
