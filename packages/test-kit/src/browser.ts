import { test } from "vitest";
import { launchBrowser } from "./uiforever.ts";

// Share the executable, never the browser context, saved data or add-on state.
export const browserTest = test
  // biome-ignore lint/correctness/noEmptyPattern: Vitest requires a destructured fixture argument even without dependencies.
  .extend("browser", { scope: "file" }, async ({}, { onCleanup }) => {
    const browser = await launchBrowser();

    onCleanup(() => browser.close());

    return browser;
  })
  .extend("page", async ({ browser, task }, { onCleanup }) => {
    const page = await browser.newPage({
      viewport: { width: 3180, height: 2000 },
      locale: "en-US",
    });

    onCleanup(async () => {
      try {
        if (task.result?.state === "fail" && !page.isClosed()) {
          await page.screenshot({ path: `test-results/failure-${task.id}.png` });
        }
      } finally {
        await page.context().close();
      }
    });

    return page;
  });
