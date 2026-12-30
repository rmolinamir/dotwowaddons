import { describe, expect, it } from "vitest";

import { openPanel, scanMarket } from "./fixtures.ts";

describe("material prices", () => {
  it("previews a rounded-up share without requesting a purchase", async () => {
    const panel = await scanMarket();

    await panel.click("materials");
    await panel.click("share");

    const preview = await panel.read();

    expect(preview).toContain("13 left at low");
    expect(preview).toContain("Bought 0");
    expect(preview).not.toContain("Confirm Buy");

    await panel.capture("share");
    await panel.click("action");

    expect(await panel.read()).toContain("Quantity 7 at");
  });

  it("filters the price ladder by exact item ID", async () => {
    const scanned = await scanMarket();

    await scanned.click("materials");

    const market = await scanned.read();

    expect(market).toContain("Wool Cloth");
    expect(market).toMatch(/20 at 25.*20 at 31.*10 at 40/);

    await scanned.searchMaterial("2589");

    const filtered = await scanned.read();

    expect(filtered).toContain("Linen Cloth");
    expect(filtered).not.toContain("Wool Cloth");
  });
});

describe("stopping a first scan", () => {
  it("keeps checked stock and discards unrelated rows", async () => {
    const panel = await openPanel();

    await panel.holdFirstBatch();
    await panel.click("materials");
    await panel.click("scan");

    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Read 250 / 251");

    const preview = await panel.read();

    expect(preview).toContain("Wool Cloth");
    expect(preview).toContain("Provisional");

    await panel.click("oneDay");
    await panel.click("action");
    await panel.click("confirm");
    await panel.click("scan");

    const stopped = await panel.read();

    expect(stopped).toContain("Check again");
    expect(stopped).not.toContain("Wool Cloth");

    await panel.click("checkAgain");

    const stock = await panel.read();

    expect(stock).toContain("Checked stock");
    expect(stock).not.toContain("Provisional");
    expect(stock).toMatch(/12 at 25.*20 at 31/);
    expect(stock).not.toContain("Wool Cloth");
    expect(stock).not.toContain("Confirm Buy");
  });
});

describe("material purchases", () => {
  it("checks the last purchase when the filtered list is empty", async () => {
    const scanned = await scanMarket();

    await scanned.click("materials");
    await scanned.searchMaterial("2589");
    await scanned.click("oneDay");
    await scanned.click("action");
    await scanned.click("confirm");

    const afterPurchase = await scanned.read();

    expect(afterPurchase).toContain("No matching materials.");
    expect(afterPurchase).toContain("Check again");

    await scanned.click("checkAgain");

    const fresh = await scanned.read();

    expect(fresh).toMatch(/12 at 25.*20 at 31/);
    expect(fresh).toContain("Bought 5");
    expect(fresh).not.toContain("Confirm Buy");

    await scanned.capture("restock");
  });

  it("buys one day of local sales only after confirmation", async () => {
    const scanned = await scanMarket();

    await scanned.click("materials");

    const supply = await scanned.read();

    expect(supply).toContain("Your sales in 7 days: 35 units");
    expect(supply).toContain("212.50");
    expect(supply).toContain("Use 1 day: 5");

    await scanned.click("oneDay");
    await scanned.capture("materials");
    await scanned.click("action");

    const quote = await scanned.read();

    expect(quote).toContain("Confirm Buy");
    expect(quote).toContain("Quantity 5 at");
    expect(quote).toContain("Bought 0");

    await scanned.click("confirm");

    expect(await scanned.read()).toContain("Bought 5");
  });
});

describe("auction house comparison", () => {
  it("shows both markets on a material with a recent neutral ask", async () => {
    const scanned = await scanMarket();

    await scanned.priorNeutralScan();
    await scanned.click("materials");
    await scanned.searchMaterial("2589");
    await scanned.hover("firstRow");

    const tooltip = await scanned.read();

    expect(tooltip).toContain("Scanned asks per unit, before fees");
    expect(tooltip).toContain("Horde (");
    expect(tooltip).toContain("Neutral (");
  });
});
