import { describe, expect } from "vitest";
import { it } from "./fixtures.ts";

describe("opening Goldmaker", () => {
  it("guides a new player to Full Scan when the installed ZIP has no history", async ({
    client,
  }) => {
    await client.load("clean");
    await client.openPanel();

    expect(await client.read()).toContain("Click Full Scan to find gear");

    await client.capture("empty");
  });

  it("opens the ranked deals from the auction house button", async ({ market }) => {
    await market.launch();

    const deals = await market.read();

    expect(deals).toContain("3 match filters");
    expect(deals).toContain("Lunar Wand of Shadow Wrath");
    expect(deals).toContain("435%");

    await market.capture("suffix");

    await market.click("close");

    expect(await market.read()).toBe("");
  });
});
