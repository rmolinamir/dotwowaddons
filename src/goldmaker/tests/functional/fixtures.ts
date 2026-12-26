import { browserTest } from "@dotwowaddons/test-kit/browser";
import { expect } from "vitest";
import { openGoldmaker } from "./goldmaker.ts";

export const it = browserTest
  .extend("client", async ({ page }) => openGoldmaker(page))
  .extend("market", async ({ client }) => {
    await client.load("fixture");

    return client;
  })
  .extend("panel", async ({ market }) => {
    await market.openPanel();

    return market;
  })
  .extend("scanned", async ({ panel }) => {
    await panel.click("scan");
    await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 8 listings");

    return panel;
  });
