import { describe, expect, it } from "vitest";

import { openAuctionHouse } from "./fixtures.ts";

async function openBuyerGuide() {
  const panel = await openAuctionHouse("fixture");
  await panel.buyerMarket();
  await panel.openPanel();
  await panel.click("scan");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 6 listings");

  await panel.click("gearGuide");
  return panel;
}

describe("deciding how much to pay", () => {
  it("shows which optional sources supplied data for the selected roll", async () => {
    const panel = await openBuyerGuide();

    await panel.hover("tsmStatus");

    const pick = await panel.read();

    expect(pick).toContain("Market + sale rate");
    expect(pick).toContain("Regional sale rate 42.00%");
    expect(pick).toContain("Data in scan");

    await panel.findRoll("L37");
    await panel.hover("levelingStatus");

    const calculated = await panel.read();

    expect(calculated).toContain("Regional sale rate");
    expect(calculated).toContain("Forever Leveling BiS");
    expect(calculated).toContain("A stat fit suggests a buyer");
    expect(calculated).not.toContain("Data in scan");
    expect(calculated).not.toContain("Market + sale rate");

    await panel.capture("source-status");
  });

  it("reconsiders a supported purchase when the required return increases", async () => {
    const panel = await openBuyerGuide();

    const advice = await panel.read();

    expect(advice).toContain("Buy up to");
    expect(advice).toContain("Relist");
    expect(advice).toContain("Net gain");
    expect(advice).toContain("L20 BiS pick Frost Mage");
    expect(advice).toContain("Positive 24h return");

    await panel.capture("recommendations");

    await panel.findRoll("Ivycloth");
    await panel.setMinProfit(200);

    const revised = await panel.read();

    expect(revised).toContain("Below minimum return");
    expect(revised).toContain("Pass");
    expect(revised).toContain("Bought 0");
  });

  it("finds a calculated buyer between guide levels without calling it a pick", async () => {
    const panel = await openBuyerGuide();

    await panel.findRoll("L37");

    const advice = await panel.read();

    expect(advice).toContain("Stargazer Robe of Frozen Wrath");
    expect(advice).toContain("L37 Stat fit Frost Mage");
    expect(advice).toContain("Stat fit only");
    expect(advice).not.toContain("BiS pick");

    await panel.capture("gear-fit");
  });
});
