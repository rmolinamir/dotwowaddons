import { test, expect } from '@playwright/test';
import { resolve } from 'node:path';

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
    if f:IsShown() and math.abs(f:GetWidth()-730)<1 and math.abs(f:GetHeight()-500)<1 then visit(f) end
  end
  print("GM_BEGIN"..tag,table.concat(lines," ~ "),"GM_END"..tag)
end`.replace(/\s+/g,' ');

test('goldmaker on WoW Forever', async ({page}, info) => {
  const text = value => page.getByText(value, { exact: true }).first();
  const body = page.locator('body');
  const input = page.getByPlaceholder("print(UnitName('player'))");
  const canvas = page.locator('canvas:visible').first();
  let sequence = 0;

  for (const name of ['Skip','Later']) {
    await page.addLocatorHandler(page.getByRole('button', {name, exact:true}).first(),
      button => button.click(), { times: 4 });
  }
  async function healthy() {
    await expect(body).toContainText(/Forever · 1\.60\.1\.\d+/);
    await expect(text('0 errors')).toBeVisible();
    await expect(text('0 missing APIs')).toBeVisible();
  }
  async function lua(command) {
    if (!await input.isVisible()) await text('Console').click();
    await input.fill(command);
    await input.press('Enter');
  }
  async function read() {
    const tag = String(++sequence);
    await lua('GoldmakerRead("'+tag+'")');
    await expect(body).toContainText('GM_END'+tag);
    const output = (await body.innerText()).split('GM_BEGIN'+tag).at(-1).split('GM_END'+tag)[0];
    console.log("Panel",tag,output.slice(0,95));
    await healthy();
    return output.replace(/\s+/g, ' ').trim();
  }
  async function load(zip) {
    console.log("Import",zip);
    const upload = page.locator('input[accept=".zip"]').last();
    await upload.setInputFiles(resolve(zip));
    await text('Import').click();
    await expect(body).toContainText('Reload required');
    await expect(body).not.toContainText('Setting up addons');
    await text('/reload').click();
    await expect(body).not.toContainText('Reload required');
    await expect(body).toContainText(/loaded in [\d.]+ s/, { timeout: 90_000 });
    await expect(body).not.toContainText('Reloading UI', {timeout:90_000});
    await healthy();
    await lua(probe);
  }
  // Fit mode letterboxes the 2560 x 1440 game surface inside the browser canvas.
  async function geometry() {
    const box = await canvas.boundingBox();
    const scale = Math.min(box.width / 2560, box.height / 1440);
    const cx = box.x + box.width / 2, cy = box.y + box.height / 2;
    return { cx, cy, scale, x:cx+(1280-730-18)*scale, y:cy-500*scale/2 };
  }
  async function click(dx,dy) {
    const {x,y,scale} = await geometry();
    await canvas.click({position:{x:x+dx*scale-(await canvas.boundingBox()).x,y:y+dy*scale-(await canvas.boundingBox()).y}});
  }
  async function capture(name) {
    const {x,y,scale}=await geometry();
    const path=info.outputPath(name+'.png');
    await page.mouse.move(10,10);
    await page.waitForTimeout(800); // allow streamed textures to settle
    await page.screenshot({path,clip:{x:x-5,y:y-5,width:730*scale+10,height:500*scale+10}});
    await info.attach(name,{path,contentType:'image/png'});
  }
  await test.step('Load unmodified ZIP and check empty state', async () => {
    await page.goto('https://uiforever.com/app?flavor=forever',{waitUntil:'domcontentloaded'});
    await expect(body).toContainText(/loaded in [\d.]+ s/, {timeout:120_000});
    await load('../../dist/goldmaker.zip');
    await lua('/goldmaker ui');
    expect(await read()).toContain('Click Full Scan to find gear');
    await capture('empty');
  });
  await test.step('Reload with test providers and click the launcher', async () => {
    await load('../../.tools/goldmaker-uiforever.zip');
    await lua('print("GM_BUILD",GetBuildInfo())');
    await expect(body).toContainText(/GM_BUILD 1\.60\.1 \d+ .*16001/);
    console.log((await body.innerText()).match(/GM_BUILD 1\.60\.1 .*/)?.[0]);
    const {cx,cy,scale}=await geometry();
    const box=await canvas.boundingBox();
    // The launcher sits in the upper-right corner of the simulated auction frame.
    const path=info.outputPath('launcher.png');
    await page.screenshot({path,clip:{x:cx-402*scale,y:cy-271*scale,width:804*scale,height:60*scale}});
    await info.attach('launcher',{path,contentType:'image/png'});
    await canvas.click({position:{x:cx-box.x+(400-40-58)*scale,y:cy-box.y-(269-14)*scale}});
    const view=await read();
    expect(view).toContain('3 match filters');
    expect(view).toContain('Lunar Wand of Shadow Wrath');
    expect(view).toContain('435%');
    await capture('suffix');
  });
  await test.step('Page, skip, restore and review vendor profit', async () => {
    await click(663,394);
    expect(await read()).toContain('Page 2 / 2');
    await click(660,431);
    expect(await read()).toContain('7 rows');
    await click(634,30);
    expect(await read()).toContain('8 rows');
    await click(210,30);
    expect(await read()).toContain('Vendor returns');
    await capture('vendor');
  });
  await test.step('Record a gross sale, undo it and close the panel', async () => {
    await click(310,30);
    await click(535,432);
    expect(await read()).toContain('Record a missing sale');
    await click(98,235);
    await page.keyboard.press('2');
    await capture('record');
    await click(98,320);
    expect(await read()).toContain('Manual entry');
    await capture('sales');
    await click(613,432);
    expect(await read()).not.toContain('Manual entry');
  });
  await test.step('Scan multiple items and recheck a selected buyout', async () => {
    await click(520,30);
    await expect.poll(read, {timeout:30000}).toContain('Scanned 4 listings');
    const vendor=await read();
    expect(vendor).toContain('Travel Boots of the Bear');
    expect(vendor).toContain('Lunar Wand of the Eagle');
    await click(420,431);
    expect(await read()).toContain('Price confirmed');
    await capture('scan');
    await click(335,431);
    await capture('buy');
    await click(300,357);
    expect(await read()).toContain('Bought 0');
    await click(335,431);
    await click(125,357);
    expect(await read()).toContain('Bought 1');
    await click(70,470);
    expect(await read()).toContain('TSM DBMarket');
    await capture('dip');
    await click(335,431);
    await click(125,357);
    expect(await read()).toContain('Bought 2');
    await click(162,470);
    expect(await read()).toContain('TSM Destroy');
    await click(270,470);
    await capture('post');
    await click(335,431);
    await click(125,357);
    expect(await read()).toContain('Auction posted');
    await click(370,470);
    await click(335,431);
    await click(125,357);
    expect(await read()).toContain('Auction canceled');
    await click(310,30);
    expect(await read()).toContain('435%');
    await click(82,399);
    expect(await read()).toContain('Latest item search');
    await click(710,20);
    expect(await read()).toBe('');
  });
});
