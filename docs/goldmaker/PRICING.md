# Where the prices come from

## Auction listings

goldmaker keeps a 30-day window including today in account-wide `goldmakerDB`, separated by region, realm, auction house, item ID and variant. The current day stays out of historical comparisons. Opening a market on a new UTC day removes expired entries for that market.

The passive collector reads up to 100 rows per individual item search update. An explicit suffix review reads all loaded rows. Only single-item buyouts with a variant link qualify. The local collector skips your character and account listings. No seller names are stored. Searches can be incomplete or biased toward items you choose to inspect.

[AuctionDB's Forever history code](https://github.com/mooreatv/AuctionDB/blob/b7959e8b3ada7637c830b273b8627375d1fb2701/AuctionDB/History.lua) identifies variants by bonus IDs following field 13 of the link. goldmaker ignores preview bonus 3524 and keeps legacy random properties separate. This matches bonus combinations, so two rolls with different bonus IDs remain separate even if their displayed suffix is the same. Unrelated bonuses can also create distinct variants.

When AuctionDB agrees on the key, goldmaker reads its daily lows for the same house. Each day contributes the lower available observation across both sources. External points stay in AuctionDB. They may include your listings. These methods are internal to AuctionDB and could change. An incompatible version falls back to local history.

## Completed sales

The [Forever auction declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) expose owned auctions and sold status. goldmaker accepts a sold single-item row only when the link and ID exist and the positive bid matches the buyout. It records the observation date and deduplicates by auction ID. Missing fields, bid-only sales and rows that vanish before refresh can leave gaps. A listing disappearing from search never creates a sale.

The starting threshold is three sales. A few buyers can skew the sample. The engine does not transfer premiums across gear types. A ratio of 2x means the median gross sale for this variant is twice the current TSM base market reference. It does not prove the suffix caused the difference.

## TSM and market demand

[TSM 4.15 supports Forever](https://tradeskillmaster.com/news/tsm-4-15-brings-wow-forever-support-plus-new-desktop-app-1180). Its [public Lua API](https://tradeskillmaster.github.io/TradeSkillMaster/API.html) evaluates expressions for a TSM item string. goldmaker requests `dbmarket` and `10000 * dbregionsalerate` for `i:<itemID>`. Scaling preserves fractional rates in an integer price result. Missing or invalid values are omitted.

[DBMarket](https://support.tradeskillmaster.com/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean) summarizes listed prices over 14 days. [DBRegionSaleRate](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean) describes the regional fraction of postings that sell. Neither establishes the realized price of this suffix. [TSM's public CSV files](https://support.tradeskillmaster.com/tsm-public-web-api) are a possible external source, but exact Forever suffix sales coverage remains unverified.

A [discussion among auction flippers](https://www.reddit.com/r/woweconomy/comments/1qux34z/) highlights the difference between sale rate and units sold daily. goldmaker shows sale rate separately from margin. Compare the displayed profit with the deposit required for each relist.


## Pricing and execution boundaries

`Main.lua` supplies pricing functions to `Application/Pricing.lua` and the trading adapter to `Application/Trading.lua`. The pricing code uses separate functions for observed sales, external listing lows, TSM market prices and expected disenchant proceeds. These are independent of the function that submits a purchase.

For armor, the add-on stores the armor subclass, localized suffix and available TSM base price when a sale is recorded. With at least three matching observations it reports the median sale-to-base ratio within that group. A manual entry uses the reference on its entry date. The group multiple is context only. It does not create a sale or replace the exact variant median. The video's December chart is not a current price list.

Dip Watch and Disenchant use the base item's `dbmarket` and `destroy` estimates respectively. Each deducts a 5% selling fee before comparison. A commodity row uses a unit buyout. The purchase review uses the server's quoted total for the chosen quantity. At a neutral auction house the cut is unknown, so these lists omit speculative margins.

A posting suggestion starts with the exact variant median or the TSM base reference. The lowest observed competing price can lower it. With a known purchase cost, the suggested price protects one copper of profit after the estimated 5% cut. The player can edit that price. The ledger counts observed lost deposits separately and estimates proceeds only for tracked sold auctions. It cannot reconstruct unobserved expiries, trades made elsewhere or the history of indistinguishable copies. Totals are partial.

## One 24-hour post

The [feature ranking](OPPORTUNITIES.md) explains the decision. Goldmaker models one attempt to sell a single suffix item at the median gross price. If the auction expires, the model assumes the player sells to a merchant. No trade happens automatically.

For each character, market and exact variant, the ledger keeps up to 30 resolved 24-hour posts from Goldmaker. Only observations from the last 30 UTC days count. Each matching owned sale or explicit expiration counts once. Cancellations, missing listings, manual sales and unconfirmed posts cannot establish sell-through. A manual sale can still inform the median price. Reposting the same item can contribute several attempts. Unobserved expirations can bias the estimate upward.

The estimate needs at least three recorded sales for the median, five resolved posts, a positive merchant price and a known faction cut. Five is an initial threshold for testing. It offers limited evidence. The most recent observed deposit is an estimate for the next post. Always check the actual deposit before posting.

For example, three sales and two expirations give a 3/5 observed sale fraction. If the median gross price is 1,000 copper, a sale brings 950 copper. With a 100 copper merchant value and a 20 copper deposit, expiration leaves 80 copper. The weighted break-even buyout is (3 × 950 + 2 × 80) / 5 = 602 copper. Buying at 700 copper has a modeled loss of 98 copper even though a sale alone would earn 250 copper.

Goldmaker rounds the break-even amount down, then subtracts the buyout. This changes profit, ROI, ordering and filter matches. With insufficient observations, the panel labels the standard margin as conditional on a sale. Comparisons between those two kinds of rows require judgment. Regional sale rates never fill missing local outcomes.
