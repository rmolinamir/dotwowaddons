# Which listing is worth checking next?

A player at the auctioneer needs a short list of plausible flips before other buyers take them.
The decision is whether to check a specific listing, how much cash it ties up and what could make it lose money.
The player buys and resells the **same** roll. A weak roll helps establish the ordinary price of the item.
The opportunity is a desirable roll that the seller priced like an ordinary one.

## What we missed

| Evidence | Previous behavior | Required decision |
|---|---|---|
| [Wand example](https://youtu.be/HNIcYHuO3I0?t=274) and [armor chart](https://youtu.be/HNIcYHuO3I0?t=265) | Each variant had its own history. An armor premium appeared only as context with TSM. | Compare all rolls of the base item. Compare the same suffix on other items of the same armor type, or wands with other wands. |
| [How the author learned premiums](https://youtu.be/HNIcYHuO3I0?t=581) | Three sales of this exact roll were necessary to show any margin. | Rank first-scan leads separately from sale-backed estimates. Never copy the outdated chart as a price feed. |
| [Reader reports and the author’s reply](https://www.reddit.com/r/woweconomy/comments/1ytgr82/flipping_1s_to_1000g_in_one_week/) | Asking prices alone cannot show demand. | Some buyers value particular stats. The author mentions pre-raid timing. The author also sold a piece to a merchant at a loss after a week. Show observed sales separately from asks. |
| [Recheck and skip](https://youtu.be/HNIcYHuO3I0?t=578) | An off-screen scan kept the whole list and purchase controls unavailable until completion. Failed checks left stale rows. | Publish early, preserve selection, recheck the listing and competition, retire confirmed misses. |
| [Boots and leggings](https://youtu.be/HNIcYHuO3I0?t=297) | Large gross spreads can look attractive despite listing costs. | Identify conditional returns. Account for lost deposits with resolved outcomes where available. Check posting cash separately. |

The video gives no reproducible formula, source of all sales or guarantee of sell-through.
Its visible queue is evidence for the workflow. It does not establish that an auction disappearing means it sold.

## Decide with the evidence available

1. Group eligible single-item listings by market, base ID and exact variant. Keep the lowest and the next competing copy, including equal prices.
2. Compare the cheapest offer for each distinct sibling. Each roll gets one vote. Exclude the candidate from its own baseline.
3. Look for a premium for the same suffix across comparable base items. Normalize each observation by that item's ordinary price. Keep armor types and wands separate and exclude the candidate's base item. Show the source and sample size. A premium in posted prices measures seller expectations. It cannot establish popularity.
4. Prefer the exact sale median with three sales. Keep the existing 24-hour exit estimate when supported. With sparse history, use labeled comparisons such as prior daily lows, peer premiums or the next exact listing. Keep base references and speculative targets separate from recorded sales.
5. Limit a proposed resale price by the next competing copy. Subtract the faction cut and acquisition cost. Only show a positive opportunity if the remaining spread clears the player's thresholds. Suppress unknown fees. Treat the displayed margin as conditional on a sale.
6. Put useful candidates first. Allow a first scan with zero required sales. A positive sales minimum still requires actual sales. Keep unsupported variants available for inspection without implying a profit.

For example, a tunic of the Whale and a tunic of Intellect both cost 1g 27s 97c in the player's screenshot.
That tie alone cannot tell which one to buy. A single expensive Holy Wrath listing does not set the value of either tunic.
If comparable cloth items consistently show an Intellect premium, check that tunic first.
If a second Intellect copy is equally cheap, buying one leaves a competitor at cost. Skip that spread.

## Time matters

~~~mermaid
flowchart LR
  Request --> Wait[Wait for server data]
  Wait --> Batch[Process a batch]
  Batch --> Preview[Publish provisional deals]
  Preview --> Batch
  Preview --> Check[Player checks live listing]
  Check --> Gone[Remove verified miss]
  Check --> Unknown[Keep uncertain result]
  Check --> Review[Review exact auction]
  Review --> Confirm[Player confirms]
  Batch --> Complete[Replace completed snapshot]
~~~

Blizzard controls when replication data arrives. Show useful results during local processing, before the full snapshot completes.
Check and Buy must work on early results. Preserve the selection during updates and never change the target of a pending review.
A fresh query can pause processing. Stop discards provisional data. Close clears pending actions.
Only complete scans feed retained comparisons. A confirmed purchase or removal must survive later batches.

A failed transaction alone proves nothing about supply. Remove an offer only after a complete, matching live lookup proves the offer is gone.
A timeout, partial result or funds error leaves the outcome unknown. Never substitute another auction or retry a purchase.
Shift-click on a result sends its name to Blizzard's search when the auction house is open. It must never place a bid.

## How to judge the change

- A fresh profile without TSM can see a reason to check a bargain and the evidence behind it. Thousands of unrelated rows stay out of the way.
- The first useful row appears before the last batch. A user can check it and back out without spending.
- Adding an equal competitor removes an apparent premium. A late event cannot purchase a different auction.
- Compare realized receipts less purchase costs, lost deposits and fees over equal play time. Report unsold inventory and tied-up cash separately.
