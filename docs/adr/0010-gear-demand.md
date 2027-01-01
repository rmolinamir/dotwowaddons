# 0010 · Separate gear recommendations from market prices

Superseded by [0011 · Gear recommendations](0011-gear-recommendations.md) for coverage, comparisons and verdicts. Extends [live deals](0007-live-deals.md), [sale evidence](0008-sale-evidence.md) and [resale plans](0009-resale-plan.md).

## Why

Two suffixes can cost the same while only one suits a particular build.
On a first scan a player needs to see that difference even if there is no sale history.
A single premium for every Frost roll ignores the slot, level and alternatives.
Ranking solely by regional sale rate gives every roll of the same base item the same evidence.

## Decision

Keep a small, sourced [catalog](../dottrader/GEAR-DEMAND.md#coverage-and-sources) in an optional adapter.
Look up the exact numeric variant once when the application inspects an offer.
The catalog has no access to prices or the wallet. An unknown key leaves the offer unchanged.

~~~mermaid
flowchart LR
    Key[Exact roll] --> Catalog[Build and slot]
    Key --> Price[Normal Suffix estimate]
    Stock[Same roll] -->|cap| Price
    Other[Other spell roll] -->|compare bonus| Advice
    Price --> Advice[Guide action]
    Catalog --> Advice
    Cash[Balance and deposit] --> Advice
    Advice --> List[Panel, tooltip and chat]
~~~

Use a separate list for the five original actions.
Show unpriced gear for research. Keep the existing deal filters, exact-copy cap and default Suffix order.
Compare a cheaper Magic roll with the intended resale price. A buyer can use that option without changing the market value of the original roll.
Apply the same cash and completeness snapshot to the highlighted item, rows and tooltip.

An individual search can reveal a competing roll. Only a complete check for that exact roll can establish its absence.
Preserve newer evidence when later scan batches arrive and when the player restores the previous scan with Stop.
An expired request cannot update a quote. A changed estimate requires another review.

## Costs and verification

Coverage is selective. A patch or a new build can change which items players want.
The source ledger and [catalog tests](../../src/dottrader/src/Integrations/GearGuide.test.lua) make changes reviewable.
Use [valuation tests](../../src/dottrader/src/Valuation/GearDemand.test.lua) for cash, personal outcomes and thin markets.
Check [competing stock](../../src/dottrader/src/Application/Scanner.gear.wow.test.lua) during and after a scan.
Run the [browser stories](../../src/dottrader/tests/functional/guide.spec.ts) and verify the actual link and tooltip in Forever.

There is no new saved state, network dependency or trade path. Remove a disputed entry from the catalog to withdraw its advice.
Reverting the feature leaves sale history, deposits and purchase plans readable.
