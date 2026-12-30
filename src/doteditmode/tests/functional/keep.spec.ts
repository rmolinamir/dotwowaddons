import { expect, it } from "vitest";

import { startEditor } from "./driver.ts";

it("changes the anchor without moving the scaled Focus Frame", async () => {
  const panel = await startEditor();
  const focus = await panel.select("FocusFrame");
  const before = focus.split("corner ")[1];

  expect(before).toBeDefined();

  await panel.click("frameTopLeft");
  await panel.click("screenCenter");
  await panel.click("keep");
  await panel.click("apply");

  const result = await panel.read();

  expect(result).toContain("anchor TOPLEFT CENTER");
  expect(result.split("corner ")[1]).toBe(before);
});
