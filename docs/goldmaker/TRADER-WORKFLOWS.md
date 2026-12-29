# What the trader needs at each step

The [challenge](https://youtu.be/HNIcYHuO3I0?t=81) starts with a player who has 1s and no sales history.
The job changes as the player accumulates stock. First find something that pays immediately.
Then find an underpriced roll, protect enough cash to list it and decide whether to try again if it expires.
A high return on paper helps only if the player can complete the trade.

This is a comparison with the [auction tab build](https://github.com/rmolinamir/dotwowaddons/pull/22).
The video shows an interface and selected trades. It does not reveal every formula or data source.
The [test matrix](IMPLEMENTATION-MATRIX.md) tracks what later builds actually support.

## What the video shows

| Scene | Visible controls or behavior | Goldmaker at the time of review |
|---|---|---|
| [1:24 · Vendor](https://youtu.be/HNIcYHuO3I0?t=84) | Full market ladder followed by a continuing search. Start, stop, pause and clear. Unit cost, vendor price, gain, maximum price, minimum vendor and disenchant gain. Session count and margin. Verified quantity, total, Buy and Cancel. | Partial. Live rows, Stop, Check, merchant gain and a separate review work. No continuous search, unit filters or confirmed merchant receipts. |
| [1:48 · Rough Stone](https://youtu.be/HNIcYHuO3I0?t=108) | Three watch slots. Link or ID, maximum price, need, crafting or resale, history, View in Buy, percentage rounded up, batch total, price levels, regional average, next wall of stock and units left. Stock age, search budget, focused slot, stop and bait controls. | Partial. Materials shows low levels, search and local turnover. Dip Watch uses TSM. Buying part of the stock invalidates the old quote. There is no targeted check for the remaining supply. |
| [2:12 · Linen Bag](https://youtu.be/HNIcYHuO3I0?t=132) | The player buys cloth, makes bolts and bags and sells to a merchant. This is a strategy in the narration. | No recipe calculation. [Batch model](OPPORTUNITIES.md#first-experiment-for-the-next-batch) includes other reagents and rising input prices. |
| [3:07 · Light Feather](https://youtu.be/HNIcYHuO3I0?t=187) | Eligible stock, budget limit, maximum payable price, cash outlay, remaining competition, prices by volume. The player later reports slow sales behind a large queue. | Partial. One quoted level per purchase and a one-day shortcut. A regional estimate can exceed the cheapest remaining ask. No mixed-price purchase. |
| [4:28 · Chart](https://youtu.be/HNIcYHuO3I0?t=268) and [9:46 · Explanation](https://youtu.be/HNIcYHuO3I0?t=586) | Premiums vary by item group and stats. The author describes learning from paid prices and warns that the chart is dated. | The [deal model](DEAL-MODEL.md) separates peer asks, group sales, exact sales and other rolls of this item. The original training data and formula are unknown. |
| [4:48 · Suffix](https://youtu.be/HNIcYHuO3I0?t=288) and [9:38 · Suffix](https://youtu.be/HNIcYHuO3I0?t=578) | Buy and post caps, minimum profit, minimum sales, price after cut, ROI, sold/listed counts, own stock or time seen, gear capital and session totals. Two queues, red failed values, estimate markers, Check, Skip and per-row Buy. A cheaper copy stops a deal. | Partial. Both caps start off. **Min sales** starts at 0 to support a first visit. The video explicitly labels 3 as its default. **Min profit** starts at 60%. The video shows 60 entered, but does not establish a default. All rolls includes rejected rows. Sales and listed counts measure different things. |
| [4:56 · Boots](https://youtu.be/HNIcYHuO3I0?t=296) and [5:24 · Leggings](https://youtu.be/HNIcYHuO3I0?t=324) | A purchase can leave too little cash for a deposit. The player holds inventory to avoid tying up the rest. | The purchase review shows remaining cash. The exact deposit needs a bag item. There is no reserve or direct comparison with the merchant exit. |
| [9:48 · Post](https://youtu.be/HNIcYHuO3I0?t=588) and [9:54 · Next post](https://youtu.be/HNIcYHuO3I0?t=594) | Bag count, selection, queued count, source filters, quantity, cost, post price and reason, deposit, ROI, Skip, Rescan and progress. Gear and Dip durations, separate price window, minimum gear price and an option to shorten when undercutting. Sold after cut and listed totals. | Partial. Bag refresh, source, 2/8/24-hour durations, copper undercut, price edit, deposit and review work. A copper adjustment differs from shortening the duration. No multi-select queue. The Cancel button alone does not establish its rules. |
| [9:38 · Surrounding window](https://youtu.be/HNIcYHuO3I0?t=578) | Bottom tab beside Blizzard and TSM, top toolbar, narrow left rail, selected offer above lists. Side list for live deals, disenchant opportunities and possible dips. | Native tab, shared tab support, one toolbar, eight rows, scan counters and separate views. No extra side window. Goldmaker adds tooltips, Shift-click and a movable fallback. |

Keep trade submission on the visible confirmation button. The wheel moves selection. No automatic purchases, bait posts or unobserved sales.
The challenge progress graphic and the creator’s earnings are video context. Neither is a target for the add-on.

## Which gaps can cost gold?

In the [discussion](https://www.reddit.com/r/woweconomy/comments/1ytgr82/flipping_1s_to_1000g_in_one_week/), the poster describes selling an unsold green to a merchant at a loss after a week.
A different commenter raises pre-raid timing. These reports suggest a risk. Neither gives the probability of selling a specific item.

~~~mermaid
flowchart LR
    Lead[Provisional deal] --> Check[Check price and competition]
    Check -->|Changed| Decide[Reconsider or skip]
    Check -->|Same terms| Review[Review cost and cash left]
    Review -->|Player confirms| Wait[Wait for purchase evidence]
    Wait -->|Confirmed| Lot[Keep cost and resale plan]
    Lot --> Mail[Collect from mail]
    Mail --> Bag[Match bag item]
    Bag --> Merchant[Compare merchant exit]
    Bag --> Post[Review price and deposit]
    Post -->|Player confirms| Listed[Track listing ID]
    Listed -->|Sold| Receipt[Record sale once]
    Listed -->|Expired or canceled| Loss[Carry lost charges]
    Loss --> Bag
~~~

### 1. Check the same exit everywhere

Two copies cost 1g each. A TSM base value of 5g suggests a 3g 75s gain. Buying one still leaves a 1g competitor.
Matching that price loses 5s after the faction cut. **Suffix** and **Dip Watch** must agree on the competing price.
Recheck before opening a review and again before submitting. A new cheaper copy invalidates the review.
Only resale depends on a competing copy. The merchant payout and disenchant estimate have different inputs.

### 2. Keep the purchase plan and account for losses

- Carry the reviewed price, evidence, observation time and total paid on a confirmed purchase. Keep the character, market, variant, quantity and origin. Show the plan’s age and let new competition lower it. A plan is never a sale.
- Match whole lots by quantity and variant in purchase order. Identical copies remain ambiguous. Leave unmatchable stacks unpriced. Keep old saved costs readable.
- Show the best supported price and the minimum profitable price separately. Never raise the market estimate to manufacture a 1c profit.
- A 1g purchase sold at 1g 20s yields 14s after a 5% cut. Two lost 12s deposits and a 4s cancellation fee turn that into **a 14s loss**. A new refundable deposit ties up cash. Do not subtract it again on success.
- Immediate and later confirmed sales must consume the same matched lot once. Missing, mismatched and partial events cannot prove a full sale. Cancellation and expiry are different outcomes.
- From 41s 19c, buying boots at 39s 90c leaves **1s 29c**. Show remaining funds and any known deposit shortfall. Do not invent a deposit to fill a missing value.

### 3. Show demand without changing the resale price

Use [TSM’s regional rate](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean) only for the base item.
[TSM 4.15.15](https://www.curseforge.com/wow/addons/tradeskill-master/files/10532531) resolves regional data without a separate rate per random suffix.
Two rolls share that reference. Distinguish them with observed sales and expired listings for each roll.

Keep the existing gain order by default. Offer a sale-rate order within each price evidence tier.
Show positive local histories first, then positive regional rates, then unknowns, then local histories with no sales.
Use at least five resolved 24-hour posts for the exact variant in the last 30 days. Show the count and source.
A known 0/5 takes precedence over any regional rate. A missing TSM value stays unknown.
Neither rate satisfies **Min sales** or changes profit. Explain rejected rows in **All rolls**.

### 4. Recheck quantities without a new full scan

Six Rough Stone at 5c cost 30c. Buying two costs 10c. Availability stays unknown until a complete matching response arrives.
One targeted request should update Vendor, Materials and Dip Watch. Ignore other item IDs. A partial response or timeout cannot prove that stock is gone.
If the new low is 15c, require a new review. At a 6c merchant payout, two units bought for 10c yield 2c.

For Light Feather, 33% of 1,776 rounded up is 587. The screen shows 175 for 32s 13c with 1,601 still below the cap.
Selling those 175 at 20c yields only **1s 12c** after the 5% cut and before lost deposits.
Display competition and total spend. Keep purchases to one price level until the quote, history and relisting calculation all handle mixed prices.

### Order preview at a single price

The [Light Feather purchase](https://youtu.be/HNIcYHuO3I0?t=187) combines a percentage preset, competing supply and a budget.
A percentage of all cheap stock could silently span prices. Start with the lowest level that the purchase port can verify.
**33%** fills the quantity with the rounded-up share of that level, capped by available cash and the six-digit field.
Show the cost and units that would remain at the low. A manual quantity above supply or budget needs a correction.
For 20 units at 25c, 33% gives seven units for 1s 75c and leaves 13. With 99c the shortcut gives three.
The projection assumes no one else trades. Replace it with an unknown quantity on purchase until a fresh check succeeds.
A shortcut cannot request a quote or spend gold. **Buy** requests a quote. **Confirm Buy** spends the reviewed total.

### 5. What can I earn with the cash in my bags?

The [first Vendor purchases](https://youtu.be/HNIcYHuO3I0?t=84) start with 1s and no history.
Two independent reviews of the stock-check build put this ahead of the next crafting experiment.
Vendor currently compares the gain on one material with the gain on a whole piece of gear. It can put an unaffordable item first.

Rank **Vendor** by the projected gain a player can afford at the lowest available price.
With 100c, twenty units at 5c that pay 7c each earn **40c**. They rank before a 10c gear gain.
A listing that costs 101c stays visible below both. Unknown cash means the maximum is unknown.
Use the same order in chat. Keep Suffix, Dip Watch and material turnover independent of this ranking.

- For a commodity, take the smallest of available units at the low, affordable units and the quantity field limit. Round down.
- A gear listing is indivisible. Use its total buyout and total merchant payout. Never split a listing.
- **Max affordable** fills the field. With 24c and six units at 5c it fills four. Show 20c spend, 28c payout and 8c gain.
- A player can still choose fewer units. Keep a manual selection through a cash change. Reset the quantity after a stock or price change.
- Recheck before buying and show the exact quoted total. Only **Confirm Buy** can spend funds.
- Keep projected gains separate from receipts. Compare actual merchant receipts less purchases per minute at equal starting cash.

### Checks that must hold when the market moves

- Only rank gear the buyer can check. A four-item search row costing 101c may look profitable, but the gear purchase API here verifies one item. Exclude the row. Materials use their own quantity and quote.
- If a player buys from a first scan and presses **Stop**, discard the unfinished market. Keep **Check again** and any complete item checks until the auction house closes. Label those results **Checked stock**. They cannot establish daily lows, cross-market prices or the rest of the market.
- A 251-price response takes two frames to read. If the server reports a different total quantity between frames, leave the previous rows alone and ask for a new check. The number of prices can stay the same.
- If the purse changes during **Check again**, keep following the requested item. A manual selection takes precedence. A failed check must not affect a later selection.

### 6. Can I repeat the merchant trip?

The [Vendor search](https://youtu.be/HNIcYHuO3I0?t=84) continues to look for deals. The [Rough Stone view](https://youtu.be/HNIcYHuO3I0?t=108) lets a player return to a specific material.
Collecting the item and selling it requires leaving the auction house. In the [one-silver build](https://github.com/rmolinamir/dotwowaddons/pull/28), that clears the last purchase while the 15-minute full-scan cooldown continues.

Both reviewers put a manual return trip first for a player starting with 1s. It requires no profession, price history or auction buyer. Supply can still vanish.
After buying 20 at 5c and selling them for 7c each, the player has 1s 40c. Suppose only 11 remain at 6c on return. The new spend is 66c and the projected gain is 11c. The old quantity and price have no role in that calculation.

- Remember the last **confirmed Vendor material** for this character and market until the UI reloads. Keep its link and ID in memory. Discard every prior quote, quantity and price on close.
- On return, offer **Check again** with unknown supply. Do nothing until the player asks. Keep a response out of any previous visit's market snapshot.
- Show current offers only after a complete matching response. An empty response means no stock. A partial response, timeout or missing merchant price cannot establish a profitable deal.
- Require another quote and a separate confirmation for each purchase. Measure time to a second actionable deal, how often supply remains and receipts after both trips.

### 7. What will compete with my resale?

The [Light Feather example](https://youtu.be/HNIcYHuO3I0?t=187) shows the cost of slow turnover. Both reviewers also want the price of the stock left behind in **Materials** and **Dip Watch**.
A high regional price can coexist with many cheaper listings. Show the marginal decision for the quantity the player selected before requesting a quote and again in the review.

- Remove that quantity from the cheapest observed level. Match the cheapest remaining ask, including any leftover units at the same price. If no other ask is visible, leave the resale estimate unknown.
- Use the faction cut on the whole order and round proceeds down. Find the first unit ask that would yield at least 1c of profit. Count observed units below that ask. Indicate that the three retained levels can give a lower bound.
- With 20 units at 25c, buying four costs 1s. Sixteen units remain at 25c. Matching them loses 5c. The first profitable price is 27c each. Buying all 20 and matching the next 31c ask yields 89c if sold.
- A price level cannot prove demand. Keep regional data separate. Leave neutral fees and missing prices unknown. Show cash left for deposits. Preserve the option to buy for personal use.

### When the last competing price changes

The first batch can show 20 cloth at 25c and the next level at 31c. One more unit at 25c reverses the result.
A 20-unit order now leaves a competitor at 25c. Matching it loses 25c after the cut.

- Mark estimates from a partial scan as provisional. A complete targeted check can settle the observed stock for that item while the rest of the scan continues.
- If the scanner has already replaced the selected row, refresh it before requesting a quote. Let the player review the changed figures and click **Buy** again.
- If no reliable comparison remains at review time, say so in the confirmation window. Someone who wants the materials for another use can still choose to buy.
- If a later check fails, keep the cached price visible with a warning until a new check or scan verifies it. Stopping a scan must never turn an unverified comparison into a verified one.
- If a newer scan changes a suggestion while **Post** is open, refresh the estimate. Preserve a price the player typed for the same stack. Detect a change before opening a review.
- Carry a complete check into **Post** on the same visit. At 25c per unit, a four-unit stack bought for 1s loses 5c. A regional 45c reference cannot override that competition.

### 8. Can I still sell after collecting the mail?

At [3:07 in the video](https://youtu.be/HNIcYHuO3I0?t=187), the player finds 1,500 cheaper Light Feathers at relisting time.
Our order preview tells the player what would remain if nobody else traded.
Closing the auction house to collect mail discards the snapshot. Post can see the bag and its matched cost, but the next full scan may still be on cooldown.

1. Select a material stack in **Post** and click **Check**. Request that item alone. The player can also use `/goldmaker check bags 1` for the first row of `/goldmaker bags`. A gear row cannot start a commodity search.
2. Use the latest competing ask for price-change messages. Never compare a new ask with the player's acquisition cost to decide whether the market moved.
3. Count all observed competing units below the minimum profitable unit price. No units from the bag come out of this count. Use **at least** if more could be present. If fees or cost are unknown, show the low and its supply without a profit claim.
4. A purchase leaves the market unknown. Only a complete, empty stock response establishes that no competitor was seen. On a partial or failed check, keep any previous price visibly unverified.
5. Refresh the suggestion, stock and deposit for the selected stack. Preserve edits for the same stack only. Show the edited total and gain in the normal review. Leave the final choice to **Confirm Post**.

For example, five cloth cost 1s 25c. After the trip, 12 units cost 25c each and 20 more cost 31c each.
Matching 25c loses 7c on the stack after the faction cut. The first profitable price is 27c each and 12 units compete below it.
An ask of 31c would earn 22c if all five sell. No price proves that a buyer will appear.

## Measure the result

Compare equal budgets and active time in the same market. Track time to first actionable row, stale reviews rejected, cash left after buying, costs with a matched post, unresolved inventory and realized receipts less costs and lost charges.
Keep unsold asking values out of realized profit. Verify actual event ordering and balances in Forever before drawing conclusions from the simulator.
