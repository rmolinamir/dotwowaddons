import { onTestFinished } from "vitest";

import { launchBrowser } from "./uiforever.ts";

export async function openTestPage() {
  const browser = await launchBrowser();

  onTestFinished(async ({ task }) => {
    try {
      const page = browser.contexts()[0]?.pages()[0];
      if (task.result?.state === "fail" && page && !page.isClosed()) {
        await page.screenshot({ path: `test-results/failure-${task.id}.png` });
      }
    } finally {
      await browser.close();
    }
  });

  return browser.newPage({
    // Software rendering cost grows with canvas area. Use full resolution for guide images.
    viewport:
      process.env["UIFOREVER_HD"] === "1"
        ? { width: 3180, height: 2000 }
        : { width: 1600, height: 1050 },
    locale: "en-US",
  });
}
