import { describe, expect, it } from "vitest";

import { openPanel, scanMarket } from "./fixtures.ts";

describe("checking live results", () => {
  it("removes the boots when a fresh search confirms another buyer took them", async () => {
    const panel = await scanMarket();

    await panel.loseAuction();
    await panel.click("action");

    expect(await panel.read()).toContain("Auction #701");

    await panel.click("confirm");

    const result = await panel.read();

    expect(result).toContain("Listing gone. Removed.");
    expect(result).not.toContain("Travel Boots of the Bear");
    expect(result).toContain("Bought 0");
  });

  it("asks the player to reconsider a dip when a cheaper copy limits resale", async () => {
    const panel = await scanMarket();

    await panel.click("dip");

    expect(await panel.read()).toContain("Travel Boots of the Bear");

    await panel.addCheaperBoots();
    await panel.click("action");

    const estimate = await panel.read();

    expect(estimate).toContain("New competition");
    expect(estimate).toContain("A cheaper copy limits resale");
    expect(estimate).not.toContain("Confirm Buy");

    await panel.capture("competition");
  });

  it("opens a buy review for a live bargain before the last batch arrives", async () => {
    const panel = await openPanel();

    await panel.holdFirstBatch();
    await panel.click("vendor");
    await panel.click("scan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Read 250 / 251");

    expect(await panel.read()).toContain("Travel Boots of the Bear");

    await panel.capture("live-scan");
    await panel.click("action");

    expect(await panel.read()).toContain("Auction #701");

    await panel.click("back");

    expect(await panel.read()).toContain("Bought 0");
  });
});

describe("full auction scan", () => {
  it("compares vendor returns across items and returns to the last search", async () => {
    const scanned = await scanMarket();

    await scanned.click("suffix");

    expect(await scanned.read()).toContain("435%");

    await scanned.click("vendor");
    const vendor = await scanned.read();

    expect(vendor).toContain("Vendor returns");
    expect(vendor).toContain("Travel Boots of the Bear");
    expect(vendor).toContain("Lunar Wand of the Eagle");

    await scanned.capture("vendor");

    await scanned.click("lastSearch");

    expect(await scanned.read()).toContain("Latest item search");
  });

  it("buys the checked boots only after the player confirms", async () => {
    const scanned = await scanMarket();

    await scanned.click("check");

    expect(await scanned.read()).toContain("Price confirmed");

    await scanned.capture("scan");

    await scanned.click("action");

    expect(await scanned.read()).toContain("Auction #701");

    await scanned.capture("buy");

    await scanned.click("back");

    expect(await scanned.read()).toContain("Bought 0");

    await scanned.click("action");

    expect(await scanned.read()).toContain("Confirm Buy");

    await scanned.click("confirm");

    expect(await scanned.read()).toContain("Bought 1");
  });

  it("changes the valuation source when switching from dips to disenchanting", async () => {
    const scanned = await scanMarket();

    await scanned.click("check");

    expect(await scanned.read()).toContain("Price confirmed");

    await scanned.click("dip");

    const dip = await scanned.read();

    expect(dip).toContain("TSM DBMarket");
    expect(dip).not.toContain("Price confirmed");

    await scanned.capture("dip");

    await scanned.click("disenchant");

    expect(await scanned.read()).toContain("TSM Destroy");
  });
});
