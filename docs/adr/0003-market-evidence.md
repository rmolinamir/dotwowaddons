# 0003 · Preserve what each price actually means

Accepted · 2026-12-26 · [Pricing formulas and sources](../goldmaker/PRICING.md)

Partly superseded by [0007 · Live deals](0007-live-deals.md) for use of asking prices for conditional estimates.

## Why

Two items can share an item ID and sell for different prices because their bonuses differ.
A seller can post an unrealistic price. An auction can disappear through cancellation or expiry.
Treating any of these signals as a completed sale would bias every later recommendation.

## Decision

Store money in integer copper. Keep the region, realm and auction house separate in `goldmakerDB`.
Use the exact [variant key](../../src/goldmaker/src/Market/Variant.lua) for suffix evidence.
Keep character costs and turnover separate from account market history.

```mermaid
flowchart LR
  Scan["Eligible buyouts"] --> Low["One low per day"]
  AHDB["Matching AuctionDB lows"] --> Low
  Low --> Discount["Discount against prior asks"]
  Sold["Confirmed or manual sale"] --> Median["Variant sale median"]
  Median --> Margin["Conditional resale margin"]
  TSM["TSM base reference"] --> Context["Base comparison"]
  Outcomes["Resolved 24-hour listings"] --> Exit["Exit estimate"]
  Median --> Exit
```

| Evidence | Limit |
|---|---|
| Local listings and optional AuctionDB history | Use the lower observation for each matching day. Exclude today from historical comparisons. Never count two providers as two days. |
| Owned auction events | Require a sold status and matching evidence. Deduplicate auction IDs. A missing row proves nothing. |
| Manual gross sale | Allow a correction when the client missed a sale. Undo the last manual record only. |
| TSM base values | Use the public API through its adapter. A base value cannot replace an exact sale. A regional rate cannot establish local unit demand. |

The history window covers 30 UTC days including today. Three observations permit a median.
A median limits the influence of an outlier, but a small sample can still mislead.

The faction estimate deducts a 5% cut. Suppress speculative margins when the cut is unknown.
The one-post model needs five resolved 24-hour listings and a merchant value.
It accounts for a lost deposit on expiry. Cancellation does not count as an expiry.

## Reconsideration

A new source must identify its market, units, time window and evidence type. Keep missing data unknown.
Before changing a key, test old records and define a migration or a separate namespace.
Compare realized net copper and unresolved inventory separately, as described in the [experiment](../goldmaker/OPPORTUNITIES.md).
