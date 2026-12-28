# 0009 · Keep a purchase plan separate from the cost of a sale

Accepted. Extends [trade authority](0004-trade-authority.md) and [sale evidence](0008-sale-evidence.md).

## Why

[The boots example](../goldmaker/TRADER-WORKFLOWS.md#2-keep-the-purchase-plan-and-account-for-losses) shows a player with enough money to buy gear and too little left to list it.
A scan can also change while the purchase is in the mail. A player who opens Post needs to know why they bought the item and what it costs to sell now.

## Decision

~~~mermaid
flowchart LR
  Review[Reviewed price and source] -->|Confirmed purchase| Lot[Paid lot]
  Lot -->|Same roll and quantity| Bags[Bag item]
  Bags --> Check[Compare suggested price and floor]
  Check -->|Player posts| Listing[Listing ID]
  Listing -->|Sold in full| Done[Record once]
  Listing -->|Expired or canceled| Loss[Add known charges]
  Loss --> Lot
  Listing -->|Partial return| Hold[Withhold whole cost]
~~~

Keep a snapshot of the reviewed price, source, competitor, prior deposit and time. Save the snapshot only with a confirmed gear purchase.
Use the plan for up to 24 hours. That limit bounds the age of a suggestion, not the time needed to sell an item.
An exact sale median takes precedence. Cheaper competition can lower the suggestion. Never raise the market estimate to conceal a loss.

A bag item has a GUID. An auction purchase has no corresponding bag GUID before the player collects mail.
Exclude matching GUIDs visible before purchase. Match remaining whole lots in purchase order within the character, market and exact roll.
Keep each match while the same item remains visible. Two new identical copies can still be indistinguishable.
A partial return cannot inherit the cost or loss of the full stack. Count it separately.

The current deposit ties up cash. A full sale returns it. A confirmed expiry or cancellation loses it.
A known cancellation fee adds to the loss. An outside cancellation can leave the fee unknown.
Use the [whole-lot calculation](../goldmaker/PRICING.md#posting-a-purchase) for both the suggestion and the edited confirmation.

## Verification and rollback

Check [rounding](../../src/goldmaker/src/Valuation/Posting.test.lua), [lot matching](../../src/goldmaker/src/Market/Ledger.wow.test.lua)
and the [listing story](../../src/goldmaker/tests/functional/listings.spec.ts).
In Forever, compare the review with the auction mail, bag quantities, deposit and final receipts.
The saved fields are additive. Read old unit costs when a total is absent. An older build ignores plans and can understate losses.
Back up saved variables before reverting. Restoring history cannot undo a transaction.
