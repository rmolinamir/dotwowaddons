import { expect, it } from "vitest";

import { startEditor } from "./driver.ts";

it("keeps a saved corner at the same offset through a reload and a wider screen", async () => {
  const panel = await startEditor(true);
  await panel.click("frameTopLeft");
  await panel.click("screenCenter");
  await panel.enter("x", 12);
  await panel.enter("y", -10);
  await panel.click("apply");

  expect(await panel.read()).toContain("Use Save or Revert Changes");

  await panel.click("save");

  expect(await panel.reload()).toBe("1.78 AnchorLab TOPLEFT CENTER ~ corner 12.00 -10.00");
  expect(await panel.widen()).toBe("2.39 AnchorLab TOPLEFT CENTER ~ corner 12.00 -10.00");
});
