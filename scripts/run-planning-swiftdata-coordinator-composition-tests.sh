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
    "$AUDIT_HOME|planning-swiftdata-coordinator-audit" \
    "$BUILD_DIR|planning-swiftdata-coordinator-build"; do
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
BUILD_DIR="$(mktemp -d "$TASK_TMP_ROOT/planning-swiftdata-coordinator-build.XXXXXX")"
validate_cleanup_target "$BUILD_DIR" "planning-swiftdata-coordinator-build"
AUDIT_HOME="$(mktemp -d "$TASK_TMP_ROOT/planning-swiftdata-coordinator-audit.XXXXXX")"
validate_cleanup_target "$AUDIT_HOME" "planning-swiftdata-coordinator-audit"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

PROBE_SOURCE="$BUILD_DIR/GovernanceAuditIsolationProbe.swift"
{
  printf '%s\n' 'import Foundation'
  printf '%s\n' '@main struct GovernanceAuditIsolationProbe {'
  printf '%s\n' '  static func main() async throws {'
  printf '%s\n' '    _ = try await GovernanceAuditComposition.live.record(GovernanceAuditDraft(eventId: "p1-harness-isolation-probe", eventType: .intentReceived, occurredAt: "2026-08-14T00:00:00Z", actorType: .system, actorReference: "p1-harness", sessionId: "p1-harness", requestId: "p1-harness-isolation-probe", correlationId: "p1-harness-isolation-probe", causationId: nil, inputVersion: nil, outputVersion: nil, resultStatus: .received, reasonCode: "isolation_probe", source: "p1_harness_isolation_probe", metadata: ["operation": "isolation_probe"]))'
  printf '%s\n' '  }'
  printf '%s\n' '}'
} > "$PROBE_SOURCE"

xcrun --sdk macosx swiftc \
  -parse-as-library \
  -sdk "$SDK_PATH" \
  "$ROOT/mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift" \
  "$ROOT/mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift" \
  "$ROOT/mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift" \
  "$PROBE_SOURCE" \
  -o "$BUILD_DIR/governance-audit-isolation-probe"

CFFIXED_USER_HOME="$AUDIT_HOME" "$BUILD_DIR/governance-audit-isolation-probe"

xcrun --sdk macosx swiftc \
  -parse-as-library \
  -swift-version 5 \
  -warnings-as-errors \
  -D PLANNING_SWIFTDATA_COORDINATOR_COMPOSITION_TESTING \
  -default-isolation MainActor \
  -enable-upcoming-feature DisableOutwardActorInference \
  -enable-upcoming-feature InferSendableFromCaptures \
  -enable-upcoming-feature GlobalActorIsolatedTypesUsability \
  -enable-upcoming-feature MemberImportVisibility \
  -enable-upcoming-feature InferIsolatedConformances \
  -enable-upcoming-feature NonisolatedNonsendingByDefault \
  -sdk "$SDK_PATH" \
  "$ROOT/mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift" \
  "$ROOT/mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift" \
  "$ROOT/mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataMigrationContract.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataSchema.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataContainer.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataFreshVerifier.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceProductionComposition.swift" \
  "$ROOT/scripts/test-planning-swiftdata-coordinator-composition.swift" \
  -o "$BUILD_DIR/planning-swiftdata-coordinator-composition-tests"

CFFIXED_USER_HOME="$AUDIT_HOME" "$BUILD_DIR/planning-swiftdata-coordinator-composition-tests" \
  "$ROOT/tests/fixtures/planning/valid/full-aggregate.json"

python3 - "$AUDIT_HOME" <<'PY'
import json, os, sys
audit_home = sys.argv[1]
audit_file = os.path.join(audit_home, "Library", "Application Support", "RMP", "governance-audit-v1.jsonl")
with open(audit_file, "r", encoding="utf-8") as handle:
    records = [json.loads(line) for line in handle if line.strip()]
if not records or not any(record.get("source") == "p1_harness_isolation_probe" for record in records):
    raise SystemExit("isolated Governance Audit probe evidence missing")
sys.stderr.write(f"GOVERNANCE_AUDIT_ISOLATION path={audit_home} records={len(records)}\n")
PY
