import { expect, it } from "vitest";

import { startEditor } from "./driver.ts";

it("restores the original alignment with Blizzard's Revert Changes button", async () => {
  const panel = await startEditor();
  const original = await panel.read();

  await panel.click("frameTopLeft");
  await panel.click("screenCenter");
  await panel.click("zero");
  await panel.click("apply");

  expect(await panel.read()).toContain("anchor TOPLEFT CENTER 0.00 0.00");

  await panel.click("revert");

  expect(await panel.read()).toBe(original);
});
