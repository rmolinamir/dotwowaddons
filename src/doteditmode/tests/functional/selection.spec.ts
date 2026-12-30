import { expect, it } from "vitest";

import { startEditor } from "./driver.ts";

it("drops the previous draft and hides the grids on a managed group", async () => {
  const panel = await startEditor();
  await panel.click("frameTopLeft");
  await panel.click("screenCenter");

  const target = await panel.select("TargetFrame");

  expect(target).toContain("TargetFrame ~ Alignment");
  expect(target).not.toContain("Top left to screen center");

  expect(await panel.select("PartyFrame")).toBe("hidden");
});
