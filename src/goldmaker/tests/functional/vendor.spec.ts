import { expect, it } from "vitest";

import { openPanel } from "./fixtures.ts";

it("spends one silver on the best affordable vendor batch only after confirmation", async () => {
  const panel = await openPanel();

  await panel.vendorBudget();
  await panel.click("vendor");
  await panel.click("scan");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 3 listings");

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
