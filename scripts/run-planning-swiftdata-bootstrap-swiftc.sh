#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TASK_TMP_ROOT="$(cd "${TMPDIR:-/tmp}" && pwd -P)"
BUILD_DIR=""
AUDIT_HOME=""

validate_cleanup_target() {
    local candidate="$1"
    local expected_prefix="$2"
    [[ -n "$candidate" && -d "$candidate" ]] || return 1
    [[ "${candidate%/*}" == "$TASK_TMP_ROOT" ]] || return 1
    [[ "${candidate##*/}" =~ ^${expected_prefix}\.[[:alnum:]]{6}$ ]] || return 1
}

cleanup() {
    local candidate expected_prefix candidate_and_prefix
    for candidate_and_prefix in \
        "$AUDIT_HOME|planning-swiftdata-bootstrap-audit" \
        "$BUILD_DIR|planning-swiftdata-bootstrap-build"; do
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
BUILD_DIR="$(mktemp -d "$TASK_TMP_ROOT/planning-swiftdata-bootstrap-build.XXXXXX")"
validate_cleanup_target "$BUILD_DIR" "planning-swiftdata-bootstrap-build"
AUDIT_HOME="$(mktemp -d "$TASK_TMP_ROOT/planning-swiftdata-bootstrap-audit.XXXXXX")"
validate_cleanup_target "$AUDIT_HOME" "planning-swiftdata-bootstrap-audit"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

python3 - "$ROOT" "$BUILD_DIR" "$SDK_PATH" "$AUDIT_HOME" <<'PY'
import json, os, signal, subprocess, sys
root, build_dir, sdk_path, audit_home = sys.argv[1:]
binary = os.path.join(build_dir, "planning-swiftdata-bootstrap-tests")
features = ["DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability", "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault"]
def run(command, timeout, environment=None):
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True, env=environment)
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
runtime_environment = os.environ.copy()
runtime_environment["CFFIXED_USER_HOME"] = audit_home
probe_source = os.path.join(build_dir, "GovernanceAuditIsolationProbe.swift")
probe_binary = os.path.join(build_dir, "governance-audit-isolation-probe")
with open(probe_source, "w", encoding="utf-8") as handle:
    handle.write('''import Foundation
@main struct GovernanceAuditIsolationProbe {
    static func main() async throws {
        _ = try await GovernanceAuditComposition.live.record(GovernanceAuditDraft(
            eventId: "p1-harness-isolation-probe", eventType: .intentReceived,
            occurredAt: "2026-08-14T00:00:00Z", actorType: .system,
            actorReference: "p1-harness", sessionId: "p1-harness",
            requestId: "p1-harness-isolation-probe", correlationId: "p1-harness-isolation-probe",
            causationId: nil, inputVersion: nil, outputVersion: nil,
            resultStatus: .received, reasonCode: "isolation_probe",
            source: "p1_harness_isolation_probe", metadata: ["operation": "isolation_probe"]
        ))
    }
}
''')
audit_sources = [
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift",
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift",
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift",
    "mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift",
]
run(["xcrun", "--sdk", "macosx", "swiftc", "-parse-as-library", "-sdk", sdk_path]
    + [os.path.join(root, source) for source in audit_sources]
    + [probe_source, "-o", probe_binary], 30)
run([probe_binary], 30, runtime_environment)
command = ["xcrun", "--sdk", "macosx", "swiftc", "-parse-as-library", "-swift-version", "5", "-warnings-as-errors", "-default-isolation", "MainActor"]
for feature in features: command.extend(["-enable-upcoming-feature", feature])
sources = [
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift",
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift",
    "mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift",
    "mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift",
    "mylifeos/mylifeos/Models/GoalReadinessModels.swift",
    "mylifeos/mylifeos/Models/GoalReadinessEngine.swift",
    "mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift",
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
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift",
    "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
    "scripts/test-planning-persistence-bootstrap.swift",
]
command.extend(["-sdk", sdk_path] + [os.path.join(root, source) for source in sources] + ["-o", binary])
run(command, 120)
fixture = os.path.join(root, "tests/fixtures/planning/valid/full-aggregate.json")
result = run([binary, fixture], 90, runtime_environment)
audit_file = os.path.join(audit_home, "Library", "Application Support", "RMP", "governance-audit-v1.jsonl")
with open(audit_file, "r", encoding="utf-8") as handle:
    audit_records = [json.loads(line) for line in handle if line.strip()]
if not audit_records or not any(record.get("source") == "p1_harness_isolation_probe" for record in audit_records):
    raise SystemExit("isolated Governance Audit probe evidence missing")
sys.stderr.write(f"GOVERNANCE_AUDIT_ISOLATION path={audit_home} records={len(audit_records)}\n")
sys.stdout.write(result)
PY
