import { defineConfig } from "@playwright/test";

export default defineConfig({
  testDir: "./tests/functional",
  workers: 1,
  timeout: 1_200_000,
  expect: { timeout: 12_000 },
  reporter: [["list"], ["junit", { outputFile: "test-results/functional.xml" }]],
  use: {
    viewport: { width: 3180, height: 2000 },
    locale: "en-US",
    screenshot: "only-on-failure",
    launchOptions: { args: ["--enable-unsafe-swiftshader"] },
  },
});
