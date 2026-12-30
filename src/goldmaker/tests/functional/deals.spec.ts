import { describe, expect, it } from "vitest";

import { openAuctionHouse, openPanel, scanMarket } from "./fixtures.ts";

describe("first visit to the auctioneer", () => {
  it("compares a first-scan lead with its other rolls without price add-ons", async () => {
    const panel = await openAuctionHouse("fixture");

    await panel.firstMarket();
    await panel.openExpert();
    await panel.click("scan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 16 listings");

    const deals = await panel.read();

    expect(deals).toContain("Duskwoven Tunic of Intellect");
    expect(deals).toContain("Peer asks");
    expect(deals).toContain("185%");
    expect(deals).toContain("Sales: 0");
    expect(deals).not.toContain("Duskwoven Tunic of the Whale");

    await panel.capture("first-scan");
    await panel.click("compare");

    const siblings = await panel.read();

    expect(siblings).toContain("Duskwoven Tunic of the Whale");
    expect(siblings).toContain("No gain");
    expect(siblings).not.toContain("Lunar Robe");

    await panel.capture("comparison");
  });

  it("finds a roll outside the deal filters by name", async () => {
    const panel = await openAuctionHouse("fixture");

    await panel.firstMarket();
    await panel.openExpert();
    await panel.click("scan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 16 listings");

    await panel.click("allRolls");
    await panel.findRoll("Whale");

    const rolls = await panel.read();

    expect(rolls).toContain("Duskwoven Tunic of the Whale");
    expect(rolls).toContain("Lunar Robe of the Whale");
    expect(rolls).not.toContain("of Intellect");
  });
});

describe("reviewing a deal", () => {
  it("puts the wand with observed sales first when sorting by sale rate", async () => {
    const panel = await openPanel();

    await panel.click("suffixOrder");

    const byRate = await panel.read();

    expect(byRate).toContain("24h: 4/5 sold");
    expect(byRate).toContain("You 4/5");
    expect(byRate).toContain("R 42%");

    await panel.capture("sale-rate");
    await panel.click("suffixOrder");

    expect(await panel.read()).not.toContain("24h: 4/5 sold");
  });

  it("shows the selected wand’s 24-hour sales history", async () => {
    const panel = await openPanel();

    await panel.click("thirdRow");

    expect(await panel.read()).toContain("24h: 4/5 sold");

    await panel.capture("exit");
  });

  it("restores a skipped deal when the player refreshes", async () => {
    const panel = await openPanel();

    await panel.click("next");

    expect(await panel.read()).toContain("Page 2 / 2");

    await panel.click("skip");

    expect(await panel.read()).toContain("8 rows");

    await panel.click("refresh");

    expect(await panel.read()).toContain("9 rows");
  });

  it("lets a player undo a sale they entered by mistake", async () => {
    const panel = await openPanel();

    await panel.click("record");

    expect(await panel.read()).toContain("Record a missing sale");

    await panel.enterGold(2);
    await panel.capture("record");
    await panel.click("save");

    expect(await panel.read()).toContain("Manual entry");

    await panel.capture("sales");

    await panel.click("undo");

    expect(await panel.read()).not.toContain("Manual entry");
  });
});

describe("merchant resale", () => {
  it("shows the last auction ask on a merchant bundle after leaving the auction house", async () => {
    const scanned = await scanMarket();

    await scanned.click("close");
    await scanned.visitMerchant();

    const tooltip = await scanned.read();

    expect(tooltip).toContain("goldmaker · ask each");
    expect(tooltip).toContain("If 5 sell after 5% cut");
    expect(tooltip).toContain("Excludes lost deposits");
  });
});
