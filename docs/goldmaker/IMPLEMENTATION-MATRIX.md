# Forever implementation and test status

| Requirement | Implementation | Evidence and remaining checks |
|---|---|---|
| REQ-001 | goldmaker.toc and Main.lua | Lua 5.1.5 mock load, event handling and close passed. Client load pending. |
| REQ-002 | Vendor.lua and Main.lua | tests/goldmaker/run.lua passed for positive, break-even, negative, bid-only, missing data, own auctions and best result. Confirm real quantity and price units in game. |
| REQ-003 | History.lua, Suffix.lua, Main.lua | Lua 5.1.5 tests passed for Forever links, separate variants, sale thresholds, expiry, duplicate scans, TSM mocks and AuctionDB compatibility. Client and reload checks pending. |
| REQ-004 | Planned after REQ-003 | Model lost deposits and available cash. Leave trading actions in existing tools. |
| REQ-005 | Interface/Panel.lua and PanelState.lua | Simulated widgets passed filtering, paging, sale entry and undo, background changes, cleanup and reuse. Live rendering pending. |
| REQ-006 | Market/Replication.lua and Application/Scanner.lua | Lua tests cover zero-based replication, ranking, cold item data, stop, cooldown, timeout and price confirmation. Confirm server behavior in Forever. |

## Scan design

The [Forever API declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) specify `ReplicateItems` for a full snapshot. Only a player clicking **Check** triggers an individual query. The [AuctionDB scanner](https://github.com/mooreatv/AuctionDB/blob/HEAD/AuctionDB/Scan.lua) provides a reference for indexing, ownership and cooldown. The [older Auctionator scanner](https://github.com/Wetxius/Auctionator/blob/HEAD/AuctionatorScanFull.lua) illustrates separating a request from processing. [LibTSMReactive](https://github.com/TradeSkillMaster/LibTSMReactive/blob/main/Source/UIManager.lua) illustrates separating state from frame construction. No runtime dependency is required.

In the live client, check for a replication response, compare a known vendor value and verify owner flags. Confirm that a competing auction at another price or with another suffix fails the price check. Repeat with the preferred auction add-ons enabled to check shared search behavior and throttling.

## Browser check on 2026-12-26

`make functional` passed in Chromium on Linux with UIForever 1.60.1.71542, interface 16001, 2560 × 1440 at UI scale 0.64. A fresh profile loaded the packaged add-on alone and showed the empty search prompt. A separate fixture supplied sample listings, reference prices and sales. The launcher test uses a simulated 800 × 538 frame based on [Blizzard’s frame definition](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseFrame.xml). The browser checked the launcher, suffix estimates, paging, skip, refresh, vendor results, recording and undoing a sale, starting a mixed-item scan, checking a buyout, switching back to the last search and closing the panel. UIForever reported zero errors and zero missing APIs during those checks. The simulator could not verify live auction access or real provider data.

## Source evidence

The local index covers [Forever 1.60.1.71427](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f). It declares the vendor sell price as return 11 of C_Item.GetItemInfo. The newer [1.60.1.71619 snapshot](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/version.txt) also declares the [auction events and item result getters](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua). Interface 16001 is inferred from 1.60.1. Declarations alone cannot confirm live access.

## Next client check

No Forever client was available in this Linux workspace. Run `/run print(GetBuildInfo())` and record the fourth value. Follow the README with other auction add-ons disabled. Compare a known item with its vendor tooltip and total buyout, then close the auction house and verify the command prompts for a new search. Repeat with other add-ons enabled to check for background searches. The panel and slash commands use English. Filters last for the session.


## In-game checks

1. Search two variants of one item and verify their links and auction house in game. Run `/goldmaker suffix` twice. Check again after a reload and the next UTC day.
2. With AuctionDB history, compare prior days for the same suffix. With TSM data, compare base DBMarket and regional sale rate. Disable both and confirm local counts persist.
3. Verify whether the client supplies a sold row with a link and equal bid and buyout. Check repeated updates count it once. Check that a cancellation adds no sale.
4. Verify faction and neutral houses stay separate. Review a manual sale, undo it, and confirm the count returns to its previous value.

For an offline AuctionDB compatibility run, supply the path to its History.lua as the first argument to tests/goldmaker/run.lua. This uses real decoding code with synthetic saved points.


## Native panel review

Open the auction house, click goldmaker, move the window and check the three tabs at normal and reduced UI scale. Check coin spacing, long suffix links, hover tooltips, keyboard focus, closing during an edit and reopening after a search. Compare an identical item in chat and the panel. Test with no providers, TSM alone and AHDB alone. Record build and screenshots. No client screenshot has been captured yet.

The [Forever SharedXML manifest](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_SharedXML/Blizzard_SharedXML.toc) includes Backdrop and the family panel templates. Actual client loading still needs confirmation. The implementation uses a fixed row pool and a single pending frame update. See [TSM's UI manager](https://github.com/TradeSkillMaster/LibTSMReactive/blob/main/Source/UIManager.lua) and [object pool](https://github.com/TradeSkillMaster/LibTSMUtil/blob/main/Source/BaseType/ObjectPool.lua) for related patterns.
