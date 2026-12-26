import { launchBrowser } from "@dotwowaddons/test-kit/uiforever";
import type { Browser, Page } from "playwright";
import { afterAll, afterEach, beforeAll, describe, expect, it } from "vitest";
import { openGoldmaker } from "./goldmaker.js";

// One stateful player journey. Stop on the first failure so later actions never
// run against a different screen. Each step gets its own JUnit result.
describe("goldmaker on WoW Forever", () => {
  let browser: Browser;
  let page: Page;
  let panel: Awaited<ReturnType<typeof openGoldmaker>>;
  beforeAll(async () => {
    browser = await launchBrowser();
    page = await browser.newPage({ viewport: { width: 3180, height: 2000 }, locale: "en-US" });
    panel = await openGoldmaker(page);
  });
  afterEach(async ({ task }) => {
    if (task.result?.state === "fail" && page && !page.isClosed())
      await page.screenshot({ path: "test-results/failure.png" });
  });
  afterAll(async () => {
    await browser?.close();
  });
  it("Load unmodified ZIP and check empty state", async () => {
    await panel.load("clean");
    await panel.openPanel();
    expect(await panel.read()).toContain("Click Full Scan to find gear");
    await panel.capture("empty");
  });
  it("Reload with test providers and click the launcher", async () => {
    await panel.load("fixture");
    await panel.launch();
    const view = await panel.read();
    expect(view).toContain("3 match filters");
    expect(view).toContain("Lunar Wand of Shadow Wrath");
    expect(view).toContain("435%");
    await panel.capture("suffix");
    await panel.click("thirdRow");
    expect(await panel.read()).toContain("24h: 4/5 sold");
    await panel.capture("exit");
  });
  it("Page, skip, restore and review vendor profit", async () => {
    await panel.click("next");
    expect(await panel.read()).toContain("Page 2 / 2");
    await panel.click("skip");
    expect(await panel.read()).toContain("7 rows");
    await panel.click("refresh");
    expect(await panel.read()).toContain("8 rows");
    await panel.click("vendor");
    expect(await panel.read()).toContain("Vendor returns");
    await panel.capture("vendor");
  });
  it("Record a gross sale, undo it", async () => {
    await panel.click("suffix");
    await panel.click("record");
    expect(await panel.read()).toContain("Record a missing sale");
    await panel.click("gold");
    await page.keyboard.press("2");
    await panel.capture("record");
    await panel.click("save");
    expect(await panel.read()).toContain("Manual entry");
    await panel.capture("sales");
    await panel.click("undo");
    expect(await panel.read()).not.toContain("Manual entry");
  });
  it("Scan multiple items and recheck a selected buyout", async () => {
    await panel.click("scan");
    await expect.poll(panel.read, { timeout: 30000 }).toContain("Scanned 8 listings");
    const vendor = await panel.read();
    expect(vendor).toContain("Travel Boots of the Bear");
    expect(vendor).toContain("Lunar Wand of the Eagle");
    await panel.click("check");
    expect(await panel.read()).toContain("Price confirmed");
    await panel.capture("scan");
  });
  it("Back out, then confirm a gear buyout", async () => {
    await panel.click("action");
    expect(await panel.read()).toContain("Auction #701");
    await panel.capture("buy");
    await panel.click("back");
    expect(await panel.read()).toContain("Bought 0");
    await panel.click("action");
    expect(await panel.read()).toContain("Confirm Buy");
    await panel.click("confirm");
    expect(await panel.read()).toContain("Bought 1");
  });
  it("Buy a commodity and compare disenchant value", async () => {
    await panel.click("dip");
    const dip = await panel.read();
    expect(dip).toContain("TSM DBMarket");
    expect(dip).not.toContain("Price confirmed");
    await panel.capture("dip");
    await panel.click("materials");
    const supply = await panel.read();
    expect(supply).toContain("Your sales in 7 days: 35 units");
    expect(supply).toContain("212.50");
    expect(supply).toContain("Use 1 day: 5");
    expect(supply).toContain("Wool Cloth");
    expect(supply).toMatch(/20 at 25.*20 at 31.*10 at 40/);
    await panel.click("materialSearch");
    await page.keyboard.type("2589");
    await page.keyboard.press("Enter");
    const filtered = await panel.read();
    expect(filtered).not.toContain("Wool Cloth");
    expect(filtered).toContain("Linen Cloth");
    await panel.click("oneDay");
    await panel.capture("materials");
    await panel.click("action");
    const quote = await panel.read();
    expect(quote).toContain("Confirm Buy");
    expect(quote).toContain("Quantity 5 at");
    await panel.click("confirm");
    expect(await panel.read()).toContain("Bought 6");
    await panel.click("disenchant");
    expect(await panel.read()).toContain("TSM Destroy");
  });
  it("Post the bag item and cancel the listing", async () => {
    await panel.click("post");
    await panel.capture("post");
    await panel.click("action");
    const listing = await panel.read();
    expect(listing).toContain("Confirm Post");
    expect(listing).toContain("Deposit");
    expect(listing).toContain("Total");
    await panel.click("back");
    expect(await panel.read()).toContain("Review canceled");
    await panel.click("action");
    expect(await panel.read()).toContain("Confirm Post");
    await panel.click("confirm");
    expect(await panel.read()).toContain("Auction posted");
    await panel.click("cancel");
    await panel.click("action");
    const cancellation = await panel.read();
    expect(cancellation).toContain("Confirm Cancel");
    expect(cancellation).toContain("Auction #901");
    await panel.click("confirm");
    expect(await panel.read()).toContain("Auction canceled");
    await panel.click("suffix");
    expect(await panel.read()).toContain("435%");
    await panel.click("lastSearch");
    expect(await panel.read()).toContain("Latest item search");
    await panel.click("close");
    expect(await panel.read()).toBe("");
  });
});
