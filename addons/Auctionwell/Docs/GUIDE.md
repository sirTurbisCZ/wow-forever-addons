# Auctionwell guide

Settings: the minimap button or `/aw`. The trading window opens at the auction house (`/aw show`).

## What should I do with this item?
Hover a green, blue or epic weapon or armor. Three lines answer:
- **Average from disenchanting:** what disenchanting brings on average. Below, every material with its quantity, chance and the average value when it drops.
- **Auction** and **Vendor:** what posting it is worth (after the cut and the risk of losing the deposit) and what a vendor pays.
- **Best:** Vendor, Auction or Disenchant. Auction or disenchant must beat the vendor and the other one by 15 % and 10 silver; if both beat the vendor and are close, it says either. Disenchant is only recommended to an enchanter, the auction house never for a soulbound piece.

Below the advice every material is listed with its icon, chance and quantity. A `?` means a price is missing or older than 7 days: search the item or the named material at the auction house (or run **Full scan** for the materials) and hover again. The disenchant table is a Classic one, not verified on Forever. Switch the lines off in settings (**Sell or disenchant advice**).

## Searching
Pick a category or type a name and press Enter. **Filter** limits level and quality. Click a column header to sort, use the wheel or the scroll bar. The star at the end of a row adds or removes a favourite; the star button at the top shows them. **Full scan** saves the prices of all stackable goods (about once in 15 minutes; it can take minutes).

## Buying
- **Commodities:** click one, set the quantity, **Buy** asks the price, **Confirm** pays. A higher price than shown buys nothing.
- **Equipment and other single items:** click the item, pick an auction on the right, click **Buy for …** and then **Confirm**. Only the buyout; no bidding.
- **Trading limit** (in settings, per character): the most that may be invested in goods bought here.

## Prices
100 % is the average of the last 14 days (needs prices from 3 days). Green: at or under your buying limit; white: up to 100 %; red: above. The arrow follows the last 3 price changes (a grey dash: no change in three looks). The item view has a chart with one bar per price change in the last 3 days. Equipment variants ("of the Bear") are kept apart by name.

## Shopping and sniper
Switch the sniper on in the **Shopping** tab. It keeps searching favourites and cheap goods and only alerts. A deal is under your buying limit **and** seems to sell; the client reports no sales, so that is an estimate. The button of a deal buys every cheap unit the money and the limit allow (optional cap in settings). **The action key** (set in settings) does the same: one press asks the price, one confirms; the bar above the window shows what comes next, right-click skips.

## Selling
1. Bought goods arrive by mail; a chat line says when they are ready. **Shopping > Show: to sell** lists them.
2. **Sell** tab: choose the price (undercut by 1, match, average, floor) or type it, then **Post**. The floor is what you paid plus lost deposits, after the auction house cut; the addon does not post below it. A large verdict says when selling is a loss or a vendor pays more.
3. **Auctions** tab: **Check prices**, **Cancel** what is worth it. A cancel or expiry loses the deposit and raises the floor.
4. Sales are booked when your auction list shows them, or from the sale mail (open it before taking the money). **My trades** shows holdings and the result. If a sale was missed: `/aw forget <item link>`.

## Limits
- The cut is 5 % (15 % at a neutral auction house) until it is learned from sale mails.
- Open expired and cancelled mails normally; the addon reads their subjects.

## Reporting a problem
`/aw selftest`. Diagnostics: `/aw probe api` (no auction actions).
