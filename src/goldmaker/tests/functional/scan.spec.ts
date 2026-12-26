import { describe, expect, it } from "vitest";

import { scanMarket } from "./fixtures.ts";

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
