# Forever requirements and test status

Use this table to identify what a test proves and what still needs a live Forever client.
See [code boundaries](../adr/0002-dottrader-boundaries.md) for ownership and [test isolation](../adr/0005-test-isolation.md) for the simulator limits.

| ID | Player requirement | Automated evidence | Check in Forever |
|---|---|---|---|
| REQ-001 | Read the latest item search on request. Clear selection on close. | Mock load, events and close | Load the packaged add-on and reopen the auction house. |
| REQ-002 | Rank positive merchant returns. Multiply unit value by quantity, then subtract total buyout once. | Bids, account ownership, missing prices and break-even cases | Verify quantity and price units. |
| REQ-003 | Separate variants, asks and confirmed sales. Show sample size and withhold unsupported estimates. | Link keys, expiry, duplicate scans and provider mocks | Check persistence after reload. |
| REQ-004 | Show total cost, funds, fees and deposit risk before confirmation. | Insufficient funds, changed fees and cancellations | Compare the displayed total with Blizzard’s review. |
| REQ-005 | Filter variants and correct missed sales without chat. Keep both interfaces consistent. | Paging, edits, undo and background changes | Compare the panel and commands. |
| REQ-006 | Scan on request, rank gear, stop processing and recheck a selected buyout. | Zero-based replication, cold cache, timeout and cooldown | Verify owner flags and competing offers. |
| REQ-007 | Confirm each auction ID or commodity quote separately. Record only confirmed purchases. | Price, quantity, ownership, expired quotes and duplicate clicks | Verify restricted calls, event order and extra dialogs. |
| REQ-008 | Show optional TSM estimates, tracked cost and bag suggestions. Review posts and cancellations. | Moved items, deposits, posting warnings and fee changes | Check bag eligibility, durations and active auctions. |
| REQ-009 | Compare a suffix sale with a merchant exit after one expired 24-hour post. Show sample size, median, deposit and break-even cost. | Expiry, cancellations, ranking and sample thresholds | Verify outcomes across reloads. |
| REQ-010 | Show three commodity price levels, seven days of local sales and optional regional volume. Keep quantity selection separate from buying. | Partial stacks, provider absence, quantity limits and filters | Verify partial fills and TSM volume. |
| REQ-011 | Estimate resale for one merchant bundle using a recent faction ask. | Binding, token costs, recipe prices and stock | Verify the purchase tooltip and buyback tab. |
| REQ-012 | Show both market asks and ages for the same variant. | Missing, stale and mismatched scans, row reuse and simulated hover | Identify each auctioneer and compare both prices. |
| REQ-013 | Find a suffix lead without history and compare all rolls of that item. | Peer and sibling medians, duplicate copies, gear groups, filters, Compare and Find | Check localized names and compare a known item with Blizzard’s list. |
| REQ-014 | Check and review a deal before scan completion. Keep the last complete scan on Stop. | First-batch review in UIForever, stale clicks, cold merchant data, selection and saved lows | Verify input remains responsive on a large market. |
| REQ-015 | Retire only verified misses. Leave a rejected purchase unconfirmed. | Exact keys, incomplete searches, new competition, rechecks and stale events | Check ownership flags, error events and other add-ons sharing the throttle. |
| REQ-016 | Open Buy from the heading or a result and search by base name. | View in Buy, Shift-click, bag forwarding, stack split, chat, busy search and absent frame | Check active Buy filters, localized item names and modified clicks from bags. |
| REQ-017 | Fit the dottrader tab beside Auctions and keep the native tabs usable. | UIForever compares width, height, top edge and spacing before and after selection. Lua tests cover reopen, shared anchors, the parked frame and review dismissal. | Switch between Buy, Sell, Auctions and dottrader at two UI scales. Repeat with TSM and check longer labels in other locales. |
| REQ-018 | Cap the resale of gear by competing copies in Suffix and Dip Watch. | Equal copies, ordinary gear, changing competition during review, live and complete scans, one browser story | Compare two identical rolls. Recheck after another seller changes the lowest price. |
| REQ-019 | Attribute sold posts to the matching item and full quantity once. | Immediate and later sales, reversed events, wrong roll, partial fills and duplicates | Compare owned sale totals and status with auction mail, including a quick sale. |
| REQ-020 | Sort by sale rate within price tiers and explain rejected rolls. | Unknown, zero and positive rates, optional TSM, live updates, chat and a browser story | Compare two suffixes of one item with TSM on and off. Verify the local sample for this character. |
| REQ-021 | Carry the reviewed gear price into Post. Keep suggested price and minimum profitable unit price separate. | Confirmed plan, stale price, deposit shortfall, cheaper copy, losses, stack rounding and a buy-to-post browser story | Collect mail with an existing copy in bags. Check the historical and actual deposits. |
| REQ-022 | Keep whole-lot costs with the right inventory. | Existing GUIDs, equal and unequal lots, partial returns, reordering, repeated expirations, cancellations and unknown fees | Split a stack and compare a canceled listing with auction mail and the ledger. |
| REQ-023 | Refresh one commodity across Materials, Vendor and Dip Watch. Keep the last purchase available for a second check. | Duplicate and partial pages, missing ownership, stale scans, changed prices, changed totals, selection, timeout and browser stories for Stop and empty lists | Check an item with many price levels. Repeat after a small purchase and with another auction add-on running. |
| REQ-024 | Preview an affordable 33% of the first level, rounded up. | Fixed level, cash, input limit and browser review | Check projected units left and total against the live quote. |
| REQ-025 | Rank Vendor returns by the cash and supply available. Fill a maximum affordable order on request. | One-silver browser example, incremental ranks, chat, changed cash, partial budget, unknown balance and manual selection | Compare the displayed balance, auction quote, mailed items and actual merchant payout. |
| REQ-026 | Recheck a confirmed Vendor material after collecting mail. Keep supply and quotes out of the return shortcut. | Character, realm, market, reload, mismatched receipt, cooldown, older asks, partial response and the merchant trip browser story | Sell a purchase, return during cooldown, verify the new price and quantity with Buy. Repeat after a reload. |
| REQ-027 | Show profit at the remaining material price and identify stock below the profitable price. Use checked prices in Post. | Partial and full orders in UIForever, batch rounding, missing prices, provisional rows, stock changes during a quote, Post and chat regressions | Compare a partial quantity and all units at the low with Buy. Use Back. After a real purchase, check stock again and compare the Post suggestion and actual fees. |
| REQ-028 | Check competing stock for a bag stack during the full scan cooldown. | UI and chat, empty and unverified results, missing costs, truncated supply, and a no-TSM browser trip from purchase to Post and Back | Compare the new low, competing units, quantity and deposit with Blizzard after collecting mail. Verify that Back creates no listing. |
| REQ-029 | Identify buyers of exact rolls and flag competing Magic gear without changing the resale price. | Catalog, guidance, cash, incomplete results and chat tests. UIForever stories cover a cold start and a cheaper wand. | Compare an actual linked roll, level and stats against the cited build. Try Find, Compare, Shift-click and Check with and without TSM. |
| REQ-030 | Preserve fresher stock evidence during full scans and after Stop. | Tests cover late replies, distinct price levels, duplicate vendor rows, missing gear and incomplete checks. | Check a listing during a scan. Compare later batches and the restored snapshot with a fresh search. |
| REQ-031 | Distinguish exact picks, alternatives, tier and calculated buyers. | Snapshot tests check 634 rows. Adapter and scorer tests cover unavailable data, level, setup and personal weights. UIForever finds a simulated level 37 fit. | Search a known pick and an unlisted roll with and without Forever Leveling BiS. Compare the tooltip with the actual linked stats. |
| REQ-032 | Show the purchase limit, relist, estimated gain and verdict together. | Unit tests cover rounding, caps, filters, cash and deposits. UIForever changes a Buy to Pass by raising the required return. | Change limits and wallet balance, then compare the guide, hover and command. Check the first-post threshold on an unpriced roll. |
| REQ-033 | Interrupt a review on new competition without counting a withdrawal as a sale. | Scanner tests cover partial pages, missing and replaced rolls, new buyers, last search and a price change during review. | Check a cheaper sibling while scanning. Verify the exact copy cap, then use Back to close the review without spending. |
| REQ-034 | Show data from TSM and Forever Leveling BiS for the selected item and the current scan or search. | Tests cover unavailable and empty providers, weights without a fit, filtered results and later batches. UIForever checks both tooltips as the selection changes. | Test each add-on alone, both together and both disabled. Compare the displayed values with TSM and check a guide pick against a calculated fit. |
| REQ-035 | Move between a filtered list, a single appraisal and same-item comparisons. Keep price checks separate from purchase reviews. | Lua tests cover live selection, double-click, pass, restore and quote expiry. Browser stories exercise the filtered round trip, unpriced gear, sibling offers and leaving a buy review. | Double-click a roll during a live scan, inspect competing asks and return. Check the auction ID before closing the review with Back. |
| REQ-036 | Save exact rolls or named watches. Keep the matching queue separate from ordinary filters. | Lua tests cover rule thresholds, optional rates, previous winners, duplicate matches, character isolation and alerts. Browser stories cover exact and named watches, pause and opening matches. | Confirm that a watch survives reload, a scan alerts once per roll, and the queue updates during a large scan. |
| REQ-037 | Track original cost and lost charges through a verified resale. | Ledger tests cover reposts, partial returns, losses, unknown fees and the reporting period. UIForever opens one simulated sale and shows how the charges affect net. | Collect a purchase, post the same lot, compare the final sale with mail and check the result after reload. |
| REQ-038 | Follow one selected result with throttled, read-only checks. | Timer tests cover navigation, repeated quotes and blocked work. UIForever verifies the price without opening a review. | Check navigation while the server is busy, tab changes and a selected item that disappears. |
| REQ-039 | Quote multiple profitable commodity levels in a single review. | Tests cover affordable whole units, stale and partial depth, four qualifying prices, seller exclusions, changed quotes and lost payout data. UIForever shows a two-price review. | Compare the quantity and total against Blizzard. Check rounding, cancellation and quote expiry before confirming a small order. |

The [Forever auction frame](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseFrame.lua) passes the reviewed buyout and auction ID to `PlaceBid`. dottrader isolates the actual client calls in `Integrations/Trading.lua`. The simulator injects a replacement. No browser test spends player gold.

## Scan design

The [Forever API declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua) specify `ReplicateItems` for a full snapshot. A gear check or purchase review can request an individual query. The [AuctionDB scanner](https://github.com/mooreatv/AuctionDB/blob/HEAD/AuctionDB/Scan.lua) provides a reference for indexing, ownership and cooldown. The [older Auctionator scanner](https://github.com/Wetxius/Auctionator/blob/HEAD/AuctionatorScanFull.lua) illustrates separating a request from processing. [LibTSMReactive](https://github.com/TradeSkillMaster/LibTSMReactive/blob/main/Source/UIManager.lua) illustrates separating state from frame construction. No runtime dependency is required.

In the live client, check for a replication response, compare a known vendor value and verify owner flags. Confirm that a competing auction at another price or with another suffix fails the price check. Repeat with the preferred auction add-ons enabled to check shared search behavior and throttling.

## Browser coverage

[The browser stories](../../src/dottrader/tests/functional/) exercise the panel in Chromium.
One case starts with 16 fixture listings and no price history. Another holds the scan after 250 of 251 rows and opens the exact buyout review.
The driver loads [Blizzard’s auction frame](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseFrame.xml) in UIForever. One story opens the unmodified ZIP. The other stories use simulated listings and trade responses.
For example, 35 tracked sales in seven days give a five-unit shortcut. The review shows five units at 25 copper each.

## Source evidence

The local index covers [Forever 1.60.1.71427](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f). It declares the vendor sell price as return 11 of C_Item.GetItemInfo. The newer [1.60.1.71619 snapshot](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/version.txt) also declares the [auction events and item result getters](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua). Interface 16001 is inferred from 1.60.1. Declarations alone cannot confirm live access.

## Next client check

No Forever client was available in this Linux workspace. Run `/run print(GetBuildInfo())` and record the fourth value. Follow the README with other auction add-ons disabled. Compare a known item with its vendor tooltip and total buyout, then close the auction house and verify the command prompts for a new search. Repeat with other add-ons enabled to check for background searches. The panel and slash commands use English. Filters last for the session.

## In-game checks

1. Search two variants of one item and verify their links and auction house in game. Run `/dottrader suffix` twice. Check again after a reload and the next UTC day.
2. With AuctionDB history, compare prior days for the same suffix. With TSM data, compare base DBMarket and regional sale rate. Disable both and confirm local counts persist.
3. Verify whether the client supplies a sold row with a link and equal bid and buyout. Check repeated updates count it once. Check that a cancellation adds no sale.
4. Verify faction and neutral houses stay separate. Review a manual sale, undo it, and confirm the count returns to its previous value.

For an offline AuctionDB compatibility run, run `AUCTIONDB_HISTORY=/path/to/History.lua make test ADDON=dottrader SUITE=auctiondb`. This uses real decoding code with synthetic saved points.

## Live transaction checks

Start with **Back** in the review dialog. Confirm that no money changes hands. Check that closing the auction house clears a pending review. Use an inexpensive listing only if you intend to spend the displayed amount. Check the item, amount, balance and mailbox before recording a purchase as verified. Compare a commodity quote with the default UI. If another tool changes the quote, restart the review. Check bag eligibility, the displayed deposit at each duration and Blizzard's posting warnings. Confirm a cancellation only if you accept the fee and forfeited deposit.

## Native panel review

Open the auction house and select the dottrader tab next to Auctions. Check all tabs at normal and reduced UI scale. With a replacement auction window, check the movable panel and return to Blizzard’s tabs. Check coin spacing, long suffix links, hover tooltips, keyboard focus, closing during an edit and reopening after a search. Compare an identical item in chat and the panel. Test with no providers, TSM alone and AHDB alone. Record the build and screenshots. The images for this tab come from UIForever.

The [Forever SharedXML manifest](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_SharedXML/Blizzard_SharedXML.toc) includes Backdrop and the family panel templates. Actual client loading still needs confirmation. The implementation uses a fixed row pool and a single pending frame update. See [TSM's UI manager](https://github.com/TradeSkillMaster/LibTSMReactive/blob/main/Source/UIManager.lua) and [object pool](https://github.com/TradeSkillMaster/LibTSMUtil/blob/main/Source/BaseType/ObjectPool.lua) for related patterns.

## Merchant resale

The [Forever merchant UI](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_UIPanels_Game/Vanilla/MerchantFrame.lua#L617-L625) uses separate methods for stock and buybacks.
The adapter reads [merchant data](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/MerchantFrameDocumentation.lua) and the binding type.
Lua tests cover stock eligibility, recipe prices, scan age, fees and market isolation.
UIForever renders the estimate with fake stock. It bypasses the live merchant hook.

In Forever, compare a bundle price with the tooltip and chat. Check a limited recipe and a sold out slot.
Switch to buyback and confirm the estimate disappears. Check a reload and a neutral scan.
