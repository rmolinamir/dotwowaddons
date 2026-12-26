# Where the prices come from

## Auction listings

goldmaker keeps a 30-day window including today in account-wide `goldmakerDB`, separated by region, realm, auction house, item ID and variant. The current day stays out of historical comparisons. Opening a market on a new UTC day removes expired entries for that market.

The passive collector reads up to 100 rows per individual item search update. An explicit suffix review reads all loaded rows. Only single-item buyouts with a variant link qualify. The local collector skips your character and account listings. No seller names are stored. Searches can be incomplete or biased toward items you choose to inspect.

[AuctionDB's Forever history code](https://github.com/mooreatv/AuctionDB/blob/b7959e8b3ada7637c830b273b8627375d1fb2701/AuctionDB/History.lua) identifies variants by bonus IDs following field 13 of the link. goldmaker ignores preview bonus 3524 and keeps legacy random properties separate. This matches bonus combinations, so two rolls with different bonus IDs remain separate even if their displayed suffix is the same. Unrelated bonuses can also create distinct variants.

When AuctionDB agrees on the key, goldmaker reads its daily lows for the same house. Each day contributes the lower available observation across both sources. External points stay in AuctionDB. They may include your listings. These methods are internal to AuctionDB and could change. An incompatible version falls back to local history.

## Completed sales

The [Forever auction declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) expose owned auctions and sold status. goldmaker accepts a sold single-item row only when the link and ID exist and the positive bid matches the buyout. It records the observation date and deduplicates by auction ID. Missing fields, bid-only sales and rows that vanish before refresh can leave gaps. A listing disappearing from search never creates a sale.

Three sales is a starting threshold, not a guarantee. A few buyers can skew the sample. The engine does not transfer premiums across gear types. A ratio of 2x means the median gross sale for this variant is twice the current TSM base market reference. It does not prove the suffix caused the difference.

## TSM and market demand

[TSM 4.15 supports Forever](https://tradeskillmaster.com/news/tsm-4-15-brings-wow-forever-support-plus-new-desktop-app-1180). Its [public Lua API](https://tradeskillmaster.github.io/TradeSkillMaster/API.html) evaluates expressions for a TSM item string. goldmaker requests `dbmarket` and `10000 * dbregionsalerate` for `i:<itemID>`. Scaling preserves fractional rates in an integer price result. Missing or invalid values are omitted.

[DBMarket](https://support.tradeskillmaster.com/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean) summarizes listed prices over 14 days. [DBRegionSaleRate](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean) describes the regional fraction of postings that sell. Neither establishes the realized price of this suffix. [TSM's public CSV files](https://support.tradeskillmaster.com/tsm-public-web-api) are a possible external source, but exact Forever suffix sales coverage remains unverified.

A [discussion among auction flippers](https://www.reddit.com/r/woweconomy/comments/1qux34z/) highlights the difference between sale rate and units sold daily. goldmaker shows sale rate separately from margin. A future review queue could track actual expirations and lost deposits per variant to show how many relists a projected profit can absorb.
