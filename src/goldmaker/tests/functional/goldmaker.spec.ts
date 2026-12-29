import { describe, expect, it } from "vitest";

import { openAuctionHouse, openPanel, scanMarket } from "./fixtures.ts";

describe("opening Goldmaker", () => {
  it("guides a new player to Full Scan when the installed ZIP has no history", async () => {
    const client = await openAuctionHouse("clean");

    await client.openPanel();

    expect(await client.read()).toContain("Click Full Scan to find gear");

    await client.capture("empty");
  });

  it("opens the ranked deals from the auction house tab", async () => {
    const market = await openAuctionHouse("fixture");

    await market.launch();

    const deals = await market.read();

    expect(deals).toContain("4 match filters");
    expect(deals).toContain("Lunar Wand of Shadow Wrath");
    expect(deals).toContain("435%");

    await market.capture("suffix");

    await market.click("close");

    expect(await market.read()).toBe("");
  });
});

describe("moving between auction tabs", () => {
  it("matches Auctions in size, alignment and spacing on both sides of a click", async () => {
    const client = await openAuctionHouse("clean");

    const inactive = await client.tabLayout();

    expect(inactive.goldmaker).toBe(inactive.auctions);

    await client.openPanel();

    const selected = await client.tabLayout();

    expect(selected.goldmaker).toBe(selected.auctions);
  });

  it("uses Shift-click to find a wand on Buy and returns to the same list", async () => {
    const market = await openPanel();

    await market.searchFirstRow();

    expect(await market.read()).toContain("[Buy] Lunar Wand");

    await market.capture("browse");
    await market.click("goldmaker");

    expect(await market.read()).toContain("Lunar Wand of Shadow Wrath");
  });

  it("dismisses a buy review when the player visits another tab", async () => {
    const market = await scanMarket();

    await market.click("action");

    expect(await market.read()).toContain("Auction #701");

    await market.click("browse");

    expect(await market.read()).toContain("[Buy]");

    await market.click("goldmaker");
    const queue = await market.read();

    expect(queue).toContain("Travel Boots of the Bear");
    expect(queue).toContain("Bought 0");
    expect(queue).not.toContain("Confirm Buy");
  });
});
