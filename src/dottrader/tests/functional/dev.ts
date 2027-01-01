import { launchBrowser } from "@dotwowaddons/test-kit/uiforever";

import { openDottrader } from "./dottrader.ts";

const browser = await launchBrowser(false);

try {
  const page = await browser.newPage({ viewport: null, locale: "en-US" });
  const panel = await openDottrader(page);

  await panel.load("fixture");
  await panel.openPanel();

  console.log("dottrader is open with simulated auctions. Close Chromium to exit.");

  if (process.argv.includes("--smoke")) {
    if (!(await panel.read()).includes("Lunar Wand")) {
      throw new Error("Missing sample auction");
    }
  } else {
    await page.waitForEvent("close", { timeout: 0 });
  }
} finally {
  await browser.close();
}
