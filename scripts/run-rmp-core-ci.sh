#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> rmp-core vitest"
npm run test:rmp-core

echo "==> rmp-core pipeline 20 (TS)"
npm run test:rmp-core-pipeline-20

echo "==> rmp-core bridge 20 (Swift)"
npm run test:rmp-core-bridge

echo "==> rmp-core CI passed"
