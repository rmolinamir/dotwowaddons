import { describe, expect, it } from "vitest";

import { openPanel, scanMarket } from "./fixtures.ts";

describe("following a resale plan", () => {
  it("carries the price reviewed for the boots through to a listing", async () => {
    const panel = await scanMarket();

    await panel.click("dip");
    await panel.click("action");

    const buy = await panel.read();

    expect(buy).toContain("Auction #701");
    expect(buy).toContain("Vendor gain");
    expect(buy).toContain("TSM base");

    await panel.capture("buy-plan");
    await panel.click("confirm");
    await panel.click("post");

    const bag = await panel.read();

    expect(bag).toContain("Buy plan");
    expect(bag).toContain("Min for profit each");
    expect(bag).toContain("TSM base");

    await panel.capture("plan");
    await panel.click("action");

    const post = await panel.read();

    expect(post).toContain("Gain if sold");
    expect(post).toContain("Confirm Post");

    await panel.capture("post-plan");
  });
});

describe("selling an item from bags", () => {
  it("shows the deposit and total before the player commits", async () => {
    const panel = await openPanel();

    await panel.click("post");
    await panel.capture("post");
    await panel.click("action");

    const review = await panel.read();

    expect(review).toContain("Confirm Post");
    expect(review).toContain("Deposit");
    expect(review).toContain("Total");

    await panel.click("back");

    expect(await panel.read()).toContain("Review canceled");
  });

  it("cancels the exact listing the player just posted", async () => {
    const panel = await openPanel();

    await panel.click("post");
    await panel.click("action");

    expect(await panel.read()).toContain("Confirm Post");

    await panel.click("confirm");

    expect(await panel.read()).toContain("Auction posted");

    await panel.click("cancel");
    await panel.click("action");

    const review = await panel.read();

    expect(review).toContain("Confirm Cancel");
    expect(review).toContain("Auction #901");

    await panel.click("confirm");

    expect(await panel.read()).toContain("Auction canceled");
  });
});
