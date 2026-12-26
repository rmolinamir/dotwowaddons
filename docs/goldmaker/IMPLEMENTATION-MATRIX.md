# Forever implementation and test status

| Requirement | Implementation | Evidence and remaining checks |
|---|---|---|
| REQ-001 | goldmaker.toc and Main.lua | Lua 5.1.5 mock load, event handling and close passed. Client load pending. |
| REQ-002 | Vendor.lua and Main.lua | `make test ADDON=goldmaker` passed for positive, break-even, negative, bid-only, missing data, own auctions and best result. Confirm real quantity and price units in game. |
| REQ-003 | History.lua, Suffix.lua, Main.lua | Lua 5.1.5 tests passed for Forever links, separate variants, sale thresholds, expiry, duplicate scans, TSM mocks and AuctionDB compatibility. Client and reload checks pending. |
| REQ-004 | Trading.lua, TradeReview.lua | Deposit, insufficient funds, fee changes, expiry and cancellation handling use simulated game events. |
| REQ-005 | Interface/Panel.lua and PanelState.lua | Simulated widgets passed filtering, paging, sale entry and undo, background changes, cleanup and reuse. Live rendering pending. |
| REQ-006 | Integrations/Replication.lua and Application/Scanner.lua | Lua tests cover zero-based replication, ranking, cold item data, stop, cooldown, timeout and price confirmation. Confirm server behavior in Forever. |

## Trading and pricing checks

The video shows the controls. The author does not disclose the underlying pricing feed or implementation. The workflow targets the visible controls. Each transaction needs explicit confirmation. The mouse wheel only moves selection. There is no automatic checkout or private sales feed.

| Workflow | Automated evidence | Still needs a live client |
|---|---|---|
| REQ-007 | Trading tests cover changed gear ID, price, variant, ownership, quantity, funds, inactivity, duplicate clicks, error responses and expired commodity quotes. | Verify restricted calls and event order, including any additional Blizzard dialogs. |
| REQ-008 | Pricing tests cover market, material, sale and hourly estimates. Trading tests cover moved items, changed deposits, posting warnings and fee changes. | Check bag eligibility, deposit durations, account listings and coexistence with other auction windows. |
| REQ-009 | Exit and ledger tests cover deposit loss, ignored cancellations, age, duration, sample size, ranking and ROI. | Verify owned rows and expiration events across reloads. |
| REQ-010 | Materials tests cover aggregation across batches, partial stacks, missing providers, quantity limits, ownership scope, exact prices and search. | Verify live replicate prices, owned commodity totals, partial fills and TSM regional data. |

The [Forever auction frame](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseFrame.lua) passes the reviewed buyout and auction ID to `PlaceBid`. Goldmaker isolates the actual client calls in `Integrations/Trading.lua`. The simulator injects a replacement. No browser test spends player gold.

## Scan design

The [Forever API declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) specify `ReplicateItems` for a full snapshot. A gear check or purchase review can request an individual query. The [AuctionDB scanner](https://github.com/mooreatv/AuctionDB/blob/HEAD/AuctionDB/Scan.lua) provides a reference for indexing, ownership and cooldown. The [older Auctionator scanner](https://github.com/Wetxius/Auctionator/blob/HEAD/AuctionatorScanFull.lua) illustrates separating a request from processing. [LibTSMReactive](https://github.com/TradeSkillMaster/LibTSMReactive/blob/main/Source/UIManager.lua) illustrates separating state from frame construction. No runtime dependency is required.

In the live client, check for a replication response, compare a known vendor value and verify owner flags. Confirm that a competing auction at another price or with another suffix fails the price check. Repeat with the preferred auction add-ons enabled to check shared search behavior and throttling.

## Browser check on 2026-12-26

`make functional` passed in Chromium on Linux with UIForever 1.60.1.71542, interface 16001, 2560 × 1440 at UI scale 0.64. A fresh profile loaded the packaged add-on alone and showed the empty search prompt. A separate fixture supplied sample listings, reference prices and sales. The launcher test uses a simulated 800 × 538 frame based on [Blizzard’s frame definition](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseFrame.xml). The browser checked the launcher, suffix estimates, paging, skip, refresh, vendor results, recording and undoing a sale, starting a mixed-item scan, checking a buyout, switching back to the last search and closing the panel. The fixture also exercised backing out of a review, confirming a gear purchase, buying a commodity, reviewing disenchant estimates, posting a bag item and canceling it. UIForever reported zero errors and zero missing APIs during those checks. The simulator could not verify live auction access or real provider data.

## Source evidence

The local index covers [Forever 1.60.1.71427](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f). It declares the vendor sell price as return 11 of C_Item.GetItemInfo. The newer [1.60.1.71619 snapshot](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/version.txt) also declares the [auction events and item result getters](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua). Interface 16001 is inferred from 1.60.1. Declarations alone cannot confirm live access.

## Next client check

No Forever client was available in this Linux workspace. Run `/run print(GetBuildInfo())` and record the fourth value. Follow the README with other auction add-ons disabled. Compare a known item with its vendor tooltip and total buyout, then close the auction house and verify the command prompts for a new search. Repeat with other add-ons enabled to check for background searches. The panel and slash commands use English. Filters last for the session.


## In-game checks

1. Search two variants of one item and verify their links and auction house in game. Run `/goldmaker suffix` twice. Check again after a reload and the next UTC day.
2. With AuctionDB history, compare prior days for the same suffix. With TSM data, compare base DBMarket and regional sale rate. Disable both and confirm local counts persist.
3. Verify whether the client supplies a sold row with a link and equal bid and buyout. Check repeated updates count it once. Check that a cancellation adds no sale.
4. Verify faction and neutral houses stay separate. Review a manual sale, undo it, and confirm the count returns to its previous value.

For an offline AuctionDB compatibility run, run `AUCTIONDB_HISTORY=/path/to/History.lua make test ADDON=goldmaker SUITE=auctiondb`. This uses real decoding code with synthetic saved points.


## Live transaction checks

Start with **Back** in the review dialog. Confirm that no money changes hands. Check that closing the auction house clears a pending review. Use an inexpensive listing only if you intend to spend the displayed amount. Check the item, amount, balance and mailbox before recording a purchase as verified. Compare a commodity quote with the default UI. If another tool changes the quote, restart the review. Check bag eligibility, the displayed deposit at each duration and Blizzard's posting warnings. Confirm a cancellation only if you accept the fee and forfeited deposit.

## Native panel review

Open the auction house, click goldmaker, move the window and check all tabs at normal and reduced UI scale. Check coin spacing, long suffix links, hover tooltips, keyboard focus, closing during an edit and reopening after a search. Compare an identical item in chat and the panel. Test with no providers, TSM alone and AHDB alone. Record build and screenshots. No client screenshot has been captured yet.

The [Forever SharedXML manifest](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_SharedXML/Blizzard_SharedXML.toc) includes Backdrop and the family panel templates. Actual client loading still needs confirmation. The implementation uses a fixed row pool and a single pending frame update. See [TSM's UI manager](https://github.com/TradeSkillMaster/LibTSMReactive/blob/main/Source/UIManager.lua) and [object pool](https://github.com/TradeSkillMaster/LibTSMUtil/blob/main/Source/BaseType/ObjectPool.lua) for related patterns.

## Cleanup regression checks

The Lua suites replay two identical items posted out of order, an unrelated creation event, a delayed matching owned auction, ambiguous IDs, stale quote prices and scan status after a purchase. The TypeScript browser test checks review labels, backing out of a post, deposit and total fields, and the selected auction ID before canceling. The simulator has no authority to submit a real trade.

## Materials browser check

UIForever 1.60.1.71542 passed the Chromium run with simulated auctions, providers and trades. Four Linen Cloth stacks produced three price levels. Filtering by item ID 2589 removed Wool Cloth. With 35 tracked units over seven days, **Use 1 day** populated five units. The review showed five at 25 copper. Confirmation raised the bought count from one to six and spending from 30 silver to 31 silver 25 copper. Posting, backing out, confirming and canceling still worked. Live price feeds, partial fills and ownership updates remain in-game checks.

## Merchant resale

The [Forever merchant UI](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_UIPanels_Game/Vanilla/MerchantFrame.lua#L617-L625) uses separate methods for stock and buybacks.
The adapter reads [merchant data](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/MerchantFrameDocumentation.lua) and the binding type.
Lua tests cover stock eligibility, recipe prices, scan age, fees and market isolation.
UIForever renders the estimate with fake stock. It bypasses the live merchant hook.

In Forever, compare a bundle price with the tooltip and chat. Check a limited recipe and a sold out slot.
Switch to buyback and confirm the estimate disappears. Check a reload and a neutral scan.
