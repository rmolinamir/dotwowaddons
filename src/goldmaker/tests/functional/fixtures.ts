import { openTestPage } from "@dotwowaddons/test-kit/browser";
import { expect } from "vitest";

import { openGoldmaker } from "./goldmaker.ts";

export async function openAuctionHouse(zip: "clean" | "fixture") {
  const client = await openGoldmaker(await openTestPage());

  await client.load(zip);

  return client;
}

export async function openPanel() {
  const panel = await openAuctionHouse("fixture");

  await panel.pauseReviewClock();
  await panel.openExpert();

  return panel;
}

export async function scanMarket() {
  const panel = await openPanel();

  await panel.click("vendor");

  await panel.click("scan");
  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 8 listings");

  return panel;
}
