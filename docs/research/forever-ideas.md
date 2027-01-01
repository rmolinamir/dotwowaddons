# Other Forever add-on opportunities

Research · 2026-12-30

**Try [persistent alignment](edit-mode.md) first.** We have a repeatable simulator result, a specific player request and a small first test in the game. These other ideas are independent products. None belongs in the dottrader runtime.

The order below reflects the usefulness of one small feature, existing alternatives and how easily we can test its value. It does not predict download counts. Community posts describe individual experiences. Product pages describe what their authors claim.

| Priority | Player question | First useful outcome | Main risk |
| --- | --- | --- | --- |
| 1 | What did I intend to do next on this alt? | Resume a pinned objective directly from the quest log. | A stale objective can give bad advice. |
| 2 | What changed in my bindings after I switched characters? | Show changed keys and conflicting actions without rewriting anything. | Two characters can legitimately use different spells. |
| 3 | Can everyone start this dungeon quest together? | Point out the first missing prerequisite and where to regroup. | Other players may have no way to share their state. |
| 4 | Can I finish this trip before my group starts? | Show a turnaround time and an uncertainty range. | Boat waits and terrain make precise estimates unreliable. |
| 5 | Did training change what I meant to cast? | Explain a changed rank and let the player keep an intentional lower rank. | A crowded category with protected controls. |

## 1. Resume a planned session

[Previously, On Azeroth](https://www.curseforge.com/wow/addons/previously-on-azeroth) summarizes past activity. [Forever Quest Log](https://www.curseforge.com/wow/addons/forever-quest-log) provides a tracker and quest context. Test a much smaller action in the existing quest log. Pin one quest, one destination and a note such as “Wait for Ella before turning in.” On the next login, show the note with the current objective and **Show on map**. If the quest is gone, ask the player to clear or replace it. Never infer completion from absence.

**Decision test.** Return to two alts after a week. Can the player resume in one click without opening an external guide? Stop if maintaining the note takes longer than checking the log.

## 2. Explain differences between control setups

[ProfileManager](https://www.curseforge.com/wow/addons/profilemanager) already saves and applies profiles. A read-only comparison could explain which keys changed, where the previous binding went and whether a character-specific override explains it. Let the player choose a baseline. Compare binding commands and occupied slots separately. Ignore hidden stance bars until their active page is known. Exclude macro bodies from stored snapshots.

**Decision test.** Move one interrupt, bind its old key to another action and switch characters. Identify both differences without touching live bindings. Check existing profile comparison tools before investing in a restore action.

## 3. Find the first blocker for a party

[Players describe using dungeon guides to avoid repeated lookups](https://www.reddit.com/r/wowforever/comments/1ytwl1d/which_addons_and_why/). [Forever Dungeon Quest Alerts](https://www.curseforge.com/wow/addons/forever-dungeon-quest-alerts) already offers prerequisite routes and party checks. [Party Quests Forever](https://www.curseforge.com/wow/addons/party-quests-forever) covers shared progress. Focus on one decision before the group travels. Which single detour gets the most people ready? Show one suggested meeting place and allow players to mark themselves ready. Unknown party state stays unknown.

**Decision test.** Try one dungeon chain with one ready member, one missing a prerequisite and one without the add-on. Stop if existing party checks already give the same answer. Do not broadcast quest logs or send automatic chat.

## 4. Plan around a deadline

[Flight Master: Forever](https://www.curseforge.com/wow/addons/flight-master-forever) plans routes and [ForeverRoute GPS](https://www.curseforge.com/wow/addons/foreverroute-gps) describes the uncertainty of overland estimates. Ask for a return location and deadline. Use a player’s own observed journey times for the outward and return legs. Show “Leave in 4–7 minutes” and the least certain leg. Offer **Insufficient data** when a journey has never been measured. Start with known flights.

**Decision test.** Hold out several repeat journeys. If the conservative return estimate still makes a player late, widen the range or remove the recommendation.

## 5. Review training changes

[Players report discovering outdated action buttons late](https://www.reddit.com/r/wowforever/comments/1yx2u6b/why_do_skills_on_your_hotbar_not_automatically/). [Uprank Forever](https://www.curseforge.com/wow/addons/uprank-forever) and [RankedDown](https://www.curseforge.com/wow/addons/rankeddown) already handle ranks. A possible niche is an after-training explanation of the cost and effect difference for each affected slot. Remember **Keep this rank** per slot and character. Leave macros, bindings and protected buttons alone.

**Decision test.** A healer deliberately keeps a cheap heal on one button. A second button accidentally falls behind. Only flag the second. Skip this product if current tools already support that distinction.
