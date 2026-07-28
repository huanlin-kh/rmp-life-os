#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FIXTURE_ROOT="${1:-$ROOT/tests/fixtures/planning-swiftdata}"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-swiftdata-contract.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

python3 - "$ROOT" "$BUILD_DIR" "$SDK_PATH" "$FIXTURE_ROOT" <<'PY'
import os
import signal
import subprocess
import sys

root, build_dir, sdk_path, fixture_root = sys.argv[1:]
binary = os.path.join(build_dir, "planning-swiftdata-contract-tests")
features = [
    "DisableOutwardActorInference",
    "InferSendableFromCaptures",
    "GlobalActorIsolatedTypesUsability",
    "MemberImportVisibility",
    "InferIsolatedConformances",
    "NonisolatedNonsendingByDefault",
]


def run(command, timeout):
    process = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        start_new_session=True,
    )
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGTERM)
        try:
            stdout, stderr = process.communicate(timeout=2)
        except subprocess.TimeoutExpired:
            os.killpg(process.pid, signal.SIGKILL)
            stdout, stderr = process.communicate()
        sys.stderr.write(stderr)
        raise SystemExit(124)
    if stderr:
        sys.stderr.write(stderr)
    if process.returncode != 0:
        if stdout:
            sys.stderr.write(stdout)
        raise SystemExit(process.returncode)
    return stdout


compile_command = [
    "xcrun", "--sdk", "macosx", "swiftc",
    "-parse-as-library",
    "-swift-version", "5",
    "-warnings-as-errors",
    "-default-isolation", "MainActor",
]
for feature in features:
    compile_command.extend(["-enable-upcoming-feature", feature])
compile_command.extend([
    "-sdk", sdk_path,
    os.path.join(root, "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift"),
    os.path.join(root, "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataMigrationContract.swift"),
    os.path.join(root, "scripts/test-planning-swiftdata-contract.swift"),
    "-o", binary,
])
run(compile_command, 60)
stdout = run([binary, fixture_root], 30)
sys.stdout.write(stdout)
PY
