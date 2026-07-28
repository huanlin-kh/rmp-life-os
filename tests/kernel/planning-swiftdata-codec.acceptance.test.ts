import { constants, accessSync, readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { describe, expect, test } from "vitest";

describe("Planning SwiftData Codec acceptance", () => {
  test("pins normalized mappings, checkpoint authority, canonical hashing, purity, and runner", () => {
    const codec = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift", "utf8");
    const helperPath = "scripts/run-planning-swiftdata-codec-swiftc.sh";
    const helper = readFileSync(helperPath, "utf8");
    for (const symbol of ["PlanningSwiftDataRecordSet", "PlanningSwiftDataAggregateRootMetadata", "PlanningSwiftDataGoalPayloadEnvelope", "PlanningSwiftDataCheckpointEnvelope", "encode", "decode", "fingerprint", "canonicalRecordData", "canonicalAggregateData", "validateAggregateBoundary", "indexedPayloadMismatch", "checkpointMismatch", "missingCheckpoint"]) expect(codec).toContain(symbol);
    for (const type of ["PlanningGoalRecord", "PlanningRoadmapVersionRecord", "PlanningRoadmapRecord", "PlanningStageRecord", "PlanningQuestRecord", "PlanningMilestoneRecord", "PlanningStepRecord", "PlanningPositioningSessionRecord", "PlanningAIGenerationRecord", "PlanningEventRecord", "PlanningUserCorrectionRecord", "PlanningTodayActionLinkRecord", "PlanningMigrationRecord"]) expect(codec).toContain(type);
    expect(codec).toContain("CryptoKit");
    expect(codec).toContain("SHA256.hash");
    expect(codec).toContain("sorted");
    expect(codec).toContain("nonAuthoritative");
    expect(codec).toContain("PlanningSwiftDataGoalPayloadEnvelope(goal: aggregate.goal, root: root)");
    expect(codec).toContain("nonisolated struct PlanningSwiftDataRecordSet");
    expect(codec).toContain("nonisolated enum PlanningSwiftDataCodec");
    expect(codec).not.toMatch(/static let (encoder|decoder|codecFormatter)/);
    expect(codec).not.toContain("ForTest");
    expect(codec).not.toMatch(/ModelContext|FileManager|UserDefaults|Repository|SwiftUI|URLSession|CloudKit|OpenAI|Anthropic|Gemini/);
    expect(codec).not.toMatch(/goal\.payload\s*=.*aggregate|return\s+checkpoint\.aggregate/);
    for (const value of ["-swift-version", "-warnings-as-errors", "-default-isolation", "MainActor", "mktemp -d", "subprocess.TimeoutExpired", "os.killpg", "PlanningContractModels.swift", "PlanningSwiftDataRecords.swift", "PlanningSwiftDataSchema.swift", "PlanningSwiftDataCodec.swift"]) expect(helper).toContain(value);
    for (const feature of ["DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability", "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault"]) expect(helper).toContain(feature);
    accessSync(helperPath, constants.X_OK);
  });

  test("runs real Swift round-trip and corruption branches", () => {
    const result = spawnSync("./scripts/run-planning-swiftdata-codec-tests.sh", [], { encoding: "utf8" });
    expect(result.status, `${result.stdout}${result.stderr}`).toBe(0);
    expect(JSON.parse(result.stdout)).toEqual({ checksPassed: 25, failures: [], mappedKinds: 13 });
  }, 35_000);
});
