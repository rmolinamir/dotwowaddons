# 0011 · Combine buyer evidence with an affordable purchase limit

Accepted. Supersedes [0010](0010-gear-demand.md) for coverage, competing rolls and verdicts. Retains [trade authority](0004-trade-authority.md) and [market evidence](0003-market-evidence.md).

## Why

The first guide covered 78 rolls. A player could see a buyer for a wand and a large projected gain, yet miss a cheaper substitute. A new player could see thousands of unpriced rolls without knowing what sale would make one worthwhile. The purchase limit and the reason for waiting belong beside the price.

## Decision

Keep two independent sources of buyer evidence. Bundle the [exact guide entries](../dottrader/GEAR-SOURCES.md) for offline use. Add an optional port for the linked item's stats and the eligible builds at its equip level. A match from weights remains a stat fit. A build at one level cannot establish best in slot at other levels.

~~~mermaid
flowchart LR
    Guide[Exact guide and tier] --> Buyers[Potential buyers]
    Link[Linked stats and optional weights] --> Buyers
    Buyers --> Rivals[Same buyer on another roll]
    Rivals --> Verdict
    Copies[Other identical copies] --> Target[Resale estimate]
    Sales[Market evidence] --> Target
    Target --> Net[Net proceeds]
    Exit[Observed expiries and fallback] --> Net
    Net --> Limit[Buy up to]
    Budget[Return, caps and wallet] --> Limit
    Limit --> Verdict[Buy, Check, Watch or Pass]
    Buyers --> Verdict
    Verdict --> Views[Panel, tooltip and chat]
~~~

Apply the [purchase rules](../dottrader/RECOMMENDATIONS.md#purchase-decision) in integer copper. The sale required on an unpriced roll is a calculation for the first post only. Keep it out of price history, targets and posting plans. An auction check can invalidate a review. Only a player can confirm the transaction.

The normal Suffix list keeps its existing order. The guide takes the incremental demand ranking and groups it by verdict in one pass. This preserves order within each group and avoids a full sort on every live update. Filters and wallet changes affect the limit immediately. Find and Skip change visibility only.

Keep buyer profiles separate from purchase candidates. A withdrawn row can have a cheaper replacement. Use its verified price for comparison without promoting a stale row to an offer. A partial check can supply a lower price. Only a complete check for that exact roll clears the prior evidence. Recheck substitutions when opening and confirming a purchase review.

## Trade-offs and checks

A static guide misses items between brackets. Weights alone can match a common stat on many items. Neither can replace exact sales, and a regional base rate cannot distinguish suffixes. A buyer-specific warning leaves the price intact while showing the competition.

The catalog adds bundled data. The optional adapter caches eligible models per scan or search. A model change or delayed item load may require another search. There is no network request or saved data migration.

Verify [coverage](../../src/dottrader/src/Integrations/GearCatalog.test.lua), [buyer comparisons](../../src/dottrader/src/Valuation/GearAlternatives.test.lua), [limits](../../src/dottrader/src/Valuation/GearDemand.test.lua) and [live checks](../../src/dottrader/src/Application/Scanner.gear.wow.test.lua). Run the [browser stories](../../src/dottrader/tests/functional/recommendations.spec.ts) and repeat the [client checks](../dottrader/IMPLEMENTATION-MATRIX.md) on Forever. Removing the optional provider leaves catalog matches intact. Reverting the feature keeps the ledger readable.
