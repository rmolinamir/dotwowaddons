# Goldmaker opportunity ranking

## Next batch

For changes to existing workflows, start with the [trading review](TRADER-WORKFLOWS.md#which-gaps-can-cost-gold). The ranking below compares new activities.

**Start with crafting for a merchant.** A player can check the payout before buying materials and collect it immediately after crafting.
This also covers the step between vendor flips and gear resale in [the original challenge](https://youtu.be/HNIcYHuO3I0?t=132).

This ranking assumes a small bankroll, access to a profession and a week of play.
It favors repeatable net income, fast recovery of capital and evidence the player can check.
We have no comparable realm logs. The order is a research judgment. It does not predict gold per hour.

| Rank | Player decision | Why it could earn or save gold | What could change the ranking |
|---|---|---|---|
| 1 | How many crafts can I sell to a merchant at a profit? | Turn cheap materials into cash without waiting for an auction buyer. [Forever players report cooking and bandage opportunities](https://www.reddit.com/r/woweconomy/comments/1yfc4l4/favorite_vender_shuffles_in_forever/). | Thin supply, long crafting time or a lower merchant payout can erase the gain. |
| 2 | Should I sell raw materials, process them or craft a finished item? | Compare the same inputs across exits. [Players describe both processing premiums and rapid price declines](https://www.reddit.com/r/wowforever/comments/1xt08it/how_are_yall_making_your_gold_with_professions/). | This can lead for a player with repeat buyers. Use completed sales and deposits to test each exit. |
| 3 | Is this slow flip worth another listing? | Compare a fresh listing with a merchant exit. Show lost deposits and gold tied up. [The challenge author reported selling a week-old flip at a loss](https://www.reddit.com/r/woweconomy/comments/1ytgr82/flipping_1s_to_1000g_in_one_week/). | This can lead for a gear trader. The current 24-hour estimate addresses the first purchase. Repeated attempts need reliable item matching. |
| 4 | Which gathering route pays best for my time? | Compare sessions with the same duration. [A Forever farm planner](https://www.reddit.com/r/woweconomy/comments/1yg0xgk/made_a_free_site_for_forever_that_ranks_farms_by/) illustrates the demand for route comparisons. | Track receipts, travel and unsold stock separately. High asking prices can inflate the apparent return. |
| 5 | Should I craft gear to disenchant it? | Compare the distribution of actual material yields with the cost of each batch. [One 45-belt experiment lost money](https://www.reddit.com/r/woweconomy/comments/1yc7bvb/runecloth_belt_disenchant_test_with_buff_45_belts/). | Rare drops and changing material prices make small samples unreliable. Keep this separate from the current TSM estimate for purchased gear. |

### First experiment for the next batch

At [2:12 in the video](https://youtu.be/HNIcYHuO3I0?t=132), the author reports spending 174c on a bag and receiving 200c.
The difference is 26c. Use those numbers to check arithmetic only.
[Blizzard’s Forever hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-18-2026) include changes to recipe costs and merchant payouts for crafted armor.
Read the current recipe and output sell value before quoting a batch.

1. Start with one learned recipe with a fixed yield. Include thread, other supplies and intermediate crafts.
2. Use the [three observed price levels](PRICING.md#commodity-depth-and-turnover) for each purchased input. Consume the cheapest available units first.
3. Show cash required separately from the value of materials already owned. Compare using those materials with selling them directly.
4. For each additional craft, subtract its input cost from its merchant payout. Stop before a loss or break-even craft.
5. Stop at the cash limit or the end of observed supply. If an input price is missing, leave the estimate unknown.

For example, assume a 200c payout, six cloth per craft and 24c of other supplies.
The scan shows nine cloth at 25c each and nine at 35c each.

| Additional craft | Cloth consumed | Total cost | Marginal gain |
|---|---|---:|---:|
| First | 6 × 25c | 174c | +26c |
| Second | 3 × 25c and 3 × 35c | 204c | −4c |
| Third | 6 × 35c | 234c | −34c |

Recommend one craft. The first two together still earn 22c, so an average margin would hide the losing second craft.
These are illustrative prices. Recheck supply before spending. Leave purchases, crafting and merchant sales to the player.

[TSM’s crafting cost](https://support.tradeskillmaster.com/which-price-sources-can-i-use-and-what-do-they-mean) combines configured material prices.
Goldmaker can add the quantity available at each price and the point where the next craft loses money.
Use the [Forever profession declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/TradeSkillUIDocumentation.lua) as a starting point.
Check recipe access, binding, quantities and the merchant offer in the client. Exclude variable yields from the first test.

Compare matched sessions with the same budget and time. Record actual input spend, merchant receipts, leftover materials and elapsed minutes.
Include time spent shopping, traveling and crafting. Compare net copper per hour against the existing Vendor tab.
If a recipe rarely has a profitable batch, measure the processing alternative before expanding recipe coverage.

## Original batch

Two independent reviews picked **suffix pricing that accounts for unsold items**. The ranking assumes a player who can already afford gear and deposits. It compares likely net gold over a week of play. We have no comparable trade logs to estimate gold per hour. For someone starting with one silver, the existing Vendor screen is a better starting point.

| Rank | Decision | Potential and limits |
|---|---|---|
| 1 | Buy a suffix item, or leave it? | Large spreads make a single bad purchase expensive. The [challenge thread](https://www.reddit.com/r/woweconomy/comments/1ytgr82/flipping_1s_to_1000g_in_one_week/) describes one item eventually sold to a merchant at a loss. Repeated deposits and unsold stock can erase a promising margin. Realm, faction and progression affect demand. |
| 2 | How many discounted materials should I buy? | Use [Materials](README.md#choose-a-quantity-in-materials) to compare prices at successive quantities against local turnover. More frequent sales can compensate for smaller margins. [TSM's regional sale rate](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean) alone cannot show how many units this character can move. |
| 3 | [Which merchant items are worth carrying to the auction house?](README.md#check-merchant-resale) | A [Forever vendor resale discussion](https://www.reddit.com/r/woweconomy/comments/1ym5ev3/forever_vendor_flipping_with_a_tiny_budget_the/) points to convenience purchases. Travel, restocking competition and deposits can absorb a small spread. |
| 4 | [Move inventory between faction and neutral markets?](README.md#compare-two-auction-houses) | The challenge thread includes anecdotal reports. Travel, fees, different buyers and stale prices make matched trades difficult to predict. |

### First experiment

The [pricing model](PRICING.md#one-24-hour-post) compares selling at the median with selling to a merchant after one failed listing. A player can choose a different exit. The add-on never sells to a merchant for them.

To assess results, compare sessions with the same gold budget, market and active time. Record purchases, completed sales, merchant receipts, cut, lost deposits and cancel fees. Report net copper per active hour and the cost tied up in unresolved items separately. Compare the prior ranking with the adjusted ranking on the same snapshots and track how often there is enough evidence to change a decision. Missing observations and different buying choices limit any claim about the effect on earnings.
