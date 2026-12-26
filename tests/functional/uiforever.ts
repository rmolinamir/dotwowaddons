import { resolve } from "node:path";
import { expect, type Page } from "@playwright/test";

export async function openForever(page: Page) {
  const text = (value: string) => page.getByText(value, { exact: true }).first();
  const body = page.locator("body");
  const input = page.getByPlaceholder("print(UnitName('player'))");
  const canvas = page.locator("canvas:visible").first();

  for (const name of ["Skip", "Later"]) {
    await page.addLocatorHandler(
      page.getByRole("button", { name, exact: true }).first(),
      (button) => button.click(),
      { times: 4 },
    );
  }
  async function healthy() {
    await expect(body).toContainText(/Forever · 1\.60\.1\.\d+/);
    await expect(text("0 errors")).toBeVisible();
    await expect(text("0 missing APIs")).toBeVisible();
  }
  async function lua(command: string) {
    if (!(await input.isVisible())) await text("Console").click();
    await input.fill(command);
    await input.press("Enter");
  }
  async function load(zip: string) {
    console.log("Import", zip);
    const upload = page.locator('input[accept=".zip"]').last();
    await upload.setInputFiles(resolve(zip));
    await text("Import").click();
    await expect(body).toContainText("Reload required");
    await expect(body).not.toContainText("Setting up addons");
    await text("/reload").click();
    await expect(body).not.toContainText("Reload required");
    await expect(body).toContainText(/loaded in [\d.]+ s/, { timeout: 90_000 });
    await expect(body).not.toContainText("Reloading UI", { timeout: 90_000 });
    await healthy();
  }
  await page.goto("https://uiforever.com/app?flavor=forever", { waitUntil: "domcontentloaded" });
  await expect(body).toContainText(/loaded in [\d.]+ s/, { timeout: 120_000 });
  return { body, canvas, healthy, lua, load };
}
