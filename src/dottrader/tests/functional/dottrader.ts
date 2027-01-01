import { readFileSync } from "node:fs";

import { openForever } from "@dotwowaddons/test-kit/uiforever";
import type { Page } from "playwright";

// Read the actual WoW widgets via UIForever's visible Lua console. No simulator internals.
// The UI is a canvas, so DOM locators alone cannot assert what the add-on rendered.
const probe = readFileSync(new URL("./probe.lua", import.meta.url), "utf8").replace(/\s+/g, " ");

// Centers in panel coordinates. Only this driver depends on the canvas layout.
const controls = {
  appraisalScan: [95, 25],
  watchRoll: [622, 466],
  watches: [55, 466],
  newWatch: [510, 451],
  watchName: [132, 123],
  watchQuery: [132, 194],
  saveWatch: [686, 451],
  watchMatches: [673, 451],
  pauseWatch: [623, 131],
  myFlips: [141, 466],
  firstFlip: [141, 206],
  live: [512, 466],
  belowVendor: [90, 175],
  expertList: [716, 25],
  openGuide: [592, 25],
  appraise: [610, 62],
  backToList: [716, 25],
  compareRolls: [689, 86],
  secondRoll: [210, 183],
  priceAction: [685, 370],
  backToDeals: [380, 422],
  firstRow: [299, 198],
  secondRow: [299, 224],
  thirdRow: [299, 250],
  compare: [90, 328],
  suffixOrder: [90, 358],
  allRolls: [90, 298],
  findRoll: [390, 417],
  gearGuide: [630, 417],
  minProfit: [129, 178],
  apply: [90, 236],
  next: [735, 417],
  skip: [645, 466],
  refresh: [405, 25],
  vendor: [98, 25],
  suffix: [179, 25],
  record: [734, 466],
  gold: [102, 246],
  save: [102, 330],
  undo: [703, 466],
  scan: [332, 25],
  check: [497, 466],
  checkAgain: [90, 372],
  action: [572, 466],
  back: [359, 352],
  confirm: [194, 352],
  dip: [481, 25],
  materials: [558, 25],
  materialSearch: [85, 172],
  oneDay: [90, 269],
  maxAffordable: [90, 269],
  quantity: [60, 236],
  share: [129, 236],
  disenchant: [637, 25],
  post: [705, 25],
  cancel: [762, 25],
  lastSearch: [90, 464],
  tsmStatus: [230, 490],
  levelingStatus: [535, 490],
  dottrader: [295, 532],
  browse: [62, 532],
  close: [787, -6],
} as const;

export async function openDottrader(page: Page) {
  const {
    body,
    canvas,
    healthy,
    lua,
    load: importZip,
    visible,
  } = await openForever(page, "dottrader");
  let sequence = 0;

  async function load(zip: "clean" | "fixture") {
    await importZip(zip);
    await lua(probe);
    await lua("DottraderOpenAuctionHouse()");
    await visible(/DOTTRADER_BUILD 1\.60\.1 \d+ .*16001/);
    await healthy();
  }

  const read = () => readProbe("DottraderRead");

  async function tabLayout() {
    const result = await readProbe("DottraderTabLayout");
    const [auctions, dottrader] = result.split(" ~ ");
    if (!auctions || !dottrader) {
      throw new Error(`Missing auction tab measurements: ${result}`);
    }

    return { auctions, dottrader };
  }

  async function readProbe(name: "DottraderRead" | "DottraderTabLayout") {
    const tag = String(++sequence);
    await lua(`${name}("${tag}")`);
    await visible(`DOTTRADER_END${tag}`);

    const output = (await body.innerText()).match(
      new RegExp(`DOTTRADER_BEGIN${tag}(.*?)DOTTRADER_END${tag}`, "s"),
    )?.[1];

    if (output === undefined) {
      throw new Error(`Missing UI output for probe ${tag}`);
    }

    await healthy();
    return output.replace(/\s+/g, " ").trim();
  }

  // Fit mode letterboxes the 2560 x 1440 game surface inside the browser canvas.
  async function measureCanvas() {
    const box = await canvas.boundingBox();
    if (!box) {
      throw new Error("UIForever game canvas has no size");
    }

    const scale = Math.min(box.width / 2560, box.height / 1440);
    const cx = box.x + box.width / 2;
    const cy = box.y + box.height / 2;

    return { box, cx, cy, scale, x: cx - 400 * scale, y: cy - (500 * scale) / 2 };
  }

  // The host can resize the game surface after it opens the console.
  async function click(control: keyof typeof controls, clickCount = 1) {
    const [dx, dy] = controls[control];
    const { x, y, scale } = await measureCanvas();
    await page.mouse.click(x + dx * scale, y + dy * scale, { clickCount });
  }

  async function hover(control: "firstRow" | "tsmStatus" | "levelingStatus") {
    const [dx, dy] = controls[control];
    const { x, y, scale } = await measureCanvas();
    await page.mouse.move(x + dx * scale, y + dy * scale);
  }

  async function searchFirstRow() {
    // The probe left focus in UIForever's console. Return it to the game
    // before sending a modifier so the canvas receives both key events.
    await click("firstRow");
    await page.keyboard.down("Shift");
    try {
      await click("firstRow");
    } finally {
      await page.keyboard.up("Shift");
    }
  }

  async function search(control: "materialSearch" | "findRoll", query: string) {
    await click(control);
    await page.keyboard.type(query);
    await page.keyboard.press("Enter");
  }

  async function enterNumber(field: "quantity" | "minProfit", value: number) {
    await click(field);
    await page.keyboard.press("End");
    await page.keyboard.press("Control+a");
    await page.keyboard.press("Backspace");
    await page.keyboard.type(String(value));
    await page.keyboard.press("Enter");
  }

  async function enterGold(amount: number) {
    await click("gold");
    await page.keyboard.type(String(amount));
  }

  async function capture(name: string) {
    const { cx, cy, scale } = await measureCanvas();
    const path = `test-results/${name}.png`;

    // Include the native frame, close button and full auction tab strip.
    await page.mouse.move(cx + 180 * scale, cy - 255 * scale);
    // The first frame also streams the auction border and tab textures.
    await page.waitForTimeout(name === "launcher" ? 3000 : 800);
    await page.screenshot({
      path,
      clip: { x: cx - 408 * scale, y: cy - 276 * scale, width: 816 * scale, height: 582 * scale },
    });
  }

  async function launch() {
    console.log((await body.innerText()).match(/DOTTRADER_BUILD 1\.60\.1 .*/)?.[0]);
    await capture("launcher");
    await click("dottrader");
  }

  return {
    read,
    tabLayout,
    load,
    click,
    capture,
    createWatch: async (name: string, query: string) => {
      await click("watches");
      await click("newWatch");
      await click("watchName");
      await page.keyboard.type(name);
      await click("watchQuery");
      await page.keyboard.type(query);
      await click("saveWatch");
    },
    searchFirstRow,
    launch,
    searchMaterial: (id: string) => search("materialSearch", id),
    findRoll: (query: string) => search("findRoll", query),
    enterGold,
    enterQuantity: (units: number) => enterNumber("quantity", units),
    setMinProfit: async (percent: number) => {
      await enterNumber("minProfit", percent);
      await click("apply");
    },
    loseAuction: () => lua("DottraderLoseAuction()"),
    addCheaperBoots: () => lua("DottraderAddCheaperBoots()"),
    holdFirstBatch: () => lua("DottraderHoldFirstBatch()"),
    firstMarket: () => lua("DottraderFirstMarket()"),
    guideMarket: () => lua("DottraderGuideMarket()"),
    buyerMarket: () => lua("DottraderBuyerMarket()"),
    linenMarket: () => lua("DottraderLinenMarket()"),
    collectClothAndReturn: () => lua("DottraderCollectClothAndReturn()"),
    vendorBudget: () => lua("DottraderVendorBudget()"),
    vendorDepth: () => lua("DottraderVendorDepth()"),
    settledFlip: () => lua("DottraderSettledFlip()"),
    sellStoneAndReturn: () => lua("DottraderSellStoneAndReturn()"),
    pauseReviewClock: () => lua("DottraderReviewTime = GetServerTime()"),
    openPanel: async () => {
      await click("dottrader");
      await read();
    },
    openExpert: async () => {
      await click("dottrader");
      await click("expertList");
      await read();
    },
    appraiseSecondRow: () => click("secondRow", 2),
    hover,
    priorNeutralScan: () => lua("DottraderPriorNeutralScan()"),
    visitMerchant: () => lua("DottraderVisitMerchant()"),
  };
}
