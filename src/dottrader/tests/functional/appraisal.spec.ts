import { describe, expect, it } from "vitest";

import { openAuctionHouse } from "./fixtures.ts";

describe("appraising a single deal", () => {
  it("opens the exact roll on a double-click without starting a trade", async () => {
    const panel = await openAuctionHouse("fixture");
    await panel.openExpert();
    await panel.appraiseSecondRow();
    const card = await panel.read();

    expect(card).toContain("Lunar Wand of Healing");
    expect(card).toContain("Back to list");
    expect(card).toContain("Check price");
    expect(card).toContain("Bought 0");
    expect(card).not.toContain("Confirm Buy");
  });

  it("returns to the same filtered list after inspecting one specific roll", async () => {
    const panel = await openAuctionHouse("fixture");
    await panel.openExpert();
    await panel.findRoll("Wrath");
    await panel.click("secondRow");
    await panel.click("appraise");
    const card = await panel.read();

    expect(card).toContain("Lunar Wand of Frozen Wrath");
    expect(card).toContain("Compare rolls");
    expect(card).toContain("Check price");
    expect(card).toContain("Pass");
    expect(card).not.toContain("Confirm Buy");

    await panel.click("backToList");
    const list = await panel.read();

    expect(list).toContain("Lunar Wand of Shadow Wrath");
    expect(list).toContain("Lunar Wand of Frozen Wrath");
    expect(list).not.toContain("Lunar Wand of the Eagle");

    await panel.click("appraise");

    expect(await panel.read()).toContain("Lunar Wand of Frozen Wrath");
  });
});

describe("checking an appraisal", () => {
  it("checks the current auction before offering a separate buy review", async () => {
    const panel = await openAuctionHouse("fixture");
    await panel.pauseReviewClock();
    await panel.buyerMarket();
    await panel.openPanel();
    await panel.click("appraisalScan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 6 listings");

    await panel.capture("appraisal");

    const appraisal = await panel.read();

    expect(appraisal).toContain("Check price");
    expect(appraisal).toContain("Median of 3 exact sales");
    expect(appraisal).toContain("Possible gain");

    await panel.click("priceAction");
    const quote = await panel.read();

    expect(quote).toContain("Review buy");
    expect(quote).not.toContain("Confirm Buy");

    await panel.click("priceAction");

    expect(await panel.read()).toContain("Confirm Buy");

    await panel.click("back");

    expect(await panel.read()).toContain("Bought 0");
  });
});

describe("comparing rolls without sales history", () => {
  it("distinguishes the required sale price from an unknown resale value", async () => {
    const panel = await openAuctionHouse("fixture");
    await panel.guideMarket();
    await panel.openPanel();
    await panel.click("appraisalScan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 2 listings");

    expect(await panel.read()).toContain("No deals match your filters");

    await panel.click("openGuide");
    await panel.click("appraise");
    const unpriced = await panel.read();

    expect(unpriced).toContain("Frost Mage");
    expect(unpriced).toContain("Needs a sale of");
    expect(unpriced).toContain("Return unknown");
    expect(unpriced).not.toContain("Buy up to");

    await panel.capture("appraisal-unpriced");
  });

  it("opens another suffix on the same item and returns to the deal queue", async () => {
    const panel = await openAuctionHouse("fixture");
    await panel.firstMarket();
    await panel.openPanel();
    await panel.click("appraisalScan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 16 listings");

    await panel.capture("appraisal-first");
    await panel.click("compareRolls");
    await panel.capture("roll-comparison");

    const chart = await panel.read();

    expect(chart).toContain("of the Whale");
    expect(chart).toContain("Peer asks");
    expect(chart).not.toContain("Lunar Robe");

    await panel.click("secondRoll");
    const other = await panel.read();

    expect(other).toContain("Duskwoven Tunic of the Whale");
    expect(other).toContain("Back to deals");

    await panel.click("backToDeals");

    expect(await panel.read()).toContain("Duskwoven Tunic of Intellect");
  });
});
