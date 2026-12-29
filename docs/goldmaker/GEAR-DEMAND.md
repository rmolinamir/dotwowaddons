# Which roll would a buyer want?

The trader needs to find an underpriced roll, identify a plausible buyer and decide whether the risk is worth taking.
The [original wand trade](https://youtu.be/HNIcYHuO3I0?t=274) depended on the school of spell damage.
The author's [premium chart](https://youtu.be/HNIcYHuO3I0?t=268) reflects a different market.
In the [follow-up discussion](https://www.reddit.com/r/woweconomy/comments/1ytgr82/flipping_1s_to_1000g_in_one_week/), the author reports a week-old green that went to a merchant at a loss.

## Where the current model falls short

| Question | Existing Suffix view | Decision for the guide |
|---|---|---|
| Who might equip this? | Groups a suffix across armor types or wands for prices. | Match the exact base and roll to a sourced level, slot, class and spec. Distinguish a guide's first choice, alternative and stat comparison. |
| What else could the buyer choose? | Compares other suffixes for price and caps resale at the next identical copy. | Show a cheaper observed Magic roll where we have comparable spell weights. Keep it separate from identical competition. |
| Is it worth checking now? | Ranks by potential gain or sale rate. Unpriced rolls disappear from deals. | Give guide matches a separate shortlist. Explain the action, price evidence, turnover and downside together. |
| Will it sell? | Local 24-hour results or a regional base rate when available. | Keep both scopes explicit. A class guide has no sale probability. |

## From the market to a decision

~~~mermaid
flowchart LR
    Key[Exact variant] --> Gear[Guide and stat fit]
    Key --> Market[Sales, historical asks and live competition]
    Key --> History[Resolved 24h listings and deposit]
    Market --> Return[Existing net gain and target]
    History --> Return
    Gear --> Decision[What to check next]
    Return --> Decision
    History --> Decision
    Cash[Cash and competing alternatives] --> Decision
    Decision --> UI[Panel, tooltip and chat]
~~~

1. Use the existing market key. A localized name, shared base ID, or similar-looking bonus cannot substitute for an exact match. Ignore the existing context marker 3524. Omit a match if any other bonus, legacy key or unknown ID makes it ambiguous.
2. A guide entry describes one build at one level. That level is the character in the guide, separate from the minimum equip level. Two specs can prefer different items in the same slot. A fallback listed in a guide stays an alternative.
3. For a supported level 60 caster item compare a competing **of Magic** roll on that same base. Weight each point of general spell power at 1, frost for a Frost Mage at 1, fire for a Fire Mage at 0.86, shadow for a Shadow Priest at 1 and shadow for an Affliction Warlock at 0.99. These are [level 60 stat weights](https://www.naowh.gg/forever/stat-weights). Compare the relevant bonus only. Show the percentage for the buyer and the competing ask when cheaper than the proposed resale. Never multiply copper by a stat weight or infer a market price. Leave the comparison out for other levels, missing stock or unsupported builds.
4. Keep the [price hierarchy](PRICING.md#how-a-first-scan-can-suggest-a-flip) and [sale evidence](../adr/0008-sale-evidence.md). Keep unpriced guide matches visible for research with no estimated gain. Never satisfy a price, sales or profit filter by matching a guide.
5. Use the item currently selected and the latest observed competition. A complete targeted check takes precedence over older batches and a snapshot restored by Stop. An incomplete check cannot establish that competition is gone. Do not save a resale plan that relies only on an unconfirmed next copy.

## What to check next

Read these rules in order. Labels help choose a listing for a manual check. None grants permission to buy.

| Action | Reason |
|---|---|
| Pass | Known nonpositive return, no sales in at least five resolved posts, insufficient cash for the item or a known deposit shortfall. |
| Watch | No target or unknown cut. A lone competing ask and no exact median also merits caution. |
| Compare | Another roll gives the same buyer a cheaper spell option. Show the relevant stat comparison. |
| Strong | A guide pick or alternative has an exact sale median, positive modeled 24-hour gain, at least half the resolved posts sold, enough cash and no known cheaper spell option. Reserve this label for completed results. |
| Check | Other positive leads. Keep the source visible, including a speculative first-scan comparison or a recent low. |

Use the same rules for the panel and chat. The guide orders the actions, then uses the existing sale-rate order within the action.
Player filters still mark qualifying rows first in the panel. Compare temporarily includes all sibling rolls.
Regular gain and sale-rate views stay available. Use the tooltip to inspect the inputs. Recheck the auction and cash before confirmation.

## Acceptance examples

- A 1g Duskwoven Tunic of Frozen Wrath fits a level 50 Frost Mage. The Whale roll at the same price has no such match. With no resale evidence the first is still research. At a 3g peer target the conditional gain is 1g 85s. A second copy at 1g turns it into a 5s loss.
- A Lunar Wand of Shadow Wrath is an alternative for two builds. An 11 spell power Magic wand offers about 85% of the 13 shadow damage roll's weighted bonus for Affliction. Show the cheaper option without changing the resale plan.
- A high TSM rate and a guide pick cannot rescue 0/5 observed posts. A five-post sample is small. A missed expiry can bias a rate upward.
- If boots cost 39s 90c and the player has 41s 19c, only 1s 29c remains. Compare this with the last known deposit. Keep an unknown deposit unknown.
- Changing filter, scan batch, selection, price, cash or a resolved sale must not leave a previous roll's advice on screen. Check never submits a transaction.

Evaluate on matched lots using actual proceeds after the cut. Subtract the purchase cost and lost fees once. Track unsold inventory and days tied up separately. Never use projected gain as measured profit.

## Coverage and sources

The [catalog](../../src/goldmaker/src/Integrations/GearGuide.lua) covers 78 exact recommendations and 10 general spell power rolls.
Some rolls fit multiple builds. The recommendations come from selected ForeverChanges PvE lists, checked on 2026-12-29 against build 1.60.1.71619.
**BiS pick** identifies the selected item for a slot on that page. **Alt** identifies another item on the list.
Players can choose different gear for PvP, leveling, other talents or different caps.

| Level | Build lists | Included rolls |
|---|---|---|
| 40 | [Frost Mage](https://foreverchanges.pro/bis/level-40/mage), [Holy Priest](https://foreverchanges.pro/bis/level-40/priest/holy), [Arms Warrior](https://foreverchanges.pro/bis/level-40/warrior), [Retribution Paladin](https://foreverchanges.pro/bis/level-40/paladin) | Frozen Wrath, Healing, Tiger, Gorilla |
| 50 | [Frost Mage](https://foreverchanges.pro/bis/level-50/mage), [Holy Priest](https://foreverchanges.pro/bis/level-50/priest/holy), [Combat Rogue](https://foreverchanges.pro/bis/level-50/rogue) | Frozen Wrath, Healing, Power |
| 60 | [Frost Mage](https://foreverchanges.pro/bis/level-60/mage), [Fire Mage](https://foreverchanges.pro/bis/level-60/mage/fire), [Warlock](https://foreverchanges.pro/bis/level-60/warlock), [Shadow Priest](https://foreverchanges.pro/bis/level-60/priest), [Feral Druid](https://foreverchanges.pro/bis/level-60/druid) | Frozen Wrath, Fiery Wrath, Shadow Wrath, Tiger |

**Stat fit** marks the ten Magic alternatives. For example, the [Lunar Wand](https://foreverchanges.pro/item/15283/lunar-wand) gives up to 11 general spell damage or 13 shadow damage.
For Affliction, the [relative school weight](https://www.naowh.gg/forever/stat-weights) gives `11 / (13 × 0.99) ≈ 85%`.
The sidebar shows the range across supported builds. Hover for each spec. A cheap alternative can affect a decision even if the original item's median sale stays high.

### Updating the catalog

1. Check the client build, slot, build level and selection on the relevant guide. Open the exact variant. Compare the item ID, bonus and stat amount with the tooltip. For example, check the [Shadow wand](https://www.azebott.com/item/15283-12761-lunar-wand-of-shadow-wrath) and [Frozen tunic](https://www.azebott.com/item/10057-12758-duskwoven-tunic-of-frozen-wrath).
2. Check a real Forever link through `/goldmaker value`. Verify the key against the item and bonus IDs, including the [Magic bonus](https://www.wowhead.com/forever/item%3D9807/superior-shoulders?bonus=12734) when relevant. A translated name alone cannot identify a roll.
3. Record the bracket, stat, first choices and alternatives separately. Check every build that shares the key. Add a spell comparison only when both amounts and the relevant weights are available.
4. Update the [catalog tests](../../src/goldmaker/src/Integrations/GearGuide.test.lua), the build and source links here. Verify an unknown roll still appears in Compare. Repeat the [client checks](IMPLEMENTATION-MATRIX.md) for the new build.
