import { readFile } from "node:fs/promises";
import { resolve } from "node:path";

import { strFromU8, strToU8, unzipSync, zipSync } from "fflate";
import { chromium, type Page } from "playwright";

export async function launchBrowser(headless = true) {
  return chromium.launch({
    headless,
    args: ["--enable-unsafe-swiftshader", "--window-size=1600,1000"],
  });
}

// Create a disposable upload in memory. The game ZIP stays untouched.
async function fixture(name: string) {
  const files = unzipSync(await readFile(resolve("../../dist", `${name}.zip`)));
  const manifest = `${name}/${name}.toc`;
  const toc = files[manifest];
  if (!toc) {
    throw new Error(`Missing ${manifest}`);
  }

  const lines = strFromU8(toc)
    .split(/\r?\n/)
    .filter((line) => !line.startsWith("## SavedVariables"));
  files[manifest] = strToU8([...lines, "uiforever.lua", ""].join("\n"));
  files[`${name}/uiforever.lua`] = await readFile("tests/functional/uiforever.lua");

  return {
    name: `${name}-preview.zip`,
    mimeType: "application/zip",
    buffer: Buffer.from(zipSync(files)),
  };
}

export async function openForever(page: Page, addon: string) {
  page.setDefaultTimeout(30_000);
  const text = (value: string) => page.getByText(value, { exact: true }).first();
  const body = page.locator("body");
  const input = page.getByPlaceholder("print(UnitName('player'))");
  const canvas = page.locator("canvas:visible").first();
  const visible = (value: string | RegExp, timeout = 12_000) =>
    body.filter({ hasText: value }).waitFor({ state: "attached", timeout });
  const gone = (value: string) =>
    body.filter({ hasText: value }).waitFor({ state: "detached", timeout: 90_000 });

  // Each welcome prompt appears once. Retire its handler before the canvas interactions.
  for (const name of ["Skip", "Later"]) {
    await page.addLocatorHandler(
      page.getByRole("button", { name, exact: true }).first(),
      (button) => button.click(),
      { times: 1 },
    );
  }

  async function healthy() {
    await Promise.all([
      visible(/Forever · 1\.60\.1\.\d+/),
      text("0 errors").waitFor(),
      text("0 missing APIs").waitFor(),
    ]);
  }

  async function lua(command: string) {
    if (!(await input.isVisible())) {
      await text("Console").click();
    }
    await input.fill(command);
    await input.press("Enter");
  }

  async function load(mode: "clean" | "fixture") {
    const upload = page.locator('input[accept=".zip"]').last();
    await upload.setInputFiles(
      mode === "fixture" ? await fixture(addon) : resolve("../../dist", `${addon}.zip`),
    );

    await text("Import").click();
    await visible("Reload required");
    await gone("Setting up addons");

    await text("/reload").click();
    await gone("Reload required");

    await visible(/loaded in [\d.]+ s/, 90_000);
    await gone("Reloading UI");
    await healthy();
  }

  await page.goto("https://uiforever.com/app?flavor=forever", { waitUntil: "domcontentloaded" });
  await visible(/loaded in [\d.]+ s/, 120_000);

  return { body, canvas, gone, healthy, lua, load, visible };
}
