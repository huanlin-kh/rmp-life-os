#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TASK_TMP_ROOT="$(cd "${TMPDIR:-/tmp}" && pwd -P)"
BUILD_DIR=""
AUDIT_HOME=""

validate_cleanup_target() {
    local candidate="$1"
    local expected_prefix="$2"
    local candidate_parent="${candidate%/*}"
    local candidate_name="${candidate##*/}"

    [[ -n "$candidate" ]] || return 1
    [[ -d "$candidate" ]] || return 1
    [[ "$candidate_parent" == "$TASK_TMP_ROOT" ]] || return 1
    [[ "$candidate_name" =~ ^${expected_prefix}\.[[:alnum:]]{6}$ ]] || return 1
}

cleanup() {
    local candidate
    local expected_prefix
    for candidate_and_prefix in \
        "$AUDIT_HOME|planning-swiftdata-history-audit" \
        "$BUILD_DIR|planning-swiftdata-history-build"; do
        candidate="${candidate_and_prefix%%|*}"
        expected_prefix="${candidate_and_prefix#*|}"
        [[ -n "$candidate" ]] || continue
        if ! validate_cleanup_target "$candidate" "$expected_prefix"; then
            echo "refusing unsafe cleanup target: $candidate" >&2
            return 1
        fi
        rm -rf -- "$candidate"
    done
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

BUILD_DIR="$(mktemp -d "$TASK_TMP_ROOT/planning-swiftdata-history-build.XXXXXX")"
validate_cleanup_target "$BUILD_DIR" "planning-swiftdata-history-build"
AUDIT_HOME="$(mktemp -d "$TASK_TMP_ROOT/planning-swiftdata-history-audit.XXXXXX")"
validate_cleanup_target "$AUDIT_HOME" "planning-swiftdata-history-audit"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

python3 - "$ROOT" "$BUILD_DIR" "$SDK_PATH" "$AUDIT_HOME" <<'PY'
import json, os, signal, subprocess, sys
root, build_dir, sdk_path, audit_home = sys.argv[1:]
binary = os.path.join(build_dir, "planning-swiftdata-history-tests")
features = ["DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability", "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault"]
def run(command, timeout, environment=None):
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True, env=environment)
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
        if process.returncode < 0: sys.stderr.write(f"process terminated by signal {-process.returncode}\n")
        raise SystemExit(process.returncode)
    return stdout
command = ["xcrun", "--sdk", "macosx", "swiftc", "-parse-as-library", "-swift-version", "5", "-warnings-as-errors", "-default-isolation", "MainActor"]
for feature in features: command.extend(["-enable-upcoming-feature", feature])
sources = [
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift",
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift",
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift",
    "mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift",
    "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceKnowledge.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEncoding.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceFixtureValidator.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceStructureValidator.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceValidator.swift",
    "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEngine.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataMigrationContract.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataSchema.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataContainer.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataFreshVerifier.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
    "scripts/test-planning-swiftdata-history.swift",
]
command.extend(["-sdk", sdk_path] + [os.path.join(root, source) for source in sources] + ["-o", binary])
run(command, 90)
fixture = os.path.join(root, "tests/fixtures/planning/valid/full-aggregate.json")
runtime_environment = os.environ.copy()
runtime_environment["CFFIXED_USER_HOME"] = audit_home
result = run([binary, fixture], 60, runtime_environment)
audit_file = os.path.join(audit_home, "Library", "Application Support", "RMP", "governance-audit-v1.jsonl")
if not os.path.isfile(audit_file):
    sys.stderr.write(f"isolated governance audit file was not created: {audit_file}\n")
    raise SystemExit(125)
with open(audit_file, "r", encoding="utf-8") as handle:
    audit_records = [json.loads(line) for line in handle if line.strip()]
if not audit_records:
    sys.stderr.write(f"isolated governance audit file contains no events: {audit_file}\n")
    raise SystemExit(125)
sys.stderr.write(f"HISTORY_AUDIT_ISOLATION path={audit_home} records={len(audit_records)}\n")
sys.stdout.write(result)
PY
