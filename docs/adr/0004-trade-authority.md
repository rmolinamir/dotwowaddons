# 0004 · Separate a promising listing from permission to trade

Accepted · 2026-12-26 · [Player workflow](../goldmaker/README.md#buy-a-listing)

Partly superseded by [0007 · Live deals](0007-live-deals.md) for review of provisional scan results.

## Why

A scan can finish after another player buys a listing. A commodity price can change with quantity.
The player may also move an item between bag slots while a review is open.
A profitable estimate alone cannot authorize a transaction.

## Decision

The [scanner](../../src/goldmaker/src/Application/Scanner.lua) builds a new snapshot separately.
A stop or timeout preserves the last complete snapshot. A local 900-second interval limits full scans.
This interval does not guarantee server readiness. Check the selected listing again before purchase.

```mermaid
stateDiagram-v2
  [*] --> Browse
  Browse --> Review: Request current terms
  Review --> Browse: Back, timeout or change
  Review --> Validate: Player clicks Confirm
  Validate --> Browse: Stale or insufficient funds
  Validate --> Pending: Submit once
  Pending --> Recorded: Matching server evidence
  Pending --> Unverified: Ambiguous or missing evidence
```

Only the [visible confirmation button](../../src/goldmaker/src/Interface/TradeReview.lua) calls the submission method.
A command, scroll handler, timer or game event must never submit a trade.
The [trading service](../../src/goldmaker/src/Application/Trading.lua) checks the market, available money, readiness and expiry again.

- Gear requires the same auction ID, item, ownership flags, quantity and price.
- Commodities require an active quote for the chosen quantity. Show the quoted total.
- Posting requires the same bag item, quantity and deposit. Cancellation requires the same owned listing and fee.

## Cost and checks

The extra click costs time. It prevents a stale selection from silently becoming a new order.
A successful API call alone cannot establish a sale or allocate a purchase cost.
Keep ambiguous events unverified. Never retry a trade automatically.

Run `make test ADDON=goldmaker SUITE=trading` for changed listings, timeouts and event matching.
Use the browser stories to check the buttons. Check protected actions and server events in Forever.
