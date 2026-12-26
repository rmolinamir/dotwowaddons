# goldmaker research and requirements

[Auctioneer Salary's video](https://youtu.be/HNIcYHuO3I0) shows ForeverSniper. The creator describes the approach at [9:32](https://youtu.be/HNIcYHuO3I0?t=572). The timestamped auto-captions and stills are local research material excluded from Git and the release. Captions can mishear item names.

| Evidence | Design implication |
|---|---|
| [1:25 vendor trade](https://youtu.be/HNIcYHuO3I0?t=85) | The creator spends 98 copper across four items and gets 102 back. Even a four-copper gain matters early. |
| [4:28 suffix chart](https://youtu.be/HNIcYHuO3I0?t=268) | The same suffix can carry different premiums by armor type. The chart calls its own December 2026 figures outdated. |
| [4:48 candidate](https://youtu.be/HNIcYHuO3I0?t=288), [4:56 queue](https://youtu.be/HNIcYHuO3I0?t=296), [9:38 recheck](https://youtu.be/HNIcYHuO3I0?t=578) | Show buyout, expected resale, profit after fees, and sales evidence together. Recheck availability before spending. |
| [5:24 posting](https://youtu.be/HNIcYHuO3I0?t=324), [9:54 posting with cost](https://youtu.be/HNIcYHuO3I0?t=594) | Show the deposit separately. A profitable purchase can leave too little cash to list it. Unknown purchase cost must stay unknown. |
| [7:20 wand sale](https://youtu.be/HNIcYHuO3I0?t=440) | The pictured 34g 81s 10c already includes the deduction. Subtracting the 6g 50s 99c cost leaves 28g 30s 11c before any lost deposits. |

## Scope

- **REQ-001** Load on Forever and check the latest individual item search on request. Clear the selection when the auction house closes.
- **REQ-002** Rank positive vendor profit in copper. Multiply vendor value by quantity and subtract the total buyout once. Skip bids, account-owned items and missing prices. Leave trading to the player.
- **REQ-003** Preserve the exact item link and distinguish suffixes on the same base item. Track asking prices separately from confirmed sales. Start with player-recorded sales and show sample size. Withhold estimates when evidence is insufficient. The video gives no reproducible formula or sales feed.
- **REQ-004** Show how fees, expired listings, deposits and available cash change expected returns. Show the transaction total and obtain explicit player confirmation for each action.

- **REQ-005** Review the latest results without chat, filter variants and correct missed sales. Keep prices consistent with slash commands.

- **REQ-006** Request a full auction snapshot on demand. Rank gear across items, support stopping the scan and check one selected buyout against a fresh item search. The player chooses whether to proceed.

- **REQ-007** Bind a gear purchase to the reviewed auction ID and amount. For commodities bind the server quote to item, quantity, unit and total prices. Require a separate click and record only confirmed purchases.
- **REQ-008** Show optional TSM market and material estimates, personal cost history, bag listing suggestions and active buyout cancellation. Require review before posting or canceling.
- **REQ-009** Weight a suffix sale against a merchant sale after expiration when enough confirmed 24-hour outcomes exist. Keep the median sale price and show the observed fraction, prior deposit and break-even buyout. Label estimates that assume a sale. See the [feature ranking](OPPORTUNITIES.md).

- **REQ-010** Show the three lowest commodity prices and quantities, seven complete days of confirmed local sales and optional regional volume. Keep the quantity shortcut separate from quoting and confirmation.

## Product scope

goldmaker answers “What can I earn, what will it cost and how good is the evidence?” Future opportunities include crafting for a vendor, comparing disenchanting with direct resale and measuring gold per hour from gathering. Each needs its own inputs and evidence. An auction listing is only one possible source of cost.

| Module | Owns | Keeps separate |
|---|---|---|
| Market | Item identity, observed asks, owned sales, manual corrections, market scope and retention | Estimates and presentation |
| Integrations | Optional AuctionDB and TSM access, Blizzard trading and item information, provider failure handling | Local sale records |
| Valuation | Vendor profit, historical medians, estimated margin and ranking | WoW event handling and chat |
| Application | Select one listing per variant and assemble ranked results for any user interface | Rendering and chat formatting |
| Interface | Native panel, presentation model and slash commands | Persistence and third-party calls |
| Main.lua | Game events and the current search context | Strategy decisions |

For a new earning method, first state the unit of comparison, costs and evidence required. Keep calculations testable with plain Lua values. Only add market dependencies when needed. For example, crafting to vendor needs ingredient quantities, opportunity costs, output count and guaranteed vendor value. It does not require a resale estimate.
