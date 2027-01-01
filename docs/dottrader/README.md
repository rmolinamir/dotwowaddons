# dottrader for WoW Forever

**dottrader works with the built-in auction house.** TSM, Forever Leveling BiS and chat commands are optional. Start with a scan and use **Back** to leave the purchase review without spending gold.

## Install dottrader

**Upgrading an existing installation?** [Keep your trading history](#keep-your-trading-history) before you start WoW with the new folder.

Download **tested-addons** from a successful [main build](https://github.com/rmolinamir/dotwowaddons/actions/workflows/curseforge.yml) and unpack it. If you [built locally](#development), use `dist/dottrader.zip`.

Extract `dottrader.zip` into your Forever client's `Interface/AddOns/` folder. Check for `Interface/AddOns/dottrader/dottrader.toc`. Enable **dottrader** on the character screen.

### Keep your trading history

If your previous folder was `Interface/AddOns/goldmaker/`, exit WoW before updating. Back up `WTF/Account/<account>/SavedVariables/` for each account that you use.

**Already have a `dottrader.lua` save?** Keep it. dottrader leaves the two histories separate. Move the old add-on folder outside `AddOns` before playing. Never overwrite the newer save with the older file.

If you have only `goldmaker.lua`, choose the steps that match your installation.

| Installed folders | How to transfer your history |
| --- | --- |
| Only `dottrader/` | With WoW closed, copy `goldmaker.lua` to `dottrader.lua` in the same saved data folder. Keep the original. Start WoW and enable dottrader. |
| Both `goldmaker/` and `dottrader/` | Enable both copies once. The old copy handles trading for that session. When dottrader reports that it will transfer your history, exit WoW normally. Check for `dottrader.lua`. Move `Interface/AddOns/goldmaker/` outside `AddOns` and restart WoW. |

Use the same character and realm to check **Watches** and **My Flips** before trading. Use `/dottrader` for chat commands. Existing `/goldmaker` macros still work.

## Try it without any price history

![dottrader tab beside Auctions in UIForever](uiforever-launcher.png)

![dottrader with no market history or optional add-ons in UIForever](uiforever-start.png)

1. Open the auction house and click **dottrader** beside **Auctions**.
2. Choose **Scan for gear**. If you already have a search open, click **Full Scan** at the top.
3. Keep the auction house open. After the server sends the snapshot, the first matching deal appears while the scan continues. More listings can change its estimate.
4. Read **Pay now**, **Resale estimate** and **Possible gain**. Check the source below the estimate. **Compare rolls** shows other suffixes on the same item. **Pass** hides this offer. **Restore passed** brings it back.
5. Click **Check price** to verify the listing. Once the price is confirmed, click **Review buy**. Check the auction ID, item and price. Click **Back** to leave without buying. Only **Confirm Buy** spends gold.

![A first-scan appraisal in UIForever using only other sellers’ prices](uiforever-first-scan.png)

### Why this tunic appeared

All four tunics cost 1g. Three other cloth items list Intellect for three times the usual price of their other rolls.
If this tunic also sells for 3g, the faction cut leaves 2g 85s. Subtract the 1g purchase to get **1g 85s of possible gain**.
The example has zero sales. The listed prices show what sellers want. A buyer may pay less, or the tunic may expire.

![Four tunic suffixes in the UIForever comparison. All have a 1g buyout.](uiforever-comparison.png)

The gold bar shows the buyout. The green mark shows estimated resale. A longer gap to the right means more room for profit before costs. Without an estimate, there is no mark. Click a roll to inspect it. **Back to deals** leaves the comparison.

Buy the desirable roll when it costs about the same as ordinary rolls. Resell that same item.
Buying *of the Whale* does not change it to *of Intellect*. Read [what the panel compares](#what-gets-compared) for the limits.
All screenshots in this guide use simulated data.

### Move between the list and an appraisal

Choose **Expert list & tools** to see all matches, change filters or use the other auction tools. In **Suffix**, **All rolls** also shows offers that miss your filters. **Find** accepts a name or item ID.

![Full list with Appraise beside the selected item and View in Buy](uiforever-suffix.png)

Double-click a suffix row, or select it and click **Appraise** next to **View in Buy**. **Back to list** returns to your search with its filters and sort order. A live update can move an offer to another page. Shift-click the name to search in Blizzard’s **Buy** tab.

![UIForever appraisal of a cloak with three confirmed sales and no guarantee of resale](uiforever-appraisal.png)

On the card, **Previous deal** and **Next deal** move through the current results. **Start here** shows the three starting choices. If the list is empty, try **Browse all rolls** or **Gear guide** to investigate why.

### Save a smart watch

1. Open an appraisal and click **Watch roll → Save watch**. This follows the exact base item and suffix. To change the price limit later, click **Edit watch**.
2. For a broader search, choose **Watches → New watch**. Give it a name. Try `Casters` with the text `Frozen Wrath, Shadow Wrath` and **Max gold** set to **2**. Leave the other limits at zero. This finds either suffix at up to 2g, even with no sales history.
3. Click **Save watch**. Click **Show matches** to see the combined queue. A roll that matches two rules appears once. Ordinary deal filters do not hide watch matches. The left column names the first matching rule.
4. Select a row, click **Appraise** and compare it with the other rolls. Use **Check price** before you buy. **Back to list → Exit watches** returns to ordinary results.

![UIForever editor for an exact wand with optional price, profit, sales and rate limits](uiforever-watch-rule.png)

Click the red button under **Match by** to cycle through the choices.

| Match by | What qualifies |
| --- | --- |
| Name / suffix | Any of the comma-separated parts of an item name, in the language of the item links. |
| Any gear | Suffix gear. Use this for rules that only need numeric limits. |
| Gear guide | Built-in picks, alternatives and calculated fits. Try `Frost Mage`, `Wand` or `L40`. |
| BiS picks | Named leveling or raid picks from the built-in guide. A calculated fit alone does not qualify. |
| Past wins | Exact rolls with at least one known profitable flip on this character in this market in the last 30 days. |
| Exact roll | The variant you saved from the appraisal. |

**Min profit** means estimated gain as a percentage of the buyout. **Min exact sales** counts recorded sales for the roll. **Min sale rate** uses your outcomes for this roll from 24-hour posts over the last 30 days. With fewer than five outcomes, it can use the optional TSM regional rate for the **base item**. A missing value cannot meet a positive limit. A match is a reason to look, even when a resale price is unknown.

![Watch manager in UIForever with one matching roll and sound off](uiforever-watches.png)

The number beside **Watches** updates as scan results appear. Turn **Sound on** for a short alert. A roll alerts at most once per scan, and simultaneous matches share a sound. **Pause**, **Resume**, **Edit** and **Remove → Confirm** take effect on the current results. These watches use the visible scan or last search. They cannot see listings that have never appeared in the results.

### Follow the selected result

After **Full Scan** starts returning results, click **Live off** to switch to **Live on**. Stop on one offer for about a second. dottrader checks just that selection in the appraisal, Suffix, Vendor, Materials or Dip Watch. It waits at least two seconds between automatic requests and about 15 seconds before checking an unchanged selection again. A valid gear quote, a pending transaction or a dialog pauses checks. Leaving the tab turns them off.

Use **Check** or **Check price** for an immediate request. The auction house can throttle or delay either kind of request. A complete search can remove a missing offer. A timeout cannot. The rest of the scan is still a snapshot. No live check opens a purchase review or buys anything.

### Find a buyer for a suffix

1. Open **dottrader → Full Scan**. The defaults are **0** minimum sales and **60%** minimum profit.
2. Select **Gear guide** to put the best supported purchases first. The regular Suffix list keeps its gain order. Use **Find** for a build such as `Frost Mage`, a slot such as `Chest`, a level such as `L50` or a tier such as `T1`.
3. Select a row. Read the verdict and reason under the item name. Hover over the item to see the full list of builds, sale history, deposit and remaining cash.
4. Click **Compare** to see every available roll of that item. **Back to list** returns to the guide. **Exit guide** restores your previous search.
5. Click **Check**. If the price still works, click **Buy** and read the review. Only **Confirm Buy** places the order. **Back** closes the review.

![UIForever guide with a profitable cloak, conditional leads, an unpriced tunic and a loss](uiforever-recommendations.png)

In this simulation, the **Ivycloth Cloak of Frozen Wrath** costs 1g. Three sales support a 3g relist. All five tracked 24-hour posts sold. After the cut, that leaves 2g 85s. At a 60% minimum return, **Buy up to** is **1g 78s 12c**. Paying 1g leaves **1g 85s** of estimated net gain.

Look below **Bought** and **Spent**. **TSM · Market + sale rate** means TSM supplied both values for the base cloak. **Forever Leveling BiS · Data in scan** means it supplied weights elsewhere in this scan. The Frost Mage pick for this cloak comes from the built-in guide. [Check the source labels](#check-which-add-ons-supplied-data) for any selected row.

**Buy up to** is the most you can pay under those assumptions. Your buy cap and cash after reserving a known deposit can lower it. Change the limits and click **Apply** to recalculate. **Relist** is the estimated sale price. **Net gain** already includes the cut and any modeled cost of an expiry.

| Verdict | What to do |
|---|---|
| **Buy** | Check this first. A guide buyer, exact sales, your 24-hour results, available cash and current supply support the trade. A sale is still uncertain. |
| **Check** | Read the reason. Supply can change during a scan. A conditional price or calculated fit needs more evidence. |
| **Watch** | Wait for stronger evidence or inspect a cheaper substitute. A high estimated return alone can be misleading. |
| **Pass** | Skip this price. Check your limits, cash, deposit and expired posts. |

**0 deals** can still leave useful guide matches. In the example below, the tunic costs 1g 27s 97c. A 60% return would require a sale of at least **2g 15s 54c** on the first post. Without a supported price, dottrader leaves **Buy up to**, **Relist** and **Net gain** blank.

Select **Appraise** on [the unpriced tunic in the guide](uiforever-gear-guide.png) to see how much you would need to sell it for.

![UIForever showing the sale required for a level 50 Frost Mage tunic with no estimate](uiforever-appraisal-unpriced.png)

#### Read the buyer evidence

**BiS pick** means a guide chose that exact roll for a slot and build. **Alt** means the guide listed another option. See the [gear sources](GEAR-SOURCES.md) for the builds and levels behind these recommendations. The guide level can exceed the level required to equip the item.

**Stat fit** means the attributes suit a build. The optional [Forever Leveling BiS add-on](https://github.com/thunder426/ForeverLevelingBiS-API) extends this to supported rolls at equip levels 1–60. It supplies stat weights. dottrader uses the actual linked stats and skips unsupported or incomplete results. A fit alone cannot earn **Buy**. Hover for other buyers when you see **+ more**.

![UIForever showing a simulated level 37 robe with a calculated Frost Mage fit](uiforever-gear-fit.png)

The wand below shows a 435% estimated return. Yet a buyer could get about 85% of its spell bonus from **of Magic** for 2g 78s. That alternative costs less than your 6g 50s 99c purchase. Check whether players still pay a premium for Shadow Wrath.

![UIForever showing the cheaper Magic wand beside the Shadow Wrath estimate](uiforever-gear-alternative.png)

### Check the vendor queue during a scan

Choose **Start here → Find vendor bargains** or **Expert list & tools → Vendor**. The list shows buyouts below the merchant price. It puts the largest gain you can afford first.
The tab counts let you spot a new deal without leaving **Suffix**. In this example, the boots cost 30s and sell to a merchant for 92s.
That leaves **62s**. The last listing has yet to load.

![A vendor bargain before the scan finishes in UIForever](uiforever-live-scan.png)

**Stop** discards unfinished scan results. A previous complete scan remains available. The server can still count the request toward its cooldown.
A confirmed purchase or a verified missing listing stays removed.
If you buy a material during your first scan and then stop, click **Check again** in **Materials**.
**Checked stock** shows only individual checks. These results clear when you close the auction house or complete a new scan.

### Start with one silver

Choose **Vendor → Full Scan**. If you already have scan results, just click **Vendor**.
You can start with no sales history or price add-ons.

![A one-silver Vendor comparison in UIForever](uiforever-vendor-budget.png)

In this example, a merchant pays 7c per stone and the auction house charges 5c.
The 2c gain looks small. You can afford 20 stones, so **Max gain** is **40c**.
The blade would earn 10c. The axe costs 1s 1c and stays below both because you have 1s.

1. Choose an offer. The selected material shows the price and profit for **one unit**. Read **Spend** and **Max gain** for the whole affordable quantity.
2. Click **Check** to refresh the stock. Enter a quantity or choose **Max affordable**. This can use all your cash. Choose fewer units to keep money for other deals.
3. Click **Buy**. Compare the quoted cost with **Vendor payout** and **Projected gain**. Click **Back** to practice without spending gold.
4. After **Confirm Buy** and a successful purchase, collect the items from your mailbox and sell them to a merchant. The projected gain becomes real only when you sell.

![A simulated order for 20 Rough Stone at 5c each](uiforever-vendor-quote.png)

A changed price or quantity resets your entry. A cash change updates the ranking and keeps a quantity you chose.
If the balance is unavailable, **Max affordable** is disabled. No shortcut submits a trade.

### Buy across several prices

In **Vendor**, select a stackable commodity. **Max affordable** uses just the cheapest price. **All below vendor** requests current stock for the item, or uses a complete check less than 15 seconds old. It fills in the affordable quantity across all prices strictly below what the merchant pays. It stops at your cash balance or 999,999 units. Reduce the quantity if you want to keep gold for other deals.

For example, a merchant pays **7c** for each stone. Two at 5c and three at 6c cost **28c** in total. Five sell for **35c**, leaving **7c**. The order skips the stones priced at 7c.

![UIForever confirmation for five stones at two prices with 7c projected gain](uiforever-vendor-depth.png)

Click **Buy** to request one quote. Check the quantity, price range, total, payout and projected gain. Sellers can change even when the total stays the same. dottrader rejects a changed total. If the check expires or stock is incomplete, run **All below vendor** again. Only **Confirm Buy** submits the order.

### Check again after a merchant trip

After buying a material in **Vendor**, collect your mail and sell the items to a merchant.
Return to the same auction house with the same character and open **dottrader → Vendor**.
During this session, **Check again** remembers the material even while **Full Scan** is on cooldown.
You can also use `/dottrader check again`. A UI reload clears the shortcut.

![UIForever after a merchant trip, before requesting stock](uiforever-vendor-reopen.png)

Click **Check again**. Wait for the item name and the new quantity.
In this example the seller now asks 6c and only 11 stones remain. The new order costs 66c and would earn 11c at a merchant.
Read the new terms before selecting **Max affordable**. Each purchase needs a new confirmation.

![UIForever after the fresh response with eleven stones at six copper](uiforever-vendor-return.png)

If Vendor stays empty, read the message beside **Check again**. The item can sell out or cost more than the merchant pays.
**Materials** also shows stock that has no merchant profit. A partial response needs another check.

## Check merchant resale

1. Run **Full Scan** at your faction auction house. Wait for the scan to finish.
2. Close the auction house and visit a merchant within an hour. Hover over an item for sale.
3. Compare the **ask each** with the price for the whole bundle. Check the age of the scan.
4. Decide whether the potential gain covers travel and failed listings. Buy manually if you choose to proceed.

For example, a merchant charges 50c for five units. The lowest scanned ask was 25c each.
If all five sell together for 125c, the estimate leaves 118c after the 5% cut.
Subtract the 50c purchase price for **68c potential gain**. An ask gives no evidence of demand.

The **Vendor** tab covers the opposite trip, buying at auction and selling to a merchant.
The tooltip uses the latest completed scan in this session. It stays blank for a neutral scan, missing prices,
sold out items, token costs and items that bind on pickup. A reload clears the scan. TSM is optional.

## Compare two auction houses

1. Run **Full Scan** at a faction auction house and wait for it to finish.
2. Visit a neutral auctioneer. Wait for the 15-minute scan cooldown and run **Full Scan** again. You can also visit the markets in reverse order.
3. Hover over a dottrader row. If both scans contain the same item variant, the tooltip shows both unit asks and their ages. Use `/dottrader markets [link]` for items outside the list.

Both scans must be less than an hour old in the same session. A stopped scan leaves the previous result in place.
Only the newest completed scan at each house counts. Missing or incomplete listings can hide a cheaper offer.
The comparison does not change buyouts, suggested listing prices or sale history.

For example, if cloth costs 25c at home and the lowest neutral ask is 80c, the gap is 55c per unit.
A buyer might never pay 80c. Check fees, travel time, stock and local demand before moving inventory.

## Buy a listing

From an appraisal, use **Check price → Review buy** and continue at step 3. From **Expert list & tools**, use the steps below.

1. Select a row. Use the mouse wheel over the list to move the selection. **Skip** hides an offer. Neither action spends money.
2. Click **Buy**. dottrader looks up a matching live listing or uses the recent **Check** result. For gear, check the item, auction ID, buyout and remaining gold. For materials, check the quantity, unit price and total. A quote can expire.
3. Click **Back** to leave without buying, or **Confirm Buy** to spend the displayed amount. The panel checks your funds again. A different gear listing at the same price cannot replace the reviewed auction ID.
4. Wait for the server. If the result is unclear, check the auction house and mailbox before trying again. dottrader never retries a purchase automatically.
5. After a failed gear purchase, dottrader can check the original listing again. A complete, matching search that proves the offer is gone removes it. Incomplete results, a timeout or insufficient funds leave the offer unverified. An equivalent listing needs a new review.

On **Suffix** and gear in **Dip Watch**, compare **Gain if sold** with **Vendor gain**.
In the simulation below, selling the boots to a merchant earns 62s. Selling them at the TSM base estimate earns 76s 40c after the cut.
The extra 14s 40c requires a buyer. One expired listing costs 13s 50c in this example.

![Reviewing a simulated gear purchase with two possible exits in UIForever](uiforever-buy-plan.png)

If an earlier 24-hour listing of that roll resolved, the review shows its deposit and any cash shortfall.
The actual deposit depends on the item in your bags. Keep enough cash to post it.

**Bought** and **Spent** count confirmed units and spending this session. The cash percentage compares the selected buyout to your available gold. For materials the row is priced per unit. Review the full quantity in the confirmation window.

## Choose a quantity in Materials

1. Click **Full Scan**, then open **Materials** as soon as results appear. You can use this tab without TSM. Type part of a name or the exact item ID to narrow the list. Clear the field to see all materials.
2. Select an item. **Unit** is the lowest scanned price per unit. **At low** is the number offered at that price across eligible stacks. The top panel shows up to three price levels. Each count applies to that price alone.
3. Check **Sold 7d**. This is the number of units dottrader confirmed sold from your posts on this character in this market during the previous seven complete UTC days. A dash means there is no usable evidence. The list puts your highest tracked volume first.
4. Click **Check** to request current stock for the selected item. A complete response updates Materials, Vendor and Dip Watch together. Wait for the item name and quantity. If the response is incomplete or the auction house is busy, check again.
5. Enter a quantity. **Use 1 day** rounds one seventh of tracked sales down. **33%** rounds 33% of the stock at the lowest price up to whole units. Both shortcuts stop at your cash and the first price level. Review the total and the units that would remain. Leave cash for deposits.
6. Read **If sold there**. This is the gain or loss for your whole order if you match the lowest remaining price and sell every unit. For a quick flip, skip a red result. **Min for profit** is the lowest unit price that would earn at least 1c on the order after the cut.
7. Click **Buy** for a live quote. Check the item, quantity and total. Choose **Back** or **Confirm Buy**. If stock changed, review the new numbers and quantity first. Higher levels are for comparison only.
8. After purchase, the old stock disappears. Use **Check again** under the last purchased item to find out what remains. This also works with an empty list. Recheck the selection before buying.

![Materials tab with a simulated Linen Cloth order](uiforever-materials.png)

In this simulated market, **33%** selects seven of 20 units at 25c. **Use 1 day** selects five because you sold 35 in seven days.
The next price depends on the quantity you buy.

| Buy at 25c | Spend | Stock left at the lowest price | If all your units sell there |
|---|---|---|---|
| 7 | 1s 75c | 13 at 25c | **Lose 9c**. You need 27c each to make a profit. |
| 20 | 5s | 20 at 31c | **Gain 89c** before lost deposits. You still need buyers for 20 units. |

![UIForever purchase review showing a projected 9c loss on seven Linen Cloth](uiforever-materials-review.png)

**Provisional** means the scan is still running, prices are missing, or the latest **Check** has yet to return complete results.
If a check times out, the previous numbers stay visible. Click **Check** again.
If you stop the scan before the quote arrives, the review can still show the purchase total. Ignore any earlier estimate and check the item again before reselling.
**At least** means more units could be below your profitable price. dottrader keeps only the three cheapest prices.
**No other ask seen** means you have no competing price to match. The minimum profitable price alone tells you nothing about demand.

In a second simulation, you buy five of 20 units and the next check finds only 12 left at 25c.
Other players can trade while you shop. dottrader waits for fresh stock instead of subtracting your order from the scan.

![Checking stock again after buying Linen Cloth in UIForever](uiforever-restock.png)

**TSM net each** assumes one unit sells at the base market value. The regional volume describes an average auction house. Neither figure predicts your sales. Read the [calculation and coverage limits](PRICING.md#commodity-depth-and-turnover).

## Watch prices

- **Dip Watch** compares scan lows with TSM’s base market estimate after a 5% cut. For gear, a cheaper copy of the exact roll limits the resale price. When a check changes the competition, read the revised estimate before clicking **Buy** again. **History** switches between the preceding UTC hour and the preceding 24 complete hours. Only matching deals from your scans contribute. A dash means there is no observation.
- **Disenchant** compares gear with TSM's average material value after the same cut. Verify your skill and the market for those materials. dottrader does not disenchant items.

These two lists need their respective TSM sources. A green profit estimate does not guarantee a buyer.

The boots below cost 30s. TSM’s base price is 1g 12s, but another copy costs 80s. Matching it would leave 76s after the cut, or **46s above cost** before lost deposits. A second pair at 30s would remove this deal.

![A competing pair of boots caps the resale estimate in UIForever](uiforever-dip.png)

For materials, **Gain at TSM price** applies to one unit. **If sold there** applies to your selected quantity at the lowest remaining price.
Here the TSM estimate is 45c each. Matching the 31c competition after buying 20 would earn 89c on the order. Change **Quantity** to compare before requesting a quote.

![Dip Watch in UIForever showing 20 units left at 31c and 89c of potential gain](uiforever-dip-resale.png)

## Review My Flips

Open **My Flips** below the appraisal or in **My sales**. Click **Last 7 days** to switch to 30 days. Click a row to see the paid amount, posting attempts and charges. **Update history** rereads the ledger. Refresh owned auctions to obtain new sale evidence.

![My Flips summary for a simulated sale in UIForever](uiforever-flips.png)

Buy through dottrader, collect the whole purchase and use **Post** for the matching bag item. A verified full sale of that tracked auction closes the flip. Its estimated net is the gross sale less the faction auction cut, purchase price, lost deposits and cancellation fees. The final successful deposit returns to you. Check your mail for actual payment.

In this example the wand sold for **3g**. After the cut, **2g 85s** remained. Subtract the purchase of **1g**, the lost **5s** deposit and **50c** cancellation fee. Estimated net was **1g 79s 50c**.

![My Flips detail with the original purchase, cancellation and repost in UIForever](uiforever-flip-detail.png)

- **Open cost** includes purchases of any age with no verified exit. It can include items you used or sold to a merchant. It is not a bag count.
- **Unresolved** covers partial lots and unknown fees or cuts. These cannot contribute to net. A missing auction or manual sale entry cannot close a flip.
- **Time to verified sale** ends when dottrader sees the completed sale. It can include time offline. **Best suffix** sums known results by the English suffix in the link.
- **My sales** is the price history. It can include sales with no known purchase price. **My Flips** tracks only matched purchases on this character in this market. The period filters purchases by purchase time and completed results by observed sale time.

## Post and cancel

1. Collect the item from your mail and click **Post**. Select eligible gear or a commodity stack from your bags. Use **Refresh** after moving items. **From** cycles through the purchase sources and items without a matched cost.
2. For a material stack, click **Check**. dottrader requests the current supply for that item. This works during the full scan cooldown, including after a trip to the mailbox.
3. Choose a duration and whether to match the low or undercut it by one or two copper. Changing the duration keeps a typed price. Changing the undercut resets the price fields. For materials you post the selected stack at the entered unit price.
4. Click **Post** below the list. Verify the quantity, total, deposit and remaining funds. Click **Back** to leave without posting or **Confirm Post** to continue. Blizzard may require another confirmation. You lose the deposit if the listing expires or you cancel it.
5. To remove a listing, open **Cancel**, select an owned buyout and click **Cancel** below the list. Check the auction ID, fee and deposit risk before clicking **Confirm Cancel**.

![Simulated bag listings with the original purchase plan and a minimum profitable price](uiforever-plan.png)

**Buy plan** uses the price you reviewed for this roll. The last line shows its source and age.
After 24 hours it stays visible for comparison. dottrader needs another price source or a price you enter.
A recent exact sale median takes priority. A cheaper scanned copy can lower the suggestion.

**Paid** covers the whole lot. **Min for profit each** includes the auction cut, lost deposits and known cancellation fees.
A red **Gain if sold** warns you about a loss at the suggested price.
Edit the unit price on the left. Check the result for your edited price in the confirmation.

![UIForever posting confirmation with deposit, estimated gain and vendor payout](uiforever-post-plan.png)

dottrader matches whole lots by character, market, variant and quantity in purchase order.
It excludes matching items already visible in your bags at purchase. Identical new copies can still be ambiguous.
A dash means a value is unknown. After a partial stack sale, the original cost cannot safely transfer to the rest.
Check **My sales** for known sales and tracked charges.

### Check a material after collecting the mail

In this UIForever example you paid **1s 25c for five Linen Cloth**. The check finds 12 units at 25c.
Those 12 belong to other sellers. Your five are already in your bags.
Matching the low would lose **7c** after the cut. At 27c each you would make a profit, but all 12 cheaper units are still competing with you.

![Post shows 12 units below the profitable price after the mailbox trip in UIForever](uiforever-bag-stock.png)

- **Checked stock** means a complete check supplied the suggested price. Another player can still change the market.
- **No competing stock seen** means a complete check found no eligible offers. **Check current stock** means supply is unknown.
- **Provisional stock** or **Unverified stock** means the numbers need another check. **At least** marks a lower bound because dottrader only keeps three price levels.
- The suggestion updates during a scan. A price you type stays in the fields for that stack. If a new price arrives just before you click **Post**, review the update and click **Post** again.

The review uses the price in the fields. Here, click **Back** to avoid listing at a loss.

![UIForever review showing five Linen Cloth at a 7c loss before the player backs out](uiforever-bag-review.png)

### Reviewing one item

Select a row and click **View in Buy**, or **Shift-click** the row or the selected item’s name.
dottrader switches to Blizzard’s **Buy** tab and searches for the base item so you can compare its rolls.
If the server is busy, the name stays in the search box. Click Blizzard’s **Search** when it is ready.
If you see no results, check the category, level and quality filters. dottrader leaves your Buy filters in place.

Close chat and finish editing or reviewing a trade before searching. With chat open, Shift-click inserts a link.
A Shift-click from your bags can also open Buy when Blizzard forwards the item name. Stack splitting takes priority.

Return to **dottrader** to continue the scan. To review an individual search, open the item’s auctions on **Buy**, then choose **Last search** in dottrader.
Leaving the tab closes an unconfirmed review. It does not reverse a purchase you already confirmed.

![Simulated scan comparing the boots and a wand](uiforever-vendor.png)

Verify the current price and merchant value before committing to a buyout.

Other auction add-ons can change the tab order. If an add-on hides Blizzard’s auction window, look for **Open dottrader** at the top center of your screen. The button opens a movable panel. If the window lacks tab support, look for the button in its title bar. You can also use `/dottrader ui` to toggle the panel.

## What gets compared?

**Suffix** compares the lowest single-item buyout for each exact roll. Select a row and read the price source beside the buyout before you rely on the estimated gain.

| Based on | What you can conclude |
|---|---|
| Median sale | At least three sales of this exact variant support a median. A 24h estimate also considers expirations. |
| Group sales | Recorded sales of the same suffix and gear type suggest a premium relative to a TSM base price. |
| Prior low | The price comes from daily listing lows on at least three earlier days. |
| Peer asks | Other items of this gear type show how sellers price the suffix relative to their own ordinary rolls. |
| Next ask | Another copy limits the estimate. One expensive competing listing can give a misleading result. |
| No target | dottrader lacks a comparison. Use **Compare** or **Shift-click** to investigate. |

A cheaper competing copy caps the proposed resale price. If two copies cost the same, buying one leaves a competitor at your cost.
A sale at that price loses the auction cut. dottrader hides that deal by default.

**Sales** counts exact recorded sales. **Group sales** includes those exact sales with a recorded gear type.
Never add those counts together. Hover the item for sample sizes, available prior prices and the TSM base value.
The [decision model](DEAL-MODEL.md) explains how the video and player reports informed these rules.

A scan requests a snapshot of the whole auction house. dottrader evaluates single gear buyouts and eligible commodities with an exact unit price. It skips bids and listings marked as yours. Missing data can leave gaps. A snapshot can go stale. **Refresh** restores skipped rows without requesting new prices. **Last search** switches to the most recent individual search, which can change when you click **Check** or use another add-on. **Scan results** brings back the queue.

dottrader waits 15 minutes between accepted scan requests. Other add-ons may also use the game's cooldown. Closing the auction house clears the queue but keeps historical observations. You can still review individual gear searches during cooldown.

[See the wand comparison in the full list.](uiforever-suffix.png)

UIForever screenshot with sample listings and sales. The prices are illustrative.

## Which roll sells more often?

In **Suffix**, choose **Sort by sale rate**. Compare rows with the same kind of price evidence.
In this example, the Eagle wand moves ahead of the Shadow Wrath wand even though it offers less gold.

![Simulated wand deals sorted by sale rate with the Eagle first](uiforever-sale-rate.png)

- **You 4/5** means four sales and one expiry for this exact roll. dottrader needs at least five resolved 24-hour posts by this character in this market in the last 30 days.
- **R 42%** is TSM’s regional rate for the base wand. Every roll of that wand shares it. You can use dottrader without TSM.
- **—** means there is no usable rate. **You 0/5** means five observed expirations. dottrader puts that roll after the unknowns.

Choose **Sort by gain** to return to the original order. Sorting leaves prices, profit and filters unchanged.
To see why a roll missed a filter, click **All rolls** and read the first failed rule in red under **Why**.
**No target** means there is too little price evidence. **No gain** means the estimate leaves no profit.

## Read the 24-hour estimate

When a Suffix row shows **24h**, check the observed sales fraction and **Break-even** amount. Above that buyout the model expects a loss. It assumes one 24-hour listing followed by a merchant sale if the listing expires. The displayed deposit comes from your last observed result. The [pricing example](PRICING.md#one-24-hour-post) shows the math.

![A simulated 24-hour estimate in UIForever](uiforever-exit.png)

You need three sales of the variant and five confirmed sales or expirations from your own 24-hour dottrader posts. With fewer resolved posts, the displayed gain assumes a buyer and excludes lost deposits. The add-on cannot recover expired auctions it never observed.

## Review a suffix deal

1. Run **Full Scan** or open the individual auctions for a piece of gear in your usual auction window.
2. Open **Expert list & tools**. Choose **Vendor** for positive merchant returns, or **Suffix** to compare the cheapest eligible listing of each stat variant. Select a row for details. Hover over it to inspect the item.
3. In **Suffix**, set buy and resale caps in gold, silver and copper (all zero removes a cap), minimum return and minimum sale count. Choose **Apply**. Gold marks identify matches. The initial 60% return filter applies after the cut. **Min sales** counts exact sales only. Set it to **3** to require an exact sale median. **All rolls** includes nonmatches below the deals. Individual searches show every eligible roll.
4. **Skip** hides a row until the next refresh. **Refresh** reads the results currently in memory. It does not request new prices. Confirm the item and current price in your auction tool because background searches can change the displayed results.
5. **My sales** shows gross sales from the last 30 days. If a completed sale is missing, select the exact variant in **Suffix**, click **Record sale**, enter the gross amount and save. Use **Undo manual sale** on the latest manual entry to correct a mistake. Older records without links display a variant key.

Check live auction updates, controller navigation and placement alongside your other auction add-ons in the game.

If upgrading from the AHSniper prototype, disable it before enabling dottrader. The old `/ahsniper` command remains an alias. This package starts a separate `dottraderDB` and leaves old saved data untouched.

## Choose your data sources

Start with dottrader alone. Add a price source if you already have history or want more context. Full Scan, Suffix, Vendor, the built-in guide and Check work without any other add-on.

- [TSM AuctionDB](https://support.tradeskillmaster.com/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean) is TradeSkillMaster’s pricing system. dottrader asks TSM for the base item's market value, regional sale rate, regional daily volume for materials and Destroy value. Those fields appear only when available.
- [Auction House DataBase (AHDB)](https://github.com/mooreatv/AuctionDB) is MooreaTV’s separate add-on. Its folder is named AuctionDB. dottrader can read matching suffix listings from its scan history. Installing TSM alone does not supply these scans.
- [Forever Leveling BiS](https://github.com/thunder426/ForeverLevelingBiS-API) adds calculated fits. Enable it alongside dottrader and run a fresh search or scan. dottrader ignores personal weights. See [supported builds and equipment](GEAR-DEMAND.md#coverage-and-sources).

### Check which add-ons supplied data

Select a row and hover over **TSM** or **Forever Leveling BiS** at the bottom of the dottrader tab. Green text names the data for that row. Hover to see the numbers or matching builds. Changing filters uses the same results. After you update either add-on or its data, run a fresh search or scan.

| What you see | What it means |
|---|---|
| **Market price** or **Regional sale rate** | TSM supplied that value for the base item. Every suffix shares it. |
| **Stat fit** | dottrader matched the linked stats to a build using weights from Forever Leveling BiS. |
| **Weights, no fit** | The add-on supplied weights. No eligible build matched this roll. |
| **Data in scan** or **Data in search** | The source returned data in this set of results. There is no value for the current selection. This can also happen when filters hide all rows. |
| **Ready to scan** | dottrader can reach the add-on. There is no lookup result yet. |
| **No data** | The lookup returned no usable values. Hover for the next step. |
| **Unavailable** | dottrader cannot reach the add-on. If you want its data, check that it is enabled and up to date. |
| **Not used here** | This view does not need that source. |

## Start collecting history

1. [Install and enable dottrader](#install-dottrader).
2. Enable whichever optional sources you use. You can skip this step.
3. Open the auction house and search for individual pieces of gear. dottrader saves observations automatically. Run `/dottrader suffix` to review all loaded results from the active view. Another add-on can change that search. Always check the link and current cost.
4. Open your own auctions to let the client refresh sold rows. Use `/dottrader value` followed by a shift-clicked item link to check the count before adding a missed sale.

## Optional chat commands

Use these when following outside instructions. The examples below show chat output from simulated auctions. Line breaks make the results easier to read.

### Check a vendor sale

Enter `/dottrader` after selecting one gear item. Here the cap costs 18s 50c and vendors for 21s. That leaves 2s 50c. Confirm the vendor will take it and the live price still matches.

```text
dottrader: [Cap of the Monkey] x1 | Buyout 0g 18s 50c | Vendor profit 0g 2s 50c
```

### Compare suffixes

Enter `/dottrader suffix`. A suffix is the part of the name that identifies a stat variation, such as “of Shadow Wrath.” This first search found a wand for 7g. There is no matching sales history or other price evidence in this example.

```text
dottrader: 1 variant recorded, showing up to 5.
[Lunar Wand of Shadow Wrath] / 0 sales / 0 prior ask days
/ Watch  •  No resale estimate
/ Needs a sale of 11g 78s 95c for 60% return on the first post.
/ buyout 7g 0s 0c
/ need 3 sales for a sale median. Use Full Scan for listing comparisons.
```

After three matching sales the same command can show an estimate. The median sale is 12g. The assumed 5% cut leaves 11g 40s. Subtracting the 7g buyout leaves 4g 40s before any lost deposits. You still need a buyer.

```text
dottrader: 1 variant recorded, showing up to 5.
[Lunar Wand of Shadow Wrath] / 3 sales / 0 prior ask days
/ Check  •  Provisional estimate
/ Buy up to 7g 12s 50c at 60% return   •   Relist 12g 0s 0c
/ buyout 7g 0s 0c / median sold 12g 0s 0c / if sold after 5% +4g 40s 0c
```

### Record a missed sale

Type `/dottrader value`, add a space, then Shift-click the actual item link. Press Enter. If the count is missing a completed sale, use the sold command below. The brackets stand for the clickable link.

| Command | What it does |
|---|---|
| `/dottrader materials` or `/dottrader materials linen` | Show up to five matching materials with quantities at each price, tracked sales, regional daily volume and a one-day quantity. You can also use an item ID. |
| `/dottrader resale 2589 4` | Preview four Linen Cloth from the current results. Replace 2589 with the item ID and 4 with the quantity. This command never requests a purchase. |
| `/dottrader dip` or `/dottrader destroy` | Show up to five TSM-based estimates from the current scan. |
| `/dottrader markets [link]` | Shift-click the item to compare faction and neutral asks. |
| `/dottrader merchant 1` | Check the first item at an open merchant. Use the position in the full stock list, starting at 1. |
| `/dottrader bags` or `/dottrader owned` | Review up to five bag items or loaded active buyouts. |
| `/dottrader check bags 1` | Check the material in the first row of `/dottrader bags`. Use the current row number. Read `/dottrader status`, then run `/dottrader bags` again. |
| `/dottrader ledger` | Show session spending, tracked posting totals, lost deposits, confirmed cancellation fees and partial returns. |
| `/dottrader watches` | List saved watches and match counts for current results. |
| `/dottrader flips` or `/dottrader flips 30` | Show seven or 30 days of confirmed sales, estimated net, open cost and unresolved results. |
| `/dottrader scan` | Request one full scan at the auction house. |
| `/dottrader check materials 1` | Request current supply for the first material in scan order. Run `/dottrader status` to check the result. |
| `/dottrader check again` | Recheck the last material bought on this visit. A Vendor material also works on a return trip in this session. |
| `/dottrader check suffix 1` | Check the first ranked suffix result. Use `vendor` for vendor results. Positions use the unfiltered scan order. Read the returned link, then run `/dottrader status`. |
| `/dottrader status` or `/dottrader stop` | Show progress or cancel local work. |
| `/dottrader search` or `/dottrader results` | Switch to the last individual search or the active scan results. |
| `/dottrader ui` | Toggle the panel, including away from the auction house. |
| `/dottrader` | Show the best affordable Vendor order, including quantity, total spend and projected merchant gain. |
| `/dottrader suffix demand` | Show up to five variants in sale-rate order. |
| `/dottrader guide` | Show the first five guide matches with verdicts, price limits and buyers. Uses the applied limits and ignores Find and Skip. |
| `/dottrader check guide 1` | Check the first match in the unfiltered scan guide. Check the returned link because live positions can change. |
| `/dottrader check suffix demand 1` | Check number 1 in the unfiltered sale-rate order of the scan. Check the link again if the scan is still running. |
| `/dottrader suffix` | Shows up to five variants, with the cheapest eligible listing per variant. Profitable sale-backed rows come first, then other estimates. A lone competing ask ranks last among positive margins. |
| `/dottrader value [link]` | Checks one linked variant without running a search. |
| `/dottrader sold 65099 [link]` | Records one sale at a **gross** price of 6g 50s 99c today. Replace the number with the actual price in copper and shift-click the item. |
| `/dottrader undo` | Removes the latest manual sale in this market once. |

Only add sales the automatic collector missed. Manual entries have no auction ID for deduplication. Enter neutral sales while at the neutral auction house. Outside the auction house, commands use your faction.

## How to read a result

After three prior days with listings, the command shows the median of daily lows. A listing at 50% of that median is worth investigating. It may still take weeks to sell. After three sales of the exact variant, the command estimates gross resale from their median. Neutral markets omit this margin.

The [pricing notes](PRICING.md) cover data sources and limits. Chat commands never submit trades. No command, timer or mouse wheel can confirm a purchase.

## Ask an assistant

Use the [project skill](../../.agents/skills/dottrader/SKILL.md) with a screenshot or pasted chat output. For example, “Use $dottrader to compare the vendor return with resale. I already lost 30s in deposits.” The skill cannot see your game directly.

## Saved data

The character ledger stores up to 50 watches per market, the last 500 closed or unresolved returns, and up to 24 posting events per lot. Older records can lack a purchase time. Live checks and stock depth reset when you leave. Keep a backup before changing builds.

WoW saves `dottraderDB` in `WTF/Account/<account>/SavedVariables/dottrader.lua`. To roll back, exit WoW, keep a copy of your latest save and restore the previous install folder and its matching save from your backup. Keep only that version enabled. Restoring a backup cannot undo trades.

## Development

After [workspace setup](../../CONTRIBUTING.md#set-up-the-workspace), run `make build ADDON=dottrader` from the repository root. Use `make test ADDON=dottrader` for Lua and `make functional ADDON=dottrader` for browser tests.

To try the panel without a WoW login, run `pnpm --filter dottrader dev` on a graphical desktop with internet access. Chromium opens [UIForever](https://uiforever.com/app?flavor=forever) with simulated auctions, sales and trades. Close Chromium to exit. Run the command again to load changes. Append `--smoke` to check for a sample listing and exit automatically.

After [installing the API references](../../CONTRIBUTING.md#editor-and-api-references), check the client and auction declarations before adding a call.

```sh
node .claude/skills/wow-client-targets/scripts/targets.mjs forever
node .claude/skills/wow-api-index/scripts/query.mjs forever ItemSearchResultInfo --compact
```

See the [video workflow comparison](TRADER-WORKFLOWS.md), [deal model](DEAL-MODEL.md), [requirements and test matrix](IMPLEMENTATION-MATRIX.md), [feature research](OPPORTUNITIES.md) and [architecture decisions](../adr/README.md).

## Design preview

The [original design study](preview.html) and [its screenshot](preview.png) preserve the early experiments with thresholds, deposits and bag sales. The current flow is shown in the [UIForever screenshots](#move-between-the-list-and-an-appraisal). Use `pnpm dev` to try the actual panel with simulated listings.

### Design references for future revisions

Review the mockup alongside [Auctioneer Salary’s ForeverSniper walkthrough](https://youtu.be/HNIcYHuO3I0?t=572). Check item names against the stills because automatic captions can contain errors. Local copies of the transcript and stills live in `docs/dottrader/reference/` and stay out of Git. Maintain the vanilla auction window appearance with bronze trim, dark recessed lists, red beveled buttons, yellow labels and denomination icons.

- At [1:25](https://youtu.be/HNIcYHuO3I0?t=85) the creator earns four copper selling four items to a merchant. The Vendor fixture uses illustrative items totaling the same 98c cost and 102c return.
- [4:28](https://youtu.be/HNIcYHuO3I0?t=268) shows how a suffix premium can vary by armor type. The creator labels those prices outdated.
- [4:48](https://youtu.be/HNIcYHuO3I0?t=288), [4:56](https://youtu.be/HNIcYHuO3I0?t=296) and [9:38](https://youtu.be/HNIcYHuO3I0?t=578) inform the mixed-item queue, thresholds, selected deal, price check and skip action. Try the cape to reveal a competing listing. Keep the player in control of buying.
- At 4:55–5:29 the creator cannot afford deposits. [5:24](https://youtu.be/HNIcYHuO3I0?t=324) and [9:54](https://youtu.be/HNIcYHuO3I0?t=594) inform In bags. Try Low funds, then change the duration. Deposit scaling is illustrative. Verify in the client before implementation.
- At [7:20](https://youtu.be/HNIcYHuO3I0?t=440) the wand receipt of 34g 81s 10c already includes the deduction. Subtract the 6g 50s 99c purchase once. That leaves 28g 30s 11c before lost deposits.
- At 9:46 the creator describes learning premiums from actual sales. Preserve the distinction between observed asking prices and paid prices. The prototype uses example sales and dottrader's median estimate. The creator's exact multiplier model is unknown.

The preview uses simulated listings, deposit estimates and inventory. No chat input is needed in the preview.
