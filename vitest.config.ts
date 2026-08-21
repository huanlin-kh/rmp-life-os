import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    environment: "jsdom",
    globals: true,
    setupFiles: ["./vitest.setup.ts"],
    // Swift/toolchain mirrors are process-heavy and contend for the same local
    // compiler/cache resources. Keep file execution deterministic while each
    // focused test retains its own explicit workload deadline.
    fileParallelism: false,
  },
});
