// @vitest-environment node

import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../../", import.meta.url));
const runner = join(repoRoot, "scripts/run-planning-persistence-repository-tests.sh");
const expected = '{"failures":[],"failurePointsPassed":10,"passed":17}';

describe("Planning Persistence Repository integration boundary", () => {
  test("passes the exact seventeen-case real-filesystem Swift executable", () => {
    const output = execFileSync(runner, [], {
      cwd: repoRoot,
      encoding: "utf8",
      maxBuffer: 1024 * 1024,
      timeout: 65_000,
      killSignal: "SIGKILL",
    }).trim();

    expect(output).toBe(expected);
    expect(JSON.parse(output)).toEqual({ failures: [], failurePointsPassed: 10, passed: 17 });
  }, 70_000);
});
