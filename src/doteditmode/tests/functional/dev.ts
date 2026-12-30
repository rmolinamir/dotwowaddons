import { launchBrowser } from "@dotwowaddons/test-kit/uiforever";

import { openAlignment } from "./driver.ts";

const smoke = process.argv.includes("--smoke");
const browser = await launchBrowser(smoke);

try {
  const page = await browser.newPage({
    viewport: smoke ? { width: 1600, height: 1050 } : null,
    locale: "en-US",
  });
  const panel = await openAlignment(page);

  if (!(await panel.read()).includes("PlayerFrame ~ Alignment")) {
    throw new Error("Missing alignment panel");
  }
  console.log("doteditmode is open in Edit Mode. Close Chromium to exit.");
  if (!smoke) {
    await page.waitForEvent("close", { timeout: 0 });
  }
} finally {
  await browser.close();
}
