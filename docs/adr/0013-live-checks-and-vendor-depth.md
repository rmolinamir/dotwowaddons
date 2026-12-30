# 0013 · Refresh one selection and quote profitable commodity tiers

Accepted · 2026-12-30. Extends [live deals](0007-live-deals.md) and [trade authority](0004-trade-authority.md).

## Problem

A full scan is a snapshot. A player needs current supply for the offer under review. The cheapest price alone can hide additional merchant profit. An average price can also hide a losing tier.

## Decision

Keep **Max affordable** for the cheapest tier. Add **All below vendor** for a checked commodity.
For each verified price in ascending order, take affordable units while the unit price is strictly below the merchant payout.
Stop at cash, available supply or the quantity field limit. Count each eligible unit once. Use all levels from a complete targeted response, independent of the three levels kept for ordinary scan estimates.

For example, a merchant pays 30c each. Two units at 20c and three at 25c cost 115c. Five yield 150c, for 35c gross merchant profit. Exclude units at 30c or more.
With only 90c, select four units costing 90c. An incomplete or failed response cannot authorize a sweep.

The [Forever auction API](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) quotes a quantity and total.
The [Blizzard buy dialog](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseBuyDialog.lua) compares a unit quote with the previous average. The quote does not identify each seller.
Show the checked tiers and exact charge. Reject changed totals and expired quotes. The server can change the seller mix while keeping a total equal. Never promise a per-seller price lock.
The player alone selects **Confirm Buy**. There is no batch of automatic purchases.

## Freshness

Opt-in live checks follow one visible selection. Wait for navigation to settle. Respect throttling, in-flight work, manual checks and the active quote. Suspend while reviewing or editing, on tab changes and outside the auction house.
Use the existing targeted query and verification rules. A complete response can remove a missing offer. A timeout proves nothing. Keep manual checks available.
Avoid polling the whole snapshot or starting background purchases.

## Verification and rollback

Check cheap, equal, expensive, partial, stale, own-account and mixed offers. Test the selected item changing while a request runs. Confirm actual throttle and quote event order in Forever before trusting a large purchase.
The additional depth and live-check state are session-only. Disable live checks or return to the cheapest-tier shortcut without changing stored prices.
