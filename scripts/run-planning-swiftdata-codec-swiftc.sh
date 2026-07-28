#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-swiftdata-codec.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

python3 - "$ROOT" "$BUILD_DIR" "$SDK_PATH" <<'PY'
import os, signal, subprocess, sys
root, build_dir, sdk_path = sys.argv[1:]
binary = os.path.join(build_dir, "planning-swiftdata-codec-tests")
features = ["DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability", "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault"]
def run(command, timeout):
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGTERM)
        try: stdout, stderr = process.communicate(timeout=2)
        except subprocess.TimeoutExpired:
            os.killpg(process.pid, signal.SIGKILL); stdout, stderr = process.communicate()
        sys.stderr.write(stderr); raise SystemExit(124)
    if stderr: sys.stderr.write(stderr)
    if process.returncode != 0:
        if stdout: sys.stderr.write(stdout)
        raise SystemExit(process.returncode)
    return stdout
command = ["xcrun", "--sdk", "macosx", "swiftc", "-parse-as-library", "-swift-version", "5", "-warnings-as-errors", "-default-isolation", "MainActor"]
for feature in features: command.extend(["-enable-upcoming-feature", feature])
command.extend(["-sdk", sdk_path,
    os.path.join(root, "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift"),
    os.path.join(root, "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift"),
    os.path.join(root, "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataSchema.swift"),
    os.path.join(root, "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift"),
    os.path.join(root, "scripts/test-planning-swiftdata-codec.swift"), "-o", binary])
run(command, 60)
sys.stdout.write(run([binary, os.path.join(root, "tests/fixtures/planning/valid/full-aggregate.json")], 30))
PY
