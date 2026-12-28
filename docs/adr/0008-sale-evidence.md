# 0008 · Keep sale rates separate from resale prices

Accepted. Extends [market evidence](0003-market-evidence.md) and [live deals](0007-live-deals.md).

## Why

A sale rate can help a player choose between two profitable items. TSM supplies a regional rate for a base item.
A wand of the Eagle and a wand of Shadow Wrath share it. Multiplying profit by that rate would give both rolls the same chance of selling and ignore the cost of an expiry.
The [player workflow](../goldmaker/TRADER-WORKFLOWS.md#3-show-demand-without-changing-the-resale-price) needs a way to compare demand before risking the deposit.

## Decision

~~~mermaid
flowchart LR
  Created[Creation ID] --> Match{Owned row matches?}
  Match -->|No| Wait[Keep unresolved]
  Match -->|Yes| Track[Track listing]
  Track -->|Full sale| Paid[Record receipt once]
  Track -->|Expiry| Lost[Record expiry once]
  Paid --> Local[Exact 24h history]
  Lost --> Local
  Local --> Sample{Five resolved posts?}
  Sample -->|Yes| Personal[Show local count]
  Sample -->|No| Base[Show TSM base rate if available]
~~~

Match the auction ID, item, quantity and price. A sold row must also confirm the amount paid.
A creation event can precede or follow the owned row. Check both orders, including an item that sells immediately.
An ambiguous creation, partial fill or missing auction cannot prove a full sale. Keep cancellations out of the sample.

Hold unrelated untracked sales until the pending post ends. Reserve creation IDs for 30 days in the market so a late conflicting row cannot enter as an untracked sale.
Build a session index from existing sales to check an auction ID across all rolls.
If the client omits a link, accept the stored roll only for a verified listing with a consistent Blizzard item key.

Use the last 30 days for this character, market and roll. Limit the sample to 30 resolved 24-hour posts.
Keep gain order as the default. The optional sort preserves the price evidence tiers and compares rates within each source.
Positive local results take priority over regional ones. Missing evidence comes next. Observed zero sales come last.
Keep the count visible. A five-post sample is weak, and an unobserved expiry can bias it upward.
Sorting never changes the price, the sale count filter or the required confirmation.

## Verification and rollback

Check [matching](../../src/goldmaker/src/Market/Settlement.test.lua), [event order](../../src/goldmaker/src/Application/Trading.reconcile.wow.test.lua)
and [ranking](../../src/goldmaker/src/Valuation/Suffix.test.lua). In Forever compare the ledger with mail after an immediate sale and an expiration.
The sort reads existing outcome records. Switch back to gain order without converting saved data.
Older data can include missed outcomes. Do not try to reconstruct them from missing listings.
