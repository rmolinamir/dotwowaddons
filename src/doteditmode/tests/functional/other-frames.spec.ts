import { expect, it } from "vitest";

import { startEditor } from "./driver.ts";

it.each(["MinimapCluster", "BuffFrame", "DebuffFrame"] as const)(
  "aligns the top left of %s to screen center",
  async (frame) => {
    const panel = await startEditor();
    await panel.select(frame);
    await panel.click("frameTopLeft");
    await panel.click("screenCenter");
    await panel.click("zero");
    await panel.click("apply");

    const preview = await panel.read();

    expect(preview).toContain(frame + " ~ Alignment");
    expect(preview).toContain("anchor TOPLEFT CENTER 0.00 0.00");
    expect(preview).toContain("corner 0.00 0.00");
  },
);
