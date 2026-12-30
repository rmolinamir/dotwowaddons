import { expect, it } from "vitest";

import { openAuctionHouse } from "./fixtures.ts";

it("explains the profit on a reposted wand with its cancellation costs", async () => {
  const panel = await openAuctionHouse("fixture");

  await panel.settledFlip();
  await panel.openPanel();
  await panel.click("myFlips");

  const report = await panel.read();

  expect(report).toContain("Sold 1");
  expect(report).toContain("Profitable 1");
  expect(report).toContain("of Shadow Wrath");

  await panel.capture("flips");
  await panel.click("firstFlip");

  const detail = await panel.read();

  expect(detail).toContain("Verified sale after 2.0h");
  expect(detail).toContain("Cancel fee");
  expect(detail).toContain("179.5%");

  await panel.capture("flip-detail");
});
