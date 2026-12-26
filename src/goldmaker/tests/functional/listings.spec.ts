import { describe, expect } from "vitest";
import { it } from "./fixtures.ts";

describe("selling an item from bags", () => {
  it("shows the deposit and total before the player commits", async ({ panel }) => {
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

  it("cancels the exact listing the player just posted", async ({ panel }) => {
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
