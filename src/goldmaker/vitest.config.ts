import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["tests/functional/**/*.spec.ts"],
    testTimeout: 7 * 60_000,
    hookTimeout: 3 * 60_000,
    maxWorkers: 2,
    reporters: ["default", "junit"],
    outputFile: { junit: "test-results/functional.xml" },
  },
});
