import { describe, expect, it } from "vitest";

import { openAuctionHouse, openPanel } from "./fixtures.ts";

describe("researching a suffix buyer", () => {
  it("finds a leveling pick without inventing a resale price", async () => {
    const panel = await openAuctionHouse("fixture");

    await panel.guideMarket();
    await panel.openExpert();
    await panel.click("scan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 2 listings");

    expect(await panel.read()).toContain("Gear guide suggests buyers for unpriced rolls");

    await panel.click("gearGuide");

    const guide = await panel.read();

    expect(guide).toContain("Duskwoven Tunic of Frozen Wrath");
    expect(guide).toContain("Frost Mage");
    expect(guide).toContain("No resale estimate");
    expect(guide).toContain("for 60% return on the first post");
    expect(guide).toContain("0 deals");
    expect(guide).not.toContain("of the Whale");

    await panel.capture("gear-guide");
    await panel.click("compare");

    expect(await panel.read()).toContain("Duskwoven Tunic of the Whale");
  });

  it("warns the seller about a cheaper spell option for the same wand", async () => {
    const panel = await openPanel();

    await panel.click("gearGuide");
    await panel.findRoll("warlock");

    const wand = await panel.read();

    expect(wand).toContain("Warlock / Shadow Priest");
    expect(wand).toContain("Cheaper spell option");
    expect(wand).toContain("Magic at");
    expect(wand).toContain("85% spell bonus");
    expect(wand).toContain("435%");

    await panel.capture("gear-alternative");
    await panel.click("gearGuide");

    expect(await panel.read()).toContain("Latest item search • 9 rows");
  });
});
