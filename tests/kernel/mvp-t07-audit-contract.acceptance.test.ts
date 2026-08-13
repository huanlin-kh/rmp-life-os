import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

import Ajv2020 from "ajv/dist/2020";
import { describe, expect, test } from "vitest";

import fixtures from "../../src/core/governance-audit-contract/fixtures/v1.json";
import schema from "../../src/core/governance-audit-contract/schema.json";
import {
  GOVERNANCE_AUDIT_CONTRACT_VERSION,
  GOVERNANCE_AUDIT_SCHEMA_VERSION,
  type GovernanceAuditEvent,
} from "../../src/core/governance-audit-contract/types";
import { validateGovernanceAuditEvent } from "../../src/core/governance-audit-contract/validate";

const repoRoot = process.cwd();
const swiftMirrorPath = "mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift";

describe("MVP-T07 Audit Contract", () => {
  test("keeps TypeScript and closed JSON Schema as the sole semantic authority", () => {
    expect(GOVERNANCE_AUDIT_CONTRACT_VERSION).toBe("1.0.0");
    expect(GOVERNANCE_AUDIT_SCHEMA_VERSION).toBe("1.0.0");
    expect(schema.$id).toBe("https://rmp.life/schemas/governance-audit-event/1.0.0");
    expect(schema.additionalProperties).toBe(false);

    const validateSchema = new Ajv2020({
      strict: true,
      allErrors: true,
      formats: { "date-time": true },
    }).compile(schema);
    for (const event of fixtures.events) {
      expect(validateSchema(event), JSON.stringify(validateSchema.errors)).toBe(true);
      expect(validateGovernanceAuditEvent(event)).toEqual({ ok: true, value: event });
    }

    expect(validateGovernanceAuditEvent({ ...fixtures.events[0], unknownField: true })).toEqual({
      ok: false,
      error: "event contains forbidden or unknown fields",
    });
    expect(validateGovernanceAuditEvent({ ...fixtures.events[0], eventType: "unknown_event" })).toEqual({
      ok: false,
      error: "event contains an invalid enum value",
    });
    expect(validateGovernanceAuditEvent({ ...fixtures.events[0], schemaVersion: "2.0.0" })).toEqual({
      ok: false,
      error: "unsupported audit schema version",
    });
  });

  test("keeps the shared fixture assignable to TypeScript authority types", () => {
    const events: GovernanceAuditEvent[] = fixtures.events.map((event) => {
      const result = validateGovernanceAuditEvent(event);
      if (!result.ok) throw new Error(result.error);
      return result.value;
    });
    expect(events).toHaveLength(10);
  });

  test("round-trips the authority fixture through the Swift mirror", () => {
    expect(existsSync(swiftMirrorPath)).toBe(true);
    const source = readFileSync(swiftMirrorPath, "utf8");
    for (const field of [
      "eventId", "eventType", "occurredAt", "recordedAt", "actorType",
      "actorReference", "sessionId", "requestId", "correlationId", "causationId",
      "contractVersion", "inputVersion", "outputVersion", "resultStatus",
      "reasonCode", "source", "metadata", "schemaVersion", "previousEventHash",
    ]) expect(source).toMatch(new RegExp(`\\blet ${field}:`));
    for (const type of [
      "intentReceived", "commandAccepted", "commandRejected", "aiGeneration",
      "candidateCreated", "humanDecision", "versionCommit", "persistenceFailure",
      "recovery", "dataDeletion",
    ]) expect(source).toContain(`case ${type}`);
    expect(source).toContain('static let schemaVersion = "1.0.0"');
    expect(source).toContain("rejectUnknownFields");

    const buildDirectory = mkdtempSync(join(tmpdir(), "mvp-t07-contract-"));
    const runner = join(buildDirectory, "main.swift");
    const binary = join(buildDirectory, "audit-contract-parity");
    try {
      const runnerSource = `
import Foundation

let input = URL(fileURLWithPath: CommandLine.arguments[1])
let data = try Data(contentsOf: input)
let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
let events = object["events"] as! [[String: Any]]
let decoder = JSONDecoder()
let encoder = JSONEncoder.governanceAudit
let output = try events.map { event -> Any in
    let eventData = try JSONSerialization.data(withJSONObject: event, options: [.sortedKeys])
    let decoded = try GovernanceAuditContractValidator.decodeStrict(eventData)
    let encoded = try GovernanceAuditContractValidator.canonicalData(decoded)
    return try JSONSerialization.jsonObject(with: encoded)
}
let result = try JSONSerialization.data(withJSONObject: ["events": output], options: [.sortedKeys])
FileHandle.standardOutput.write(result)
`;
      writeFileSync(runner, runnerSource);
      execFileSync("/usr/bin/xcrun", ["swiftc", swiftMirrorPath, runner, "-o", binary], {
        cwd: repoRoot,
        encoding: "utf8",
      });
      const output = execFileSync(binary, [
        join(repoRoot, "src/core/governance-audit-contract/fixtures/v1.json"),
      ], { cwd: repoRoot, encoding: "utf8" });
      expect(JSON.parse(output)).toEqual(fixtures);
    } finally {
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  });
});
