import { expect, it } from "vitest";

import { openPanel } from "./fixtures.ts";

async function scanWithOneSilver() {
  const panel = await openPanel();

  await panel.vendorBudget();
  await panel.click("vendor");
  await panel.click("scan");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 3 listings");

  return panel;
}

it("spends one silver on the best affordable vendor batch only after confirmation", async () => {
  const panel = await scanWithOneSilver();
  const offers = await panel.read();

  expect(offers).toMatch(/Max gain.*Rough Stone.*Practice Blade.*Battle Axe/);
  expect(offers).toContain("Max 20 units");
  expect(offers).toContain("Max affordable");

  await panel.click("maxAffordable");

  const preview = await panel.read();

  expect(preview).toContain("Order 20");
  expect(preview).toContain("Bought 0");
  expect(preview).not.toContain("Confirm Buy");

  await panel.capture("vendor-budget");
  await panel.click("action");

  const quote = await panel.read();

  expect(quote).toContain("Quantity 20 at 5");
  expect(quote).toContain("Vendor payout");
  expect(quote).toMatch(/Projected gain[^~]*40/);
  expect(quote).toContain("Bought 0");
  expect(quote).toContain("Confirm Buy");

  await panel.capture("vendor-quote");
  await panel.click("confirm");

  expect(await panel.read()).toContain("Bought 20");
});

it("checks fresh stock after collecting the purchase and selling it to a merchant", async () => {
  const panel = await scanWithOneSilver();

  await panel.click("maxAffordable");
  await panel.click("action");

  expect(await panel.read()).toContain("Quantity 20 at 5");

  await panel.click("confirm");

  expect(await panel.read()).toContain("Bought 20");

  await panel.click("close");

  expect(await panel.read()).toBe("");

  await panel.sellStoneAndReturn();
  await panel.openPanel();

  const reopened = await panel.read();

  expect(reopened).toContain("Rough Stone");
  expect(reopened).toContain("Stock unknown");
  expect(reopened).toContain("Check again");
  expect(reopened).not.toContain("Max 20 units");
  expect(reopened).not.toContain("Confirm Buy");

  await panel.capture("vendor-reopen");
  await panel.click("checkAgain");

  await expect.poll(panel.read).toContain("Checked stock");

  const fresh = await panel.read();

  expect(fresh).toContain("Max 11 units");
  expect(fresh).toContain("Spend 66");
  expect(fresh).toMatch(/Gain[^~]*\+11/);
  expect(fresh).not.toContain("Confirm Buy");

  await panel.capture("vendor-return");
  await panel.click("maxAffordable");
  await panel.click("action");

  expect(await panel.read()).toContain("Quantity 11 at 6");
});
