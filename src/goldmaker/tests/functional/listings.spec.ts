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

it("checks the new competition after collecting cloth and backs out of a loss", async () => {
  const panel = await openPanel();

  await panel.linenMarket();
  await panel.click("materials");
  await panel.click("scan");

  await expect.poll(panel.read, { timeout: 30_000 }).toContain("Scanned 1 listing");

  await panel.enterQuantity(5);
  await panel.click("action");

  expect(await panel.read()).toContain("Quantity 5 at 25");

  await panel.click("confirm");

  expect(await panel.read()).toContain("Bought 5");

  await panel.click("close");

  expect(await panel.read()).toBe("");

  await panel.collectClothAndReturn();
  await panel.openPanel();
  await panel.click("post");

  const bag = await panel.read();

  expect(bag).toContain("Linen Cloth");
  expect(bag).toContain("Paid for 5");
  expect(bag).not.toContain("Checked stock");
  expect(bag).not.toContain("TSM base");

  await panel.click("check");

  const stock = await panel.read();

  expect(stock).toContain("Checked stock");
  expect(stock).toContain("12 at 25");
  expect(stock).toContain("12 below 27");
  expect(stock).toMatch(/Gain if sold[^~]*-7/);
  expect(stock).not.toContain("Confirm Post");

  await panel.capture("bag-stock");
  await panel.click("action");

  const review = await panel.read();

  expect(review).toContain("Confirm Post");
  expect(review).toMatch(/Quantity 5[^~]*Gain if sold[^~]*-7[^~]*Min for profit each 27/);

  await panel.capture("bag-review");
  await panel.click("back");

  expect(await panel.read()).toContain("Review canceled");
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
