import { openForever } from "@dotwowaddons/test-kit/uiforever";
import type { Page } from "playwright";

// Read the actual WoW widgets via UIForever's visible Lua console. No simulator internals.
// The UI is a canvas, so DOM locators alone cannot assert what the add-on rendered.
const probe = `
function GoldmakerRead(tag)
  local lines={}
  local function visit(f)
    for _,r in ipairs({f:GetRegions()}) do
      if r.GetText and r:GetText() and r:IsShown() then table.insert(lines,r:GetText()) end
    end
    for _,c in ipairs({f:GetChildren()}) do if c:IsShown() then visit(c) end end
  end
  for _,f in ipairs({UIParent:GetChildren()}) do
    if f:IsShown() and math.abs(f:GetWidth()-730)<1 and math.abs(f:GetHeight()-500)<1 then table.insert(lines,"[open]") visit(f) end
  end
  print("GM_BEGIN"..tag,table.concat(lines," ~ "),"GM_END"..tag)
end`.replace(/\s+/g, " ");

// Centers in panel coordinates. Only this driver depends on the canvas layout.
const controls = {
  thirdRow: [250, 271],
  next: [663, 394],
  skip: [660, 431],
  refresh: [634, 30],
  vendor: [210, 30],
  suffix: [310, 30],
  record: [535, 432],
  gold: [98, 235],
  save: [98, 320],
  undo: [613, 432],
  scan: [520, 30],
  check: [420, 431],
  action: [335, 431],
  back: [300, 357],
  confirm: [125, 357],
  dip: [70, 470],
  materials: [142, 470],
  materialSearch: [78, 181],
  oneDay: [80, 278],
  disenchant: [225, 470],
  post: [307, 470],
  cancel: [390, 470],
  lastSearch: [82, 399],
  close: [710, 20],
} as const;
export async function openGoldmaker(page: Page) {
  const {
    body,
    canvas,
    healthy,
    lua,
    load: importZip,
    visible,
  } = await openForever(page, "goldmaker");
  let sequence = 0;
  async function load(zip: "clean" | "fixture") {
    await importZip(zip);
    await lua(probe);
  }
  async function read() {
    const tag = String(++sequence);
    await lua(`GoldmakerRead("${tag}")`);
    await visible(`GM_END${tag}`);
    const output = (await body.innerText()).match(
      new RegExp(`GM_BEGIN${tag}(.*?)GM_END${tag}`, "s"),
    )?.[1];
    if (output === undefined) throw new Error(`Missing UI output for probe ${tag}`);
    console.log("Panel", tag, output.slice(0, 95));
    await healthy();
    return output.replace(/\s+/g, " ").trim();
  }
  // Fit mode letterboxes the 2560 x 1440 game surface inside the browser canvas.
  async function geometry() {
    const box = await canvas.boundingBox();
    if (!box) throw new Error("UIForever game canvas has no size");
    const scale = Math.min(box.width / 2560, box.height / 1440);
    const cx = box.x + box.width / 2,
      cy = box.y + box.height / 2;
    return { box, cx, cy, scale, x: cx + (1280 - 730 - 18) * scale, y: cy - (500 * scale) / 2 };
  }
  async function click(control: keyof typeof controls) {
    const [dx, dy] = controls[control];
    const { box, x, y, scale } = await geometry();
    await canvas.click({ position: { x: x + dx * scale - box.x, y: y + dy * scale - box.y } });
  }
  async function capture(name: string) {
    const { x, y, scale } = await geometry();
    const path = `test-results/${name}.png`;
    // Keep the pointer inside the game so WoW receives OnLeave and hides row tooltips.
    await page.mouse.move(x + 150 * scale, y + 12 * scale);
    await page.waitForTimeout(800); // allow streamed textures to settle
    await page.screenshot({
      path,
      clip: { x: x - 5, y: y - 5, width: 730 * scale + 10, height: 500 * scale + 10 },
    });
  }
  async function launch() {
    await lua('print("GM_BUILD",GetBuildInfo())');
    await visible(/GM_BUILD 1\.60\.1 \d+ .*16001/);
    console.log((await body.innerText()).match(/GM_BUILD 1\.60\.1 .*/)?.[0]);
    const { box, cx, cy, scale } = await geometry();

    // The launcher sits in the upper-right corner of the simulated auction frame.
    const path = "test-results/launcher.png";
    await page.screenshot({
      path,
      clip: { x: cx - 402 * scale, y: cy - 271 * scale, width: 804 * scale, height: 60 * scale },
    });
    await canvas.click({
      position: { x: cx - box.x + (400 - 40 - 58) * scale, y: cy - box.y - (269 - 14) * scale },
    });
  }
  return { read, load, click, capture, launch, openPanel: () => lua("/goldmaker ui") };
}
