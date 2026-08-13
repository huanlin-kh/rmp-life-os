#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-swiftdata-coordinator.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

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

"$BUILD_DIR/planning-swiftdata-coordinator-composition-tests" \
  "$ROOT/tests/fixtures/planning/valid/full-aggregate.json"
