# goldmaker for WoW Forever

**You can use goldmaker with the built-in auction house. TSM and chat commands are optional.** Click **Full Scan** to find gear deals without entering an item name. It never buys or sells for you.

## Try it without any price history

![Goldmaker button on a simulated auction house title bar](uiforever-launcher.png)

1. Download **tested-addons** from a successful [Check add-ons run](https://github.com/rmolinamir/dotwowaddons/actions/workflows/check.yml). Unpack it, then extract `goldmaker.zip` into the Forever client's `Interface/AddOns/`. Check that you have `Interface/AddOns/goldmaker/goldmaker.toc`. Enable goldmaker on the character screen.
2. Visit an auctioneer. Click **goldmaker** in the upper right of the auction house title bar, then **Full Scan**. Keep the auction house open while the panel counts listings. **Stop** cancels local processing. The server may still count the request.
3. Click **Vendor** to see gear you could buy for less than a merchant pays. The best profit comes first. No rows means the available prices showed no profitable buyouts. **Suffix** lists the cheapest eligible buyout per stat variant, including those without enough sales to estimate a profit.
4. Select a row and click **Check**. The result appears in the left column. Goldmaker asks for current listings for that item and looks for a matching variant at the displayed price. A failed check can mean missing data or a changed listing. Confirm the exact item and price in your auction window before buying.

![Full Scan and Check in UIForever with simulated gear](uiforever-scan.png)

The simulated scan found boots and a wand in one pass. The boots cost 30 silver and sell to a merchant for 92 silver, leaving **62 silver profit**. The yellow message confirms the sample price at the time of the check.

### Reviewing one item

To focus on one item, open its individual auctions and click **Last search**.

![Vendor example with four sample listings in UIForever](uiforever-vendor.png)

In this simulated example, the first wand costs 89 silver. A merchant pays 1 gold 25 silver, leaving **36 silver profit**. Verify the current price and merchant value before buying in your usual auction window.

If another add-on hides the Blizzard auction window, the button moves to the top center of the screen while the auction house is open. You can also use `/goldmaker ui` to toggle the panel.

## What gets compared?

**Suffix** groups the loaded listings by variant. If two Lunar Wands of Shadow Wrath cost 6g and 9g, the panel shows the 6g one. The 9g asking price does not prove that anyone will pay 9g. Goldmaker uses your recorded sales of Lunar Wand of Shadow Wrath to estimate resale value. It keeps Lunar Wand of the Eagle and other wand models separate.

A scan requests a snapshot of the whole auction house. Goldmaker evaluates single gear buyouts and skips bids, stacks and listings marked as yours. Missing data can leave gaps. A snapshot can go stale. **Refresh** restores skipped rows without requesting new prices. **Last search** switches to the most recent individual search, which can change when you click **Check** or use another add-on. **Scan results** brings back the queue.

Goldmaker waits 15 minutes between accepted scan requests. Other add-ons may also use the game's cooldown. Closing the auction house clears the queue but keeps historical observations. You can still review individual gear searches during cooldown.

![The Suffix panel with three matching wands](uiforever-suffix.png)

UIForever screenshot with sample listings and sales. The prices are illustrative.

## Review a suffix deal

1. Run **Full Scan** or open the individual auctions for a piece of gear in your usual auction window.
2. Choose **Vendor** for positive merchant returns, or **Suffix** to compare the cheapest eligible listing of each stat variant. Select a row for details. Hover it to inspect the item.
3. In **Suffix**, set a maximum buyout in whole gold (0 removes the cap), minimum return and minimum sale count. Choose **Apply**. Gold marks identify matches. Other variants stay visible below them. An estimate needs at least three sales.
4. **Skip** hides a row until the next refresh. **Refresh** reads the results currently in memory. It does not request new prices. Confirm the item and current price in your auction tool because background searches can change the displayed results.
5. **My sales** shows gross sales from the last 30 days. If a completed sale is missing, select the exact variant in **Suffix**, click **Record sale**, enter the gross amount and save. Use **Undo manual sale** on the latest manual entry to correct a mistake. Older records without links display a variant key.

This is a test build. The deposit planner remains in the design preview. Controller navigation and live Forever layout checks are pending.

If upgrading from the AHSniper prototype, disable it before enabling goldmaker. The old `/ahsniper` command remains an alias. This package starts a separate `goldmakerDB` and leaves old saved data untouched.

## Choose your data sources

Start with goldmaker alone. Add a price source if you already have history or want more context. Neither source is required for Full Scan, Vendor or Check.

- [TSM AuctionDB](https://support.tradeskillmaster.com/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean) is TradeSkillMaster’s pricing system. Goldmaker asks TSM for the base item's market value and regional sale rate. Those fields appear only when available.
- [Auction House DataBase (AHDB)](https://github.com/mooreatv/AuctionDB) is MooreaTV’s separate add-on. Its folder is named AuctionDB. Goldmaker can read matching suffix listings from its scan history. Installing TSM alone does not supply these scans.

## Start collecting history

1. Copy the goldmaker folder into the Forever client's Interface/AddOns folder. Check for `goldmaker/goldmaker.toc`. Start the client and enable goldmaker.
2. Enable whichever optional sources you use. You can skip this step.
3. Open the auction house and search for individual pieces of gear. goldmaker saves observations automatically. Run `/goldmaker suffix` to review all loaded results from the active view. Another add-on can change that search. Always check the link and current cost.
4. Open your own auctions to let the client refresh sold rows. Use `/goldmaker value` followed by a shift-clicked item link to check the count before adding a missed sale.

## Optional chat commands

Use these when following outside instructions. The images below are simulated chat output.

### Check a vendor sale

Enter `/goldmaker` after selecting one gear item. Here the cap costs 18s 50c and vendors for 21s. That leaves 2s 50c. Confirm the vendor will take it and the live price still matches.

![Vendor check in chat](vendor.png)

### Compare suffixes

Enter `/goldmaker suffix`. A suffix is the part of the name that identifies a stat variation, such as “of Shadow Wrath.” This first search found a wand for 7g. There are no recorded sales yet, so there is no profit estimate.

![First search with no sales](early.png)

After three matching sales the same command can show an estimate. The median sale is 12g. The assumed 5% cut leaves 11g 40s. Subtracting the 7g buyout leaves 4g 40s before any lost deposits. You still need a buyer.

![Resale estimate after three matching sales](resale.png)

### Record a missed sale

Type `/goldmaker value`, add a space, then Shift-click the actual item link. Press Enter. If the count is missing a completed sale, use the sold command below. The brackets stand for the clickable link.

| Command | What it does |
|---|---|
| `/goldmaker scan` | Request one full scan at the auction house. |
| `/goldmaker check suffix 1` | Check the first ranked suffix result. Use `vendor` for vendor results. Positions use the unfiltered scan order. Read the returned link, then run `/goldmaker status`. |
| `/goldmaker status` or `/goldmaker stop` | Show progress or cancel local work. |
| `/goldmaker search` or `/goldmaker results` | Switch to the last individual search or completed scan. |
| `/goldmaker ui` | Toggle the panel, including away from the auction house. |
| `/goldmaker` | Shows the best positive vendor profit in the active view. |
| `/goldmaker suffix` | Shows up to five variants, with the cheapest eligible listing per variant. Positive estimated margins come first. Ties use the discount from prior daily lows. |
| `/goldmaker value [link]` | Checks one linked variant without running a search. |
| `/goldmaker sold 65099 [link]` | Records one sale at a **gross** price of 6g 50s 99c today. Replace the number with the actual price in copper and shift-click the item. |
| `/goldmaker undo` | Removes the latest manual sale in this market once. |

Only add sales the automatic collector missed. Manual entries have no auction ID for deduplication. Enter neutral sales while at the neutral auction house. Outside the auction house, commands use your faction.

## How to read a result

After three prior days with listings, the command shows the median of daily lows. A listing at 50% of that median is worth investigating. It may still take weeks to sell. After three sales of the exact variant, the command estimates gross resale from their median. Neutral markets omit this margin.

The [pricing notes](PRICING.md) cover data sources and limits. There is no automatic buying or posting in goldmaker.

## Ask an assistant

Use the [project skill](../../.agents/skills/goldmaker/SKILL.md) with a screenshot or pasted chat output. For example, “Use $goldmaker to compare the vendor return with resale. I already lost 30s in deposits.” The skill cannot see your game directly.

## Development

From the repository root, run `make test ADDON=goldmaker` and `make build ADDON=goldmaker`. The test loads the files in TOC order with simulated WoW APIs.

The 11 [WoW skills](https://github.com/JBurlison/WoWAddonAPIAgents/tree/df2df87cff210d08f1c58d1c81c71e4577051db7) are local to this project under `.claude/skills`. The API index includes the economy domain. Use Node to check a declaration before adding a call.

```sh
node .claude/skills/wow-client-targets/scripts/targets.mjs forever
node .claude/skills/wow-api-index/scripts/query.mjs forever ItemSearchResultInfo --compact
```

See [research and requirements](REQUIREMENTS.md) and [test status](IMPLEMENTATION-MATRIX.md).

## Design preview

[Open the interactive mockup](preview.html) in a browser or [view the screenshot](preview.png). The panel uses sample data. It has no connection to WoW. Reset clears preview edits. The scenario menu exists only for design review.

The preview illustrates the intended workflow with fixtures. The in-game panel uses real search results.

### Design references for future revisions

Keep the [video](https://youtu.be/HNIcYHuO3I0) and local transcript alongside the mockup during review. Maintain the vanilla auction window appearance with bronze trim, dark recessed lists, red beveled buttons, yellow labels and denomination icons.

- At 1:25 the creator earns four copper selling four items to a merchant. The Vendor fixture uses illustrative items totaling the same 98c cost and 102c return.
- [4:48](https://youtu.be/HNIcYHuO3I0?t=288) and [9:38](https://youtu.be/HNIcYHuO3I0?t=578) inform the mixed-item queue, thresholds, selected deal, price check and skip action. Try the cape to reveal a competing listing. Keep the player in control of buying.
- At 4:55–5:29 the creator cannot afford deposits. [5:24](https://youtu.be/HNIcYHuO3I0?t=324) and [9:54](https://youtu.be/HNIcYHuO3I0?t=594) inform In bags. Try Low funds, then change the duration. Deposit scaling is illustrative. Verify in the client before implementation.
- At 9:46 the creator describes learning premiums from actual sales. Preserve the distinction between observed asking prices and paid prices. The prototype uses example sales and goldmaker's median estimate. The creator's exact multiplier model is unknown.

The preview uses simulated listings, deposit estimates and inventory. No chat input is needed in the preview.
