import { expect, it } from "vitest";

import { openAuctionHouse } from "./fixtures.ts";

it("finds multiple suffixes from one named watch", async () => {
  const panel = await openAuctionHouse("fixture");

  await panel.openPanel();
  await panel.createWatch("Casters", "Frozen Wrath, Shadow Wrath");

  expect(await panel.read()).toContain("Show matches (2)");

  await panel.click("watchMatches");

  const matches = await panel.read();

  expect(matches).toContain("Lunar Wand of Frozen Wrath");
  expect(matches).toContain("Lunar Wand of Shadow Wrath");
  expect(matches).not.toContain("Lunar Wand of Fiery Wrath");
});

it("returns to an exact roll through its saved watch", async () => {
  const panel = await openAuctionHouse("fixture");

  await panel.openPanel();
  await panel.click("watchRoll");
  await panel.capture("watch-rule");
  await panel.click("saveWatch");

  expect(await panel.read()).toContain("Show matches (1)");

  await panel.capture("watches");
  await panel.click("watchMatches");

  const matches = await panel.read();

  expect(matches).toContain("Exit watches");
  expect(matches).toContain("Lunar Wand of Shadow Wrath");
  expect(matches).not.toContain("Lunar Wand of the Eagle");

  await panel.click("appraise");

  expect(await panel.read()).toContain("Edit watch");
});

it("pauses a saved watch without removing it", async () => {
  const panel = await openAuctionHouse("fixture");

  await panel.openPanel();
  await panel.click("watchRoll");
  await panel.click("saveWatch");
  await panel.click("pauseWatch");

  const paused = await panel.read();

  expect(paused).toContain("Show matches (0)");
  expect(paused).toContain("Resume");
});
