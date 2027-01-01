# Which roll would a buyer want?

The trader needs to find an underpriced roll, identify a plausible buyer and decide whether the risk is worth taking.
The [original wand trade](https://youtu.be/HNIcYHuO3I0?t=274) depended on the school of spell damage.
The author's [premium chart](https://youtu.be/HNIcYHuO3I0?t=268) reflects a different market.
In the [follow-up discussion](https://www.reddit.com/r/woweconomy/comments/1ytgr82/flipping_1s_to_1000g_in_one_week/), the author reports a week-old green that went to a merchant at a loss.

## What to check next

The [decision model](RECOMMENDATIONS.md) describes the four verdicts and price limits. The [player guide](README.md#find-a-buyer-for-a-suffix) shows the controls. Use these questions when an estimate looks unusually high.

1. Is the exact item and bonus a pick for a buyer? Check the build and guide level. An alternative can be useful even when a different item is the first choice.
2. Could that buyer get an equally suitable roll for less? Compare the price of the competing roll with the **relist** amount. Check other sellers even when filters hide their rows.
3. Would an identical copy remain on the market after the purchase? Its asking price can cap the estimate. A different stat roll can compete for a buyer without changing the target.
4. What happened to past posts? Resolve at least five 24-hour posts before using a personal sale rate. A high regional rate can hide a history of expiries for this exact roll.

Evaluate actual trades using proceeds after the cut. Subtract purchase cost and lost fees once. Track unsold stock and time to sale separately. A missing listing cannot prove a sale.

## Coverage and sources

The [catalog](../../src/dottrader/src/Integrations/GearCatalog.lua) covers 634 exact rolls, including 251 picks. See [all 132 source lists and the update procedure](GEAR-SOURCES.md). The guide level and minimum equip level can differ. For example, a [Lunar Wand](https://foreverchanges.pro/item/15283/lunar-wand) can appear in a level 60 guide and require level 59 to equip.

dottrader matches the base ID and the single relevant bonus. Ignore the context marker 3524. Legacy keys and combinations with an additional unknown bonus cannot establish an exact match. Check a real link with `/dottrader value` and compare the item and bonus with the tooltip.

### Calculated fits

The optional [Forever Leveling BiS API](https://github.com/thunder426/ForeverLevelingBiS-API) provides models for eligible specs at the equip level. dottrader checks all nine classes. The supported set includes 29 standard PvE profiles and, when available, seven named builds. Shockadin starts at 30. The other named builds start at 60. Personal profiles, PvP settings and placeholder weights do not enter the calculation.

The adapter reads stats from the actual item link. It supports ordinary armor, cloaks, necklaces, rings, trinkets with supported stats, shields, held off-hands and wands. It checks slot, armor proficiency and weapon setup. It skips unknown stat keys, unsupported weapons, cold item data and missing weights. Stamina can add to a score but cannot identify a buyer by itself.

For each eligible build, multiply each supported stat by its weight and sum the products. A positive score with a relevant stat identifies a possible buyer. The score cannot establish best in slot, replace a complete character simulation or predict a sale. Stat caps, procs and the buyer's current gear can change the outcome.

A lower-priced roll is a substitute when the guide selects it over an alternative for the same build and tier, or its score is at least as high for the same spec, level, slot and base item. Keep class-wide guide labels such as Warlock distinct from individual scores. Both rolls must use the same modeled spec. Never compare point totals across specs or convert points to copper.

### Spell bonuses

Ten level 60 caster bases also support a direct **of Magic** comparison without another add-on. Eight of these Magic rolls appear in the catalog. The Lunar Wand and Master's Gloves Magic rolls have only a stat fit.

Use [level 60 weights](https://www.naowh.gg/forever/stat-weights) of 1 for general spell power, 1 for Frost Mage frost damage, 0.86 for Fire Mage fire damage, 1 for Shadow Priest shadow damage and 0.99 for Affliction Warlock shadow damage. For example, the [Shadow wand](https://www.azebott.com/item/15283-12761-lunar-wand-of-shadow-wrath) adds 13 shadow damage. For Affliction, 11 general spell power supplies about `11 / (13 × 0.99) ≈ 85%` of that bonus.

Check both tooltips and the build when updating these values. Compare a known [Frozen tunic](https://www.azebott.com/item/10057-12758-duskwoven-tunic-of-frozen-wrath) and an unsupported sibling. Repeat the [client checks](IMPLEMENTATION-MATRIX.md) after a patch.
