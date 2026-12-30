import { expect, it } from "vitest";

import { openAuctionHouse } from "./fixtures.ts";

it("checks the visible deal without opening a purchase review", async () => {
  const panel = await openAuctionHouse("fixture");

  await panel.buyerMarket();
  await panel.openPanel();
  await panel.click("appraisalScan");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 6 listings");

  await panel.click("live");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Review buy");

  const checked = await panel.read();

  expect(checked).toContain("Live on");
  expect(checked).not.toContain("Confirm Buy");
});

it("quotes all cheaper tiers and leaves the break-even stone behind", async () => {
  const panel = await openAuctionHouse("fixture");

  await panel.vendorDepth();
  await panel.openExpert();
  await panel.click("vendor");
  await panel.click("scan");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 3 listings");

  await panel.click("secondRow");

  expect(await panel.read()).toContain("All below vendor");

  await panel.click("belowVendor");

  expect(await panel.read()).toContain("Order 5");

  await panel.click("action");

  const review = await panel.read();

  expect(review).toContain("2 checked prices");
  expect(review).toMatch(/Projected gain[^~]*7/);
  expect(review).toContain("Bought 0");
  expect(review).toContain("Confirm Buy");

  await panel.capture("vendor-depth");
});
