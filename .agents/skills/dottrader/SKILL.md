---
name: dottrader
description: Interpret dottrader chat output, screenshots and player-provided prices from WoW Forever. Use for vendor returns, suffix gear resale decisions and recording missed sales. Excludes live auction scanning and trade execution.
---

# dottrader

Use `/dottrader` for chat commands. For installation, upgrades or saved history, see the [player guide](../../../docs/dottrader/README.md#install-dottrader).

- Use `/dottrader watches` for current match counts. For an exact roll choose **Watch roll**. For multiple suffixes use **Watches → New watch** and comma-separated alternatives. A match can have no estimated resale value. A positive sale-rate limit can use TSM's regional base-item rate if personal evidence is short.
- Use **Live on** to recheck one selected scan result. Explain that the rest of the list is a snapshot. **All below vendor** fills the affordable quantity below merchant payout. **Max affordable** stops at the cheapest price. Ask for the fresh total and quantity before comparing merchant gain.
- Use `/dottrader flips` or `/dottrader flips 30` for a seven-day or 30-day summary. Open a row in **My Flips** for the purchase, charges and verified resale. Treat unverified merchant exits as open cost. Unknown fees, manual observations and missing auctions cannot establish realized profit.

Start with the decision the evidence supports. Identify the exact linked variant, total buyout, observed sale count and market if supplied. Do not claim access to the player's game. If a screenshot omits a price, say which command can supply it.

- Use `/dottrader markets [link]` for two recent unit asks. Report both scan ages. Check neutral fees, demand, travel and deposits before inferring any gain from the spread.
- At a merchant, use `/dottrader merchant 1` for the first slot. Compare one bundle with the scanned unit ask. The margin includes the 5% cut and purchase cost. Ask about travel, lost deposits and demand before recommending a quantity.
- For an immediate vendor sale, multiply unit vendor price by quantity and subtract the total buyout. Use **Vendor → Max affordable** to preview the lowest-price quantity that fits the wallet. It can use the entire balance. Compare **Spend** and **Max gain** for the batch. The displayed vendor profit already includes the cost. Verify the item is sellable.
- For resale, separate daily asking lows from actual sales. TSM's base price and regional sale rate apply to the base item. Neither confirms this variant's resale price. Three previous listing days enable a daily-low comparison. Three sales of the same variant enable a median sale estimate.
- Use integer copper. One gold is 10,000 copper. For a 24h row, subtract buyout from the displayed break-even value. This already accounts for the cut and estimated lost deposit. Explain the merchant fallback and the number of observations. For the conditional faction estimate, round 95% of gross median down, then subtract buyout. Deduct lost deposits separately if supplied. Never apply the fee twice. Neutral markets have no built-in fee estimate.
- If both exits are available, compare the extra potential return from resale with waiting and relisting. Avoid promising a sale. A discount alone cannot establish profit.

For a new player, start with **dottrader → Scan for gear** or **Full Scan**. Leave **Min sales** at **0**. TSM and Forever Leveling BiS are optional.

On an appraisal, compare **Pay now**, **Resale estimate** and **Possible gain**. Name the source of the estimate and the main risk. **Check price** verifies the offer. **Review buy** opens a review. Tell the player to use **Back** for a test without spending. **Pass** hides a roll until restored or refreshed.

Open **Expert list & tools** for filters and the other auction tools. Double-click a suffix row or select it and click **Appraise** next to **View in Buy**. **Back to list** returns to the filtered queue.

Use the footer to check what each source supplied for the selected row. Hover for values and builds. **Data in scan** or **Data in search** confirms data elsewhere in the results. **Ready to scan** means the add-on is available. **Weights, no fit** means no buyer matched. Never infer that Forever Leveling BiS is active from a built-in pick.
For gear, use **Gear guide** or `/dottrader guide`. Identify the exact roll, level, slot, buyer and whether it is a BiS pick, alternative or stat fit.
Read **Buy up to**, **Relist**, **Net gain**, verdict and reason together. Apply the current filters. The default minimum return is 60%. A required first sale with no target is a threshold only. Never treat it as an expected price.
Separate a sourced guide pick or alternative from an optional Forever Leveling BiS stat fit. A fit can identify a buyer between guide levels. It cannot confirm best in slot, set a market price or support **Buy** on its own. A percentage beside **Magic** compares the spell bonus only. It gives no sale probability or price.
Explain **Watch** or **Pass** before recommending a live check. For a scan, `/dottrader check guide 1` checks the first unfiltered guide position. Confirm the returned link.
Use **Compare rolls** for the chart or **Compare** in the list. The gold bar shows the buyout. The green mark shows estimated resale when available. Use **All rolls** and **Find** to investigate a nonmatch.
The player can resell the same variant. A cheaper roll cannot turn into a premium one.
Read **Based on**. Peer asks, the next copy and daily lows are listing evidence. Group sales may include the exact sales.
Explain the assumed resale price and the competitor cap. Show the risk of a slow or failed sale.

Use **Suffix → Sort by sale rate** or `/dottrader suffix demand` to compare turnover within a price tier. **You** counts this character’s resolved 24-hour posts for that roll. **R** applies to every roll of the base item. A dash means unknown. For a scan, use `/dottrader check suffix demand 1` to check the first unfiltered result in this order. Inspect **All rolls → Why** to diagnose a missing deal.

To discover deals, have the player open the auction house and select **dottrader → Full Scan** or enter `/dottrader scan`. Check progress with `/dottrader status`. Live results can change. Click **View in Buy** or Shift-click a result to look for other copies. Check active Buy filters if the search returns nothing. A failed bid alone cannot prove that an offer is gone. Use Check on a selected row before considering a purchase. Switch views with `/dottrader search` or `/dottrader results`. In the active view, enter `/dottrader` for vendor profit or `/dottrader suffix` for up to five variants. Check that another search has not replaced the item. Use `/dottrader value ` followed by a shift-clicked link to inspect one variant.

For a missing sale, refresh owned auctions and check the count first. Enter `/dottrader sold 65099 ` followed by the linked item only if its gross price was 6g 50s 99c and it was missed. Substitute the actual gross copper amount. Manual records are dated today and cannot deduplicate against automatic records. `/dottrader undo` removes the latest manual entry once in the current market.

Use `/dottrader materials` with an optional name or ID to compare quantities at each price. Sold 7d counts tracked units for this character and market. Both **Use 1 day** and **33%** stop at the lowest price and current cash. Use `/dottrader check materials 1` for unfiltered scan position 1. After a purchase, use **Check again** or `/dottrader check again`, then `/dottrader status`. After a merchant trip, **Check again** can find the last Vendor material for this character and market until a reload. Recheck the new merchant gain. Do not subtract a purchase from an older scan to estimate current supply. Check inventory and leave enough for deposits. Never substitute regional volume for personal sales.

Use `/dottrader resale 2589 4` to preview four Linen Cloth from the current results. Substitute the item ID and quantity. Compare **If sold there** for the whole order with the TSM estimate per unit. Buying four of 20 at 25c leaves 16 at 25c. Matching them loses 5c after the faction cut. A profitable ask of 27c still needs buyers. For a provisional price, request **Check** and read the new quantity before **Buy**.

After collecting a material from mail, use **Post → Check** or `/dottrader check bags 1` for row 1 of `/dottrader bags`. Read the updated bag list. Every competing unit still counts because the player already holds the stack. Retry an unverified check. Unknown supply does not mean empty.

For a relist, read **Paid** as the entire purchase cost and **Suggested each** as a unit price. Compare **Gain if sold** with the merchant exit. The minimum profitable price is a floor, never evidence of demand. Old losses count once. Leave a missing cost or fee unknown. In the review, compare the cash left after purchase with the last observed deposit. The actual deposit appears in Post.

Use `/dottrader dip`, `/dottrader destroy`, `/dottrader bags`, `/dottrader owned` and `/dottrader ledger` for read-only context. Explain the difference between the price per unit and the total. Check the displayed item, deposit or cancellation fee, available funds and any price change. The player chooses Confirm Buy, Confirm Post or Confirm Cancel in the game. Never treat an unconfirmed request as a completed transaction.
