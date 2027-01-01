# Where the prices come from

## Auction listings

dottrader keeps a 30-day window including today in account-wide `dottraderDB`, separated by region, realm, auction house, item ID and variant. The current day stays out of historical comparisons. Opening a market on a new UTC day removes expired entries for that market.

The passive collector reads up to 100 rows per individual item search update. An explicit suffix review reads all loaded rows. Only single-item buyouts with a variant link qualify. The local collector skips your character and account listings. No seller names are stored. Searches can be incomplete or biased toward items you choose to inspect.

[AuctionDB's Forever history code](https://github.com/mooreatv/AuctionDB/blob/b7959e8b3ada7637c830b273b8627375d1fb2701/AuctionDB/History.lua) identifies variants by bonus IDs following field 13 of the link. dottrader ignores preview bonus 3524 and keeps legacy random properties separate. This matches bonus combinations, so two rolls with different bonus IDs remain separate even if their displayed suffix is the same. Unrelated bonuses can also create distinct variants.

When AuctionDB agrees on the key, dottrader reads its daily lows for the same house. Each day contributes the lower available observation across both sources. External points stay in AuctionDB. They may include your listings. These methods are internal to AuctionDB and could change. An incompatible version falls back to local history.

## Affordable merchant returns

Compare what the current purse can buy. For materials, divide cash by unit cost and round down.
Take the smallest of that quantity, units at the first price and 999,999. Multiply it by the unit gain.
For gear, include only individual buyouts that the listing check can match. Exclude multi-item gear rows.
Use the whole listing cost and payout. Put unaffordable offers last.
If the cash balance is unavailable, rank by the existing profit per offer and leave maximum spend unknown.

The panel and chat read the same order. A cash change can reorder offers.
Keep the selected row if the player pinned it. Only a new quote for the chosen quantity can authorize a material review.
A gain in the table is a projection. It assumes a merchant accepts every purchased unit.

## Completed sales

The [Forever auction declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) expose owned auctions and sold status. dottrader accepts a sold single-item row only when the link and ID exist and the positive bid matches the buyout. It records the observation date and deduplicates by auction ID. Missing fields, bid-only sales and rows that vanish before refresh can leave gaps. A listing disappearing from search never creates a sale.

An exact sale median requires three sales. The initial minimum sale filter is zero. A few buyers can skew the sample. The engine does not transfer premiums across gear types. A ratio of 2x means the median gross sale for this variant is twice the current TSM base market reference. It does not prove the suffix caused the difference.

## TSM and market demand

[TSM 4.15 supports Forever](https://tradeskillmaster.com/news/tsm-4-15-brings-wow-forever-support-plus-new-desktop-app-1180). Its [public Lua API](https://tradeskillmaster.github.io/TradeSkillMaster/API.html) evaluates expressions for a TSM item string. dottrader requests `dbmarket` and `10000 * dbregionsalerate` for `i:<itemID>`. Scaling preserves fractional rates in an integer price result. Missing or invalid values are omitted.

[DBMarket](https://support.tradeskillmaster.com/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean) summarizes listed prices over 14 days. [DBRegionSaleRate](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean) describes the regional fraction of postings that sell. Neither establishes the realized price of this suffix. [TSM's public CSV files](https://support.tradeskillmaster.com/tsm-public-web-api) are a possible external source, but exact Forever suffix sales coverage remains unverified.

A [discussion among auction flippers](https://www.reddit.com/r/woweconomy/comments/1qux34z/) highlights the difference between sale rate and units sold daily. dottrader shows sale rate separately from margin. Compare the displayed profit with the deposit required for each relist.


**Sort by sale rate** uses the [sale evidence rules](../adr/0008-sale-evidence.md).
Within each profitable price tier, it ranks positive local histories, then positive regional rates, then unknowns, then local histories with zero sales.
Local history replaces the regional rate for that roll. A player who sold one out of five can see that item before a regional 42%.
Compare rates only within a source. **Min sales** counts confirmed or manually recorded exact sales. Neither a regional rate nor an expiry supplies a sale.

## How a first scan can suggest a flip

Take one low per exact variant. For a candidate, remove its own price before finding the median of the other rolls of that base item.
Duplicate copies at one price count as competition. They do not give a roll extra weight in the median.

For cloth, leather, mail, plate and wands, compare the localized suffix on distinct base items of the same type.
For each other base with that suffix and at least one sibling, divide its cheapest price for that suffix by its sibling median.
Round each ratio down to basis points. Exclude the candidate’s entire base before taking the median ratio.
Require at least three other bases and three sibling rolls on the candidate.
Multiply its sibling median by the ratio and round down to copper. This measures seller expectations.

| Step | Rule |
|---|---|
| Exact price | Prefer the median of at least three sales of the exact variant. Keep that value visible even when competition limits resale. |
| Other history | With fewer sales, take the lower available estimate from group sales and the median of at least three prior daily lows. |
| Current listings | Without history, try the peer calculation above. The next exact copy can provide a weaker comparison on its own. |
| Competition | Cap the target at the next exact copy, including equal buyouts. A cheaper live competitor can lower the target again. |
| Faction return | Round 95% of the target down to copper and subtract the buyout. With supported 24-hour outcomes, adjust the sale path for any lower target. Preserve the expiry fallback. |
| Display | Require positive gain and the selected filters. Rank exact sales first, then other evidence, then a lone competing ask. Within a tier sort by gain, then discount and key. |

A scanned listing is never a completed sale. No comparison can establish how popular a suffix is.
The [worked example](README.md#why-this-tunic-appeared) uses sample prices. See [ADR 0007](../adr/0007-live-deals.md) for the separation between live results and saved observations.

## Gear guide

The [gear guide](GEAR-DEMAND.md) uses the same target, margin and sale sample as Suffix. Only an identical copy can directly cap the resale price. For example, a 3g Shadow Wrath target stays at 3g when a Magic wand appears for 1g 50s. An identical Shadow Wrath wand at that price caps the target at 1g 50s.

The [buy limit](RECOMMENDATIONS.md#purchase-decision) applies the requested return to net proceeds. A cut, deposit loss or expiry allowance already included in those proceeds must never be deducted twice. Reserve cash for the next deposit. If the fee is unknown, leave the limit blank.

On a faction market with no target, show the gross sale needed on the first post. This is a threshold only. Never use it to calculate profit, rank an offer or suggest a posting price.

Only complete stock can support **Buy**. A partial search can lower a cap or reveal a cheaper substitute. Missing results cannot establish a sale or a withdrawal. A timed-out request supplies no quote.

## Group premiums and listing suggestions

When possible, save the localized suffix and gear type with each sale. Count these sales even if TSM is absent.
Older sales without a group still contribute to the exact variant. If the name cannot be separated from the localized base name, omit the group.

The group premium uses only sales with a positive TSM base price at recording time. A manual entry uses the base price on its entry date.
With three or more such observations, multiply the median sale-to-base ratio by the current TSM base price.
A base price alone never supplies a suffix target. The video’s chart is historical and does not supply current prices.

Dip Watch and Disenchant use the base item's `dbmarket` and `destroy` estimates respectively. Each deducts a 5% selling fee before comparison. For gear, Dip Watch limits the target to the cheaper of DBMarket and the next buyout for the same variant. A partial search can lower the ceiling. Only a complete matching search can remove it. A new competing price requires a fresh review. A commodity row uses a unit buyout. The purchase review uses the server's quoted total for the chosen quantity. At a neutral auction house the cut is unknown, so these lists omit speculative margins.

## Posting a purchase

Use the exact sale median first. Otherwise use the reviewed gear plan for up to 24 hours, then the TSM base reference if available.
Match or undercut a lower scanned buyout for the same roll. A scan can also supply the only estimate.
Keep the original reviewed price and observation time for comparison. No source can guarantee a sale.

For a stack with a known cost in a faction market, calculate the cut on the whole listing.
Let **spent** equal the total paid plus observed lost deposits and known cancellation fees.

- Gain if sold = floor(unit price × quantity × 95 / 100) − spent.
- Minimum unit price for a profit = ceil((spent + 1) × 100 / (95 × quantity)).
- ROI = gain if sold × 100 / spent, when spent is positive.

The minimum is a separate comparison. Never raise a suggested price to reach it.
A 1g purchase at an 89s resale estimate loses **15s 45c**. The minimum profitable price is **1g 5s 28c**.
After two lost 12s deposits and a 4s fee, a sale at 1g 20s loses **14s**.
The current deposit comes back on a sale. Subtract it only after observing an expiry or cancellation of the full lot.

An unknown fee, unknown cost or unknown cut leaves the result blank. The ledger cannot reconstruct an unobserved expiry, outside trade or the remaining cost of a partially sold stack.
See the [purchase and relisting decision](../adr/0009-resale-plan.md) for the matching rules.

## One 24-hour post

The [feature ranking](OPPORTUNITIES.md) explains the decision. dottrader models one attempt to sell a single suffix item at the median gross price. If the auction expires, the model assumes the player sells to a merchant. No trade happens automatically.

For each character, market and exact variant, the ledger keeps up to 30 resolved 24-hour posts from dottrader. Only observations from the last 30 UTC days count. Each matching owned sale or explicit expiration counts once. Cancellations, missing listings, manual sales and unconfirmed posts cannot establish sell-through. A manual sale can still inform the median price. Reposting the same item can contribute several attempts. Unobserved expirations can bias the estimate upward.

The estimate needs at least three recorded sales for the median, five resolved posts, a positive merchant price and a known faction cut. Five is an initial threshold for testing. It offers limited evidence. The most recent observed deposit is an estimate for the next post. Always check the actual deposit before posting.

For example, three sales and two expirations give a 3/5 observed sale fraction. If the median gross price is 1,000 copper, a sale brings 950 copper. With a 100 copper merchant value and a 20 copper deposit, expiration leaves 80 copper. The weighted break-even buyout is (3 × 950 + 2 × 80) / 5 = 602 copper. Buying at 700 copper has a modeled loss of 98 copper even though a sale alone would earn 250 copper.

dottrader rounds the break-even amount down, then subtracts the buyout. This changes profit, ROI, ordering and filter matches. With insufficient observations, the panel labels the standard margin as conditional on a sale. Comparisons between those two kinds of rows require judgment. Regional sale rates never fill missing local outcomes.

## Commodity depth and turnover

The scanner combines eligible stacks at equal integer unit prices and retains the three cheapest levels per material. The list is a snapshot. Missing data, other buyers and the scan cooldown can affect it. Only a fresh server quote can open a purchase review.

Local volume requires a matched dottrader listing and a sold row with the same auction ID, item ID, unit count and total proceeds before fees. The first observation determines its UTC date. The ledger consumes each listing once. Unobserved trades, sales made outside dottrader and incomplete fills can leave the count low. Missing auctions, cancellations and expirations never prove a sale. The separate character ledger stores daily unit counts in `dottraderDB`. A new sale prunes buckets older than the seven completed days plus today. Older builds have no commodity counts to import.

The one-day quantity is the smallest of the weekly count divided by seven, cash divided by the lowest unit price, supply at that price and the six-digit input limit. Round down. Missing cash or history disables the shortcut. A player can set a smaller or larger quantity manually within the available cash and cheapest supply. The shortcut does not know about inventory, outstanding orders or the next deposit.

The percentage shortcut uses ceil(units at the low × 33 / 100), capped by cash, supply and the six-digit field.
For 20 units at 25c, the shortcut selects seven. You would spend 1s 75c and leave 13 at the low if no other orders intervened.
A manual quantity can exceed the wallet or supply. Correct it before requesting a quote.

### What is left after an order

Remove the proposed quantity from the cheapest level for this calculation only.
If units remain there, a seller who matches the market still competes at the purchase price.
If the order clears that level, use the next observed price. Leave the gain unknown if there is no other ask.
For a faction auction house, let **spent** be the purchase total in copper and **ask** the remaining unit price.

- Gain if the whole batch sells at that price = `floor(95 × ask × quantity / 100) − spent`.
- First profitable unit price = `ceil(100 × (spent + 1) / (95 × quantity))`. The extra copper distinguishes profit from breaking even.
- Count remaining units strictly below that price. Show **at least** if the scan is incomplete or an omitted fourth price could also fall below it.

The calculation rounds once for the batch. It assumes every unit sells and excludes future lost deposits.
At a neutral auction house, show the remaining price and leave fees and profit unknown.
A live scan can still add cheaper units. **Provisional** stays visible while prices are missing or the item check is incomplete.
An incomplete check takes precedence over older results for that material, even if an older full scan finishes later.
A new complete check or fresh complete scan can replace those prices.

### When to replace stock

A stock check reads the complete response for one item ID. Skip units owned by this player.
When account ownership is mixed and the available quantity cannot be determined, keep supply unverified.
After a purchase, invalidate all three queues for the item. A later row from an older scan cannot restore purchased supply.
If a check spans multiple frames, verify that the result is still complete. Reject changes to the number of price levels or the reported total units when available.
Stopping a first scan discards provisional offers. Separate item checks remain available for this visit. They cannot populate the missing full scan or establish daily lows.
If a live update replaces a row before the panel redraws, the first click refreshes the selection. Review the quantity again.
A complete check can cap the Post suggestion during this visit. A later observation or removal replaces that price.
In **Post**, the previous competing ask is the reference for a price change. The amount paid is the cost basis.
Count all available competing units below the stack’s minimum profitable price. The player already owns the stack, so subtract no units from this count.
If the cost or cut is unknown, show the low and its quantity without a profitable threshold. A purchase invalidates supply. Only a complete empty response can show that no competing stock was seen.
If a quote arrives after the player stops a scan, the review uses the server total. It omits comparisons from discarded rows even if an older snapshot shows the same purchase price.
A fresh quote lets you review an order. Only **Confirm Buy** can submit it.

The optional TSM adapter asks for `100 * dbregionsoldperday` and divides by 100 to retain two decimal places. [TSM defines this as units sold per auction house per day across a region](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean). This differs from the fraction of posted auctions that sell. Neither regional figure affects the one-day quantity. The price comparison uses 95% of DBMarket rounded down in copper. Neutral auction houses omit that comparison.
