#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-legacy-userdefaults.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

python3 - "$ROOT" "$BUILD_DIR" "$SDK_PATH" <<'PY'
import os, signal, subprocess, sys
root, build_dir, sdk_path = sys.argv[1:]
binary = os.path.join(build_dir, "planning-legacy-userdefaults-tests")
features = ["DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability", "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault"]
def run(command, timeout):
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
    try: stdout, stderr = process.communicate(timeout=timeout)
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
sources = [
    "mylifeos/mylifeos/Models/GoalReadinessModels.swift",
    "mylifeos/mylifeos/Models/GoalReadinessEngine.swift",
    "mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift",
    "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataMigrationContract.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift",
    "scripts/test-planning-legacy-userdefaults.swift",
]
command.extend(["-sdk", sdk_path] + [os.path.join(root, source) for source in sources] + ["-o", binary])
run(command, 90)
sys.stdout.write(run([binary], 60))
PY
