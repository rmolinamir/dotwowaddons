# 0007 · Show deals while the player can still act

Accepted · 2026-12-27 · [Decision model](../dottrader/DEAL-MODEL.md) · [Calculation rules](../dottrader/PRICING.md#how-a-first-scan-can-suggest-a-flip)

This record supersedes the restriction of listing evidence to discounts in [0003](0003-market-evidence.md).
It changes when a player can review a scan in [0004](0004-trade-authority.md).
The evidence types, market isolation and requirement for a separate confirmation still apply.

## Problem

A player’s first scan returned 13,877 rows and zero matches. Lowering the minimum return did nothing.
Every estimate required three sales of the exact variant. The player had to buy items before the tool could help choose one.
Meanwhile the scanner kept the entire queue out of reach until the last valuation finished.

## Decision

Publish provisional results after the first batch. Limit later repaints and merge changed rows into the existing ranking.
Keep the player’s explicit selection, price and skipped items stable across batches.
Leave the default minimum sale count at zero. Show only qualifying suffix deals in the scan until the player chooses **All rolls**.
Label each estimate with its source. A player who requires three exact sales can still set that minimum.

~~~mermaid
flowchart TD
    Server[Server snapshot] --> Feed[Read and price a batch]
    Feed --> Live[Provisional ranked offers]
    Live -->|More rows| Feed
    Feed -->|Last batch| Commit[Save daily lows and replace snapshot]
    Live -->|Stop| Restore[Restore previous view]
    Live --> Check[Check selected listing]
    Commit --> Check
    Check -->|Incomplete| Keep[Keep offer unverified]
    Check -->|Complete miss| Drop[Remove and recalculate]
    Check -->|Exact terms| Review[Show review]
    Review -->|Confirm and validate| Submit[Submit once]
    Submit -->|Gear request rejected| Check
~~~

A fresh lookup pauses local batches. The panel can lag a batch behind the in-memory list.
Reject a stale selection before it can replace a cheaper offer.
Use the exact item key returned by Blizzard where possible. A guessed key cannot by itself establish absence.
A timeout must never count as a purchase or a sale. A failed gear request can trigger one read-only check.
Only the player can start a new purchase.

## Costs and alternatives

A full snapshot takes time to arrive. A local preview shortens the wait after that point.
Incomplete comparisons can change as new sellers appear. Check the actual listing and competing copies before spending.
Rescan only on request. Other add-ons share the auction house throttle.

The preview requires extra memory while an older snapshot exists. This lets **Stop** discard partial history.
Confirmed purchases and proven misses update both views. The scanner never infers a sale from a missing listing.

A fixed table of good suffixes ages as classes, supply and raid schedules change.
Compare relative prices within one gear type instead. Keep these estimates below exact sale evidence in the ranking.
A similar item’s asking price cannot establish demand. An isolated competing copy is the weakest comparison.

## Verification and rollback

- [Comparison tests](../../src/dottrader/src/Valuation/Comparisons.test.lua) cover duplicates, exclusion of the candidate and the competing price cap.
- [Live scan tests](../../src/dottrader/src/Application/LiveScan.wow.test.lua) cover stale clicks, confirmation and removal.
- [Scan feed tests](../../src/dottrader/src/Application/ScanFeed.wow.test.lua) cover late data, partial history and repricing.
- [Browser stories](../../src/dottrader/tests/functional/) use simulated listings. Check auction keys, protected calls, timing and Shift-click in Forever.

Existing sales keep their exact keys. New sales can carry an optional localized gear group even without a TSM price.
Older records without that field remain valid. Restore the prior add-on folder to roll back.
Changing the installed files cannot reverse completed trades.
