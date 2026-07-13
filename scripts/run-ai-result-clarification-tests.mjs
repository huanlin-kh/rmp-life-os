#!/usr/bin/env node
import { spawnSync } from "node:child_process";
import { rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const root = resolve(__dirname, "..");
const buildDir = resolve(tmpdir(), "my-life-os-ai-result-clarification-runner");

rmSync(buildDir, { recursive: true, force: true });

const compile = spawnSync(
  "npx",
  [
    "tsc",
    "--outDir",
    buildDir,
    "--module",
    "commonjs",
    "--target",
    "ES2020",
    "--moduleResolution",
    "node",
    "--esModuleInterop",
    "--types",
    "node",
    "--skipLibCheck",
    "scripts/ai-result-clarification-runner.ts",
    "lib/result-clarification/state-machine.ts",
  ],
  { cwd: root, encoding: "utf8" },
);

if (compile.status !== 0) {
  process.stderr.write(compile.stdout);
  process.stderr.write(compile.stderr);
  process.exit(compile.status ?? 1);
}

const run = spawnSync("node", [resolve(buildDir, "scripts/ai-result-clarification-runner.js")], {
  cwd: root,
  encoding: "utf8",
  stdio: "inherit",
});

if (run.status !== 0) {
  process.exit(run.status ?? 1);
}

rmSync(buildDir, { recursive: true, force: true });
