import { expect, it } from "vitest";

import { scanMarket } from "./fixtures.ts";

it("warns about the loss on a partial purchase before and during review", async () => {
  const panel = await scanMarket();

  await panel.click("materials");
  await panel.click("share");

  const preview = await panel.read();

  expect(preview).toMatch(/13 left at 25.*If sold there.*-9/);
  expect(preview).toContain("Min for profit 27");
  expect(preview).toContain("13 units below");
  expect(preview).not.toContain("Confirm Buy");

  await panel.capture("materials-resale");
  await panel.click("action");

  const review = await panel.read();

  expect(review).toContain("Confirm Buy");
  expect(review).toMatch(
    /Quantity 7 at 25[^~]*13 left at 25[^~]*If sold there[^~]*-9[^~]*13 units below/,
  );
  expect(review).toContain("Bought 0");

  await panel.capture("materials-review");
});

it("shows the next competing ask in Dip Watch when the order clears the lowest price", async () => {
  const panel = await scanMarket();

  await panel.click("dip");
  await panel.click("secondRow");

  const single = await panel.read();

  expect(single).toContain("Linen Cloth");
  expect(single).toContain("19 left at 25");

  await panel.enterQuantity(20);

  const batch = await panel.read();

  expect(batch).toContain("TSM DBMarket 45");
  expect(batch).toMatch(/20 left at 31.*If sold there.*\+89/);
  expect(batch).toContain("0 units below");
  expect(batch).not.toContain("Confirm Buy");

  await panel.capture("dip-resale");
});
