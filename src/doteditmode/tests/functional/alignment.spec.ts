import { expect, it } from "vitest";

import { startEditor } from "./driver.ts";

it("previews a signed offset from screen center on the Player Frame", async () => {
  const panel = await startEditor();
  await panel.click("frameTopLeft");
  await panel.click("screenCenter");
  await panel.enter("x", 12);
  await panel.enter("y", -10);

  const draft = await panel.read();

  expect(draft).toContain("Top left to screen center");
  expect(draft).toContain("ready");

  await panel.capture("alignment");
  await panel.click("apply");

  const applied = await panel.read();

  expect(applied).toContain("anchor TOPLEFT CENTER 12.00 -10.00");
  expect(applied).toContain("corner 12.00 -10.00");
  expect(applied).toContain("create a layout");

  await panel.capture("applied");
});
