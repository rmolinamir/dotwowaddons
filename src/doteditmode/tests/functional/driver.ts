import { readFileSync } from "node:fs";

import { openTestPage } from "@dotwowaddons/test-kit/browser";
import { openForever } from "@dotwowaddons/test-kit/uiforever";
import type { Page } from "playwright";

const probe = readFileSync(new URL("./probe.lua", import.meta.url), "utf8").replace(/\s+/g, " ");

const controls = {
  frameTopLeft: [37, 75],
  screenCenter: [192, 102],
  keep: [91, 219],
  zero: [204, 219],
  apply: [304, 219],
  x: [319, 78],
  y: [319, 120],
} as const;

type FrameName =
  | "PlayerFrame"
  | "TargetFrame"
  | "FocusFrame"
  | "BuffFrame"
  | "DebuffFrame"
  | "MinimapCluster"
  | "PartyFrame";

export async function openAlignment(page: Page, custom = false) {
  const { body, canvas, healthy, lua, load, visible, gone } = await openForever(
    page,
    "doteditmode",
  );
  await load("clean");
  await lua(probe);
  await lua("ShowUIPanel(EditModeManagerFrame)");
  if (custom) {
    await lua(
      'local m=EditModeManagerFrame m:MakeNewLayout(CopyTable(m:GetActiveLayoutInfo()),Enum.EditModeLayoutType.Character,"AnchorLab",false)',
    );
  }
  let sequence = 0;

  async function query(name: "DotAlignRead" | "DotAlignBounds" | "DotAlignSaved") {
    const id = ++sequence;
    const start = "DA_RESULT" + id + " ";
    const end = " DA_END" + id;
    await lua(`DotAlignProbe("${id}",${name})`);
    await visible(end);
    const output = (await body.innerText()).split(start)[1]?.split(end)[0];
    if (!output) {
      throw new Error("Missing alignment probe " + name);
    }
    await healthy();
    return output.trim();
  }
  const read = () => query("DotAlignRead");

  async function select(frame: FrameName) {
    await lua(`EditModeManagerFrame:SelectSystem(${frame})`);
    return read();
  }

  // The game surface fits inside the canvas. Read native positions again after each selection.
  async function measure() {
    const fields = (await query("DotAlignBounds")).split(/\s+/).map(Number);
    function next() {
      const value = fields.shift();
      if (value === undefined || !Number.isFinite(value)) {
        throw new Error("Missing native dialog measurement");
      }
      return value;
    }
    const width = next();
    const height = next();
    const box = await canvas.boundingBox();
    if (!box) {
      throw new Error("Missing game canvas");
    }
    const scale = Math.min(box.width / width, box.height / height);
    const x = (value: number) => box.x + box.width / 2 + (value - width / 2) * scale;
    const y = (value: number) => box.y + box.height / 2 + (height / 2 - value) * scale;

    return {
      scale,
      x,
      y,
      left: next(),
      top: next(),
      dialogLeft: next(),
      dialogTop: next(),
      dialogWidth: next(),
      dialogBottom: next(),
      revertX: next(),
      revertY: next(),
      saveX: next(),
      saveY: next(),
    };
  }

  async function click(control: keyof typeof controls | "revert" | "save") {
    const { x, y, left, top, revertX, revertY, saveX, saveY } = await measure();
    if (control === "revert") {
      await page.mouse.click(x(revertX), y(revertY));
      return;
    }
    if (control === "save") {
      await page.mouse.click(x(saveX), y(saveY));
      return;
    }
    const [dx, dy] = controls[control];
    await page.mouse.click(x(left + dx), y(top - dy));
  }

  async function enter(field: "x" | "y", value: number) {
    await click(field);
    await page.keyboard.press("Control+a");
    await page.keyboard.press("Backspace");
    await page.keyboard.type(String(value));
    await page.keyboard.press("Enter");
  }

  async function capture(name: string) {
    const { x, y, scale, dialogLeft, dialogTop, dialogWidth, dialogBottom, top, left } =
      await measure();
    const clipLeft = Math.min(dialogLeft, left);
    const clipTop = Math.max(dialogTop, top);
    await page.mouse.move(20, 20);
    await page.waitForTimeout(1000);
    await page.screenshot({
      path: "test-results/" + name + ".png",
      clip: {
        x: x(clipLeft - 8),
        y: y(clipTop + 8),
        width: (Math.max(dialogLeft + dialogWidth, left + 383) - clipLeft + 16) * scale,
        height: (clipTop - Math.min(dialogBottom, top - 251) + 16) * scale,
      },
    });
  }

  async function reload() {
    await page.getByText("/reload", { exact: true }).first().click();
    await visible("Reloading UI", 30000);
    await gone("Reloading UI");
    await lua(probe);
    return query("DotAlignSaved");
  }

  async function widen() {
    const choice = page.locator("option[value='3440x1440']").first();
    if (!(await choice.count())) {
      await page
        .getByText(/2560 × 1440/)
        .first()
        .click();
    }
    await choice.locator("xpath=ancestor::select").selectOption("3440x1440", { force: true });
    await visible(/3440 × 1440/);
    await gone("Reloading UI");
    await lua(probe);
    return query("DotAlignSaved");
  }

  await select("PlayerFrame");
  return { read, select, click, enter, capture, reload, widen };
}

export async function startEditor(custom = false) {
  return openAlignment(await openTestPage(), custom);
}
