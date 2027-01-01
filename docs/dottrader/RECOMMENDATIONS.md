# Which listing should I buy?

The trader needs a decision while the listing is still available. The [video at 9m38s](https://youtu.be/HNIcYHuO3I0?t=578) keeps the purchase price, resale price, gain and sale evidence together.
dottrader already compares observed prices. Its earlier guide covered 78 rolls and left the player to decide how much to bid. A high historical return could hide expensive alternatives or repeated expiries.

## Model

| Question | Evidence | Limit |
|---|---|---|
| Who might buy it? | Exact equipment picks and alternatives by level and build. Calculated suitability for other buyers. | A guide is silent about local prices. A stat match cannot establish best in slot. |
| What would compete? | Other available rolls of the same item, especially cheaper substitutes for the same build. | Only another identical roll can directly cap the relist price. |
| What could I get back? | Exact sales first, then the existing [price evidence](PRICING.md). Apply the current cut, competition and any modeled expiry loss. | An asking price is conditional. The TSM rate applies to the base item. |
| How much can I pay? | Positive net gain at the selected return, buy cap and available cash after a known deposit. | An unknown price or fee gives no ceiling. A missing deposit limits confidence. |

~~~mermaid
flowchart LR
    Key[Exact item and bonus] --> Catalog[Guide builds]
    Link[Linked stats and equip level] --> Fit[Eligible builds and level weights]
    Catalog --> Buyers[Buyer evidence]
    Fit --> Buyers
    Copies[Identical copies] --> Price[Resale target]
    Sales[Sales or asking evidence] --> Price
    Price --> Proceeds[Net proceeds and expiry risk]
    Proceeds --> Limit[Maximum bid at selected return]
    Cash[Cash, deposit and filters] --> Limit
    Buyers --> Action[Verdict and reason]
    Limit --> Action
    Other[Competing rolls and freshness] --> Action
    Action --> Views[Queue, detail, tooltip and chat]
~~~

### Two independent sources of buyer evidence

1. Match the exact item and bonus against a bundled snapshot. Keep the equip requirement separate from the guide level. Keep normal and Tier 1 recommendations distinct. Preserve all buyer associations even when the panel shows a short summary.
2. Use the optional [Forever Leveling BiS API](https://github.com/thunder426/ForeverLevelingBiS-API) for the weights of eligible builds at the item's equip level. Read the actual linked stats. A base item, an unequippable piece, incomplete item data or a missing model cannot establish a fit. Keep calculated fits separate from guide entries. Do not compare raw scores between specs or translate points into copper.
3. Keep the add-on usable without either external pricing or weights. No live web requests or copied third-party weight tables. Scope expensive lookups to a scan or search. Preserve the live scan budget.

### Purchase decision

Start with the same proceeds the player sees in the gain column. In copper, let `R = buyout + net gain`.
For minimum return `r` percent, the most the player can pay is `min(R − 1, floor(100 × R / (100 + r)))`.
Limit that amount to a positive user buy cap and the wallet less the last known deposit. Clamp negative results to zero. Reserve the deposit once. The expiry estimate already includes its loss on expiry.

If no target exists on a faction market, reverse the calculation. Take the larger of one copper of gain or the requested percentage gain, rounded up. Add the cost, divide by 0.95 and round up again. Show this as the required sale if the first post sells. Leave the relist estimate and buy limit empty.

| Verdict | Rule |
|---|---|
| Pass | Loss, exceeded price or return limit, insufficient funds, or zero sales in at least five resolved 24-hour posts. |
| Watch | No supported price, unknown cut, insufficient sales for the chosen filter, a lone optimistic seller or significant substitution risk. |
| Check | Positive lead with provisional supply, weak turnover evidence, a calculated fit or a conditional target. State the missing evidence. |
| Buy | Positive return within limits, a sourced buyer, an exact sale median, a positive modeled 24-hour exit with at least half sold, known cash and deposit, and complete competition evidence. |

Show the strongest actionable leads first. Keep the price and full reason available in detail. Compare must retain every sibling, including unsupported rolls. A verified cheaper copy can lower an estimate during a partial check. Missing rows cannot prove an auction disappeared. Never open an unchanged purchase review after new material competition. Only **Confirm Buy** submits a transaction.

## Moving between one decision and the full queue

An empty auction window starts with the player's goal. Gear leads to an appraisal, vendor bargains lead to merchant returns and sales lead to the history. With a listing selected, the player first needs the purchase cost, a defensible resale estimate and the gain after costs. Put the most important objection beside the reason to buy. Keep the supporting records in the tooltip.

The list and card share one selection, one set of filters and one price check. A live scan keeps a visible appraisal steady while the list can still reorder. When a player selects a row, follow that exact offer through updates. If it disappears, require a new check for its replacement.

| Player action | Expected result |
|---|---|
| Choose **Appraise** or double-click a suffix row | Show the selected offer without a search, a purchase review or a bid. |
| Choose **Compare rolls** | Include the other suffixes on this item, even outside the deal filters. Scale buyouts and resale marks together on each page. Omit unknown marks. |
| Choose **Back to list** from the comparison | Restore the original list, filters and selection when the offer still exists. |
| Choose **Check price** | Request a live quote. Offer **Review buy** while the quote remains valid. Check the quote again on click. |
| Choose **Pass** | Hide this roll. Allow **Restore passed** even when the last offer is gone. |

## Acceptance cases

- At 60% minimum return, a 3g resale after a 5% cut supports **1g 78s 12c** before other limits. At a 1g buyout that would earn 1g 85s if sold. A second identical 1g copy makes it a 5s loss.
- At 1g 27s 97c with no estimate, show Watch. A 60% return would require a sale of at least 2g 15s 54c. A guide pick cannot create a resale price. A different suffix at the same price cannot turn into the selected roll.
- A cheaper Magic wand is a competing option. Keep the Shadow target intact. When checked supply changes, update the reason in the panel and chat.
- A model-only match can surface a listing between guide levels. It must never acquire a BiS label, change a sale record or cause an automated purchase.
- A new balance or filter must change the maximum and verdict together. Changing the selected row must not retain the previous buyer or price.
