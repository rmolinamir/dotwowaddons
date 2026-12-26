import { describe, expect, it } from "vitest";

import { openPanel, scanMarket } from "./fixtures.ts";

describe("reviewing a deal", () => {
  it("shows the selected wand’s 24-hour sales history", async () => {
    const panel = await openPanel();

    await panel.click("thirdRow");

    expect(await panel.read()).toContain("24h: 4/5 sold");

    await panel.capture("exit");
  });

  it("restores a skipped deal when the player refreshes", async () => {
    const panel = await openPanel();

    await panel.click("next");

    expect(await panel.read()).toContain("Page 2 / 2");

    await panel.click("skip");

    expect(await panel.read()).toContain("7 rows");

    await panel.click("refresh");

    expect(await panel.read()).toContain("8 rows");
  });

  it("lets a player undo a sale they entered by mistake", async () => {
    const panel = await openPanel();

    await panel.click("record");

    expect(await panel.read()).toContain("Record a missing sale");

    await panel.enterGold(2);
    await panel.capture("record");
    await panel.click("save");

    expect(await panel.read()).toContain("Manual entry");

    await panel.capture("sales");

    await panel.click("undo");

    expect(await panel.read()).not.toContain("Manual entry");
  });
});

describe("merchant resale", () => {
  it("shows the last auction ask on a merchant bundle after leaving the auction house", async () => {
    const scanned = await scanMarket();

    await scanned.click("close");
    await scanned.visitMerchant();

    const tooltip = await scanned.read();

    expect(tooltip).toContain("goldmaker · ask each");
    expect(tooltip).toContain("If 5 sell after 5% cut");
    expect(tooltip).toContain("Excludes lost deposits");
  });
});
