// @vitest-environment node

import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../../", import.meta.url));
const persistenceRoot = join(repoRoot, "mylifeos/mylifeos/Models/PlanningPersistence");
const xcodeProjectPath = join(repoRoot, "mylifeos/mylifeos.xcodeproj/project.pbxproj");
const repositoryPath = join(persistenceRoot, "PlanningFileRepository.swift");
const enginePath = join(persistenceRoot, "PlanningPersistenceEngine.swift");
const reviewPath = join(repoRoot, "docs/PlanningPersistenceArchitectureReview.md");
const repositoryRunner = join(repoRoot, "scripts/run-planning-persistence-repository-tests.sh");
const expectedXcodeToolchain = "Xcode 26.3\nBuild version 17C529";
const xcodeUpcomingFeatures = [
  "DisableOutwardActorInference",
  "InferSendableFromCaptures",
  "GlobalActorIsolatedTypesUsability",
  "MemberImportVisibility",
  "InferIsolatedConformances",
  "NonisolatedNonsendingByDefault",
];

const processTreeController = String.raw`
import os
import signal
import subprocess
import sys
import time


def process_tree(root_pid):
    result = subprocess.run(
        ["ps", "-axo", "pid=,ppid="],
        check=True,
        capture_output=True,
        text=True,
    )
    children = {}
    for line in result.stdout.splitlines():
        pid, parent_pid = (int(value) for value in line.split())
        children.setdefault(parent_pid, []).append(pid)
    tree = []

    def visit(pid):
        tree.append(pid)
        for child_pid in children.get(pid, []):
            visit(child_pid)

    visit(root_pid)
    return tree


def process_exists(pid):
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False


def signal_processes(pids, requested_signal):
    for pid in reversed(pids):
        try:
            os.kill(pid, requested_signal)
        except ProcessLookupError:
            pass

timeout_seconds = float(sys.argv[1])
command = sys.argv[2:]
process = subprocess.Popen(
    command,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    text=True,
    start_new_session=True,
)

try:
    stdout, stderr = process.communicate(timeout=timeout_seconds)
except subprocess.TimeoutExpired:
    tracked_pids = process_tree(process.pid)
    signal_processes(tracked_pids, signal.SIGTERM)
    grace_deadline = time.monotonic() + 1.0
    while time.monotonic() < grace_deadline and any(process_exists(pid) for pid in tracked_pids):
        for pid in process_tree(process.pid) if process_exists(process.pid) else []:
            if pid not in tracked_pids:
                tracked_pids.append(pid)
        time.sleep(0.02)
    survivors = [pid for pid in tracked_pids if process_exists(pid)]
    signal_processes(survivors, signal.SIGKILL)
    stdout, stderr = process.communicate()
    reap_deadline = time.monotonic() + 1.0
    while time.monotonic() < reap_deadline and any(process_exists(pid) for pid in survivors):
        time.sleep(0.02)
    sys.stdout.write(stdout or "")
    sys.stderr.write(stderr or "")
    print(f"process timed out after {timeout_seconds:g}s", file=sys.stderr)
    raise SystemExit(124)

sys.stdout.write(stdout or "")
sys.stderr.write(stderr or "")
raise SystemExit(process.returncode)
`;

const cbp1Baseline = "0672f1f4";
const cbp1ContractModelsPath = "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift";
const cbp1ContractModelTypes = [
  "PlanningGoalStatus",
  "PlanningRoadmapStatus",
  "PlanningStageStatus",
  "PlanningQuestStatus",
  "PlanningMilestoneStatus",
  "PlanningStepStatus",
  "PlanningPositioningSessionStatus",
  "PlanningAIGenerationStatus",
  "PlanningPathType",
  "PlanningContractGoal",
  "PlanningContractRoadmapVersion",
  "PlanningContractRoadmapTrack",
  "PlanningContractRoadmapLoop",
  "PlanningContractRoadmap",
  "PlanningContractStage",
  "PlanningContractQuest",
  "PlanningContractMilestone",
  "PlanningContractStep",
  "PlanningContractPositioningAnswer",
  "PlanningContractPositioningSession",
  "PlanningContractAggregate",
  "PlanningJSONValue",
];
const cbp1FrozenPaths = [
  "docs/PlanningSystemKnowledgeLibrary.md",
  "docs/PlanningSystemContract.md",
  "docs/PlanningPhase1ArchitectureReview.md",
  "src/core/planning-knowledge-library",
  "src/core/planning-contract",
  "src/core/planning-state-machine",
  "tests/fixtures/planning",
  "tests/kernel/planning-contract.acceptance.test.ts",
  "tests/kernel/planning-state-machine.integration.test.ts",
  "tests/kernel/planning-architecture.acceptance.test.ts",
  "mylifeos/mylifeos/Models/Planning",
  "scripts/run-planning-contract-swift-tests.sh",
  "scripts/test-planning-contract-fixtures.swift",
];
const coreBaseline = "38e660f7";
const frozenCorePaths = [
  "src/core/conversation-state", "src/core/engine-contract", "src/core/intent-engine",
  "src/core/result-retrieval-engine", "src/core/result-confirm-engine",
  "src/core/verification-engine",
  "src/core/stage-library", "src/core/stage-contract", "src/core/stage-retrieval-engine",
  "src/core/position-knowledge-library", "src/core/position-contract", "src/core/position-evaluation-engine",
  "src/core/blueprint-knowledge-library", "src/core/blueprint-contract", "src/core/blueprint-retrieval-engine",
  "src/core/action-knowledge-library", "src/core/action-contract", "src/core/action-retrieval-engine",
  "src/core/action-loop",
];

describe("Planning Persistence architecture boundary", () => {
  test("keeps FileManager exclusively in PlanningFileRepository", () => {
    const matches = sourceFiles(persistenceRoot)
      .filter((path) => /\bFileManager\b/.test(readFileSync(path, "utf8")))
      .map((path) => basename(path));

    expect(matches).toEqual(["PlanningFileRepository.swift"]);
  });

  test("keeps forbidden product and provider dependencies out of Persistence source", () => {
    const source = sourceFiles(persistenceRoot).map((path) => readFileSync(path, "utf8")).join("\n");

    for (const forbidden of [
      "UserDefaults", "SwiftData", "SwiftUI", "URLSession", "OpenAI", "Anthropic", "Gemini",
      "PlanningCoordinator", "ExpeditionBlueprintStore",
    ]) {
      expect(source, `Persistence source must not contain ${forbidden}`).not.toContain(forbidden);
    }
  });

  test("keeps the Engine pure and makes the Repository execute its CommitPlan", () => {
    const engine = readFileSync(enginePath, "utf8");
    const repository = readFileSync(repositoryPath, "utf8");

    expect(engine).not.toMatch(/\bFileManager\b|\.write\s*\(|\bmoveItem\s*\(|\breplaceItem(?:At)?\s*\(/);
    expect(repository).toMatch(/^actor PlanningFileRepository\s*:/m);
    expect(repository).toContain("PlanningPersistenceEngine.makeCommitPlan(");
  });

  test("binds PlanningPersistence sources to the synchronized mylifeos app target", () => {
    const project = readFileSync(xcodeProjectPath, "utf8");
    const synchronizedRoot = pbxObject(project, "mylifeos", "PBXFileSystemSynchronizedRootGroup");
    const appTarget = pbxObject(project, "mylifeos", "PBXNativeTarget");
    const membershipExceptions = [...project.matchAll(/membershipExceptions = \(([\s\S]*?)\);/g)]
      .map((match) => match[1]);

    expect(synchronizedRoot.body).toMatch(/\bpath = mylifeos;/);
    expect(appTarget.body).toMatch(new RegExp(`fileSystemSynchronizedGroups = \\([\\s\\S]*?${synchronizedRoot.id}`));
    expect(existsSync(persistenceRoot)).toBe(true);
    expect(sourceFiles(persistenceRoot).length).toBeGreaterThan(0);
    expect(membershipExceptions.every((entries) => !entries.includes("PlanningPersistence"))).toBe(true);
    expect(readFileSync(reviewPath, "utf8")).toContain("iOS-target slice + project membership gate");
  });

  test("production runner escalates a TERM-resistant hang to KILL and cleans temporary state", () => {
    const temporaryRoot = mkdtempSync(join(tmpdir(), "planning-persistence-production-timeout-"));
    const auditPath = join(temporaryRoot, "signals.log");
    try {
      const result = spawnSync(repositoryRunner, [], {
        cwd: repoRoot,
        encoding: "utf8",
        env: {
          ...process.env,
          TMPDIR: temporaryRoot,
          PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_SECONDS: "0.1",
          PLANNING_PERSISTENCE_REPOSITORY_HANG_STAGE: "compile",
          PLANNING_PERSISTENCE_REPOSITORY_HANG_MODE: "term-resistant",
          PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_AUDIT_FILE: auditPath,
        },
        maxBuffer: 1024 * 1024,
        timeout: 10_000,
        killSignal: "SIGKILL",
      });

      if (result.error) throw result.error;
      expect(result.status, result.stderr).toBe(124);
      expect(result.stdout).toBe("");
      expect(result.stderr).toContain("timed out during compile (0.1s total)");
      const signalEntries = readFileSync(auditPath, "utf8").trim().split("\n").map((entry) => entry.split(" "));
      expect(signalEntries.map(([name]) => name)).toEqual(["TERM", "KILL"]);
      const termToKillMilliseconds = (Number(signalEntries[1][1]) - Number(signalEntries[0][1])) * 1_000;
      expect(Number.isFinite(termToKillMilliseconds)).toBe(true);
      expect(termToKillMilliseconds).toBeGreaterThanOrEqual(900);
      expect(termToKillMilliseconds).toBeLessThan(1_500);
      expect(readdirSync(temporaryRoot).sort()).toEqual(["signals.log"]);
    } finally {
      rmSync(temporaryRoot, { force: true, recursive: true });
    }
  });

  test("outer watchdog kills detached descendants and permits runner cleanup", () => {
    const temporaryRoot = mkdtempSync(join(tmpdir(), "planning-persistence-outer-timeout-"));
    const hangPIDPath = join(temporaryRoot, "hang.pid");
    let hangPID: number | undefined;
    try {
      const result = runWithDeadline(repositoryRunner, [], 1, {
        TMPDIR: temporaryRoot,
        PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_SECONDS: "3600",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_STAGE: "compile",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_MODE: "term-resistant",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_PID_FILE: hangPIDPath,
      });

      expect(result.status, result.stderr).toBe(124);
      expect(result.stderr).toContain("process timed out after 1s");
      hangPID = Number(readFileSync(hangPIDPath, "utf8"));
      expect(Number.isInteger(hangPID)).toBe(true);
      expect(processExists(hangPID)).toBe(false);
      expect(readdirSync(temporaryRoot).sort()).toEqual(["hang.pid"]);
    } finally {
      if (hangPID !== undefined && processExists(hangPID)) process.kill(hangPID, "SIGKILL");
      rmSync(temporaryRoot, { force: true, recursive: true });
    }
  });

  test("pins the reviewed Xcode toolchain and effective Swift feature fingerprint", () => {
    const project = readFileSync(xcodeProjectPath, "utf8");
    const review = readFileSync(reviewPath, "utf8");
    const configurations = nativeTargetBuildConfigurations(project, "mylifeos");

    expect(successfulOutput("xcodebuild", ["-version"], 10)).toBe(expectedXcodeToolchain);
    expect([...configurations.keys()].sort()).toEqual(["Debug", "Release"]);
    for (const [name, settings] of configurations) {
      expect(buildSetting(settings, "SWIFT_VERSION"), `${name} Swift version drifted`).toBe("5.0");
      expect(buildSetting(settings, "SWIFT_DEFAULT_ACTOR_ISOLATION"), `${name} actor isolation drifted`).toBe("MainActor");
      expect(buildSetting(settings, "SWIFT_APPROACHABLE_CONCURRENCY"), `${name} concurrency mode drifted`).toBe("YES");
      expect(
        buildSetting(settings, "SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY"),
        `${name} MemberImportVisibility drifted`,
      ).toBe("YES");
      expect(settings, `${name} must not disable an upcoming feature`).not.toMatch(
        /\bSWIFT_UPCOMING_FEATURE_[A-Z0-9_]+\s*=\s*NO;/,
      );
    }
    expect(review).toContain(expectedXcodeToolchain.replace("\n", " / "));
    for (const feature of xcodeUpcomingFeatures) expect(review).toContain(feature);
  });

  test("compiles the iOS-target Swift slice with Xcode Swift 5 MainActor settings without warnings", () => {
    const buildDirectory = mkdtempSync(join(tmpdir(), "planning-persistence-architecture-"));
    const modulePath = join(buildDirectory, "PlanningPersistenceArchitectureGate.swiftmodule");
    const sendableAssertionsPath = join(buildDirectory, "PlanningContractSendableAssertions.swift");
    writeFileSync(sendableAssertionsPath, sendableAssertions(cbp1ContractModelTypes));
    try {
      const sdkPath = successfulOutput("xcrun", ["--sdk", "iphonesimulator", "--show-sdk-path"], 10);
      const sdkVersion = successfulOutput("xcrun", ["--sdk", "iphonesimulator", "--show-sdk-version"], 10);
      const result = runWithDeadline("xcrun", [
        "swiftc",
        "-parse-as-library",
        "-emit-module",
        "-module-name", "PlanningPersistenceArchitectureGate",
        "-swift-version", "5",
        "-warnings-as-errors",
        "-default-isolation", "MainActor",
        ...xcodeUpcomingFeatures.flatMap((feature) => ["-enable-upcoming-feature", feature]),
        "-sdk", sdkPath,
        "-target", `arm64-apple-ios${sdkVersion}-simulator`,
        join(repoRoot, "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift"),
        ...sourceFiles(persistenceRoot),
        sendableAssertionsPath,
        "-emit-module-path", modulePath,
      ], 30);
      expect(result.status, result.stderr).toBe(0);
      expect(existsSync(modulePath)).toBe(true);
    } finally {
      rmSync(buildDirectory, { force: true, recursive: true });
    }
  }, 35_000);

  test("allows only the reviewed CBP1 type-isolation exception and freezes all semantics", () => {
    const cbp1Changes = changedSince(cbp1Baseline, cbp1FrozenPaths);
    expect(cbp1Changes, "CBP1 exception must change exactly ContractModels.swift").toEqual([cbp1ContractModelsPath]);

    const baseline = gitFile(cbp1Baseline, cbp1ContractModelsPath);
    const current = readFileSync(join(repoRoot, cbp1ContractModelsPath), "utf8");
    expect(current, "CBP1 exception must add at least one type-level nonisolated marker").not.toBe(baseline);
    expect(typeIsolationExceptions(current), "CBP1 exception declaration set changed").toEqual(cbp1ContractModelTypes.slice(9));
    expect(sendableConformances(current), "CBP1 Sendable declaration set changed").toEqual(cbp1ContractModelTypes);
    expect(stripConcurrencyException(current), "CBP1 fields, order, raw values, defaults, and logic changed").toBe(baseline);
    expect(changedSince(coreBaseline, frozenCorePaths), "M1-M6 frozen files changed").toEqual([]);
  });

  test("keeps public Contract DTOs redacted and free of storage, byte, and UI diagnostics", () => {
    const contractSources = [
      join(repoRoot, "src/core/planning-persistence-contract/types.ts"),
      join(persistenceRoot, "PlanningPersistenceContract.swift"),
    ].map((path) => readFileSync(path, "utf8"));
    const publicContract = contractSources.join("\n");
    const persistenceSource = sourceFiles(persistenceRoot).map((path) => readFileSync(path, "utf8")).join("\n");

    expect(persistenceSource).not.toContain("@unchecked Sendable");
    expect(publicContract).not.toMatch(/\b(?:absolutePath|underlyingError|rawBytes|rawContents|base64|jsonString|transactionId|stagingId)\b/i);
    expect(publicContract).not.toMatch(/\b(?:viewState|viewModel|screen|button|subtitle|displayText)\b/i);
    expect(contractSources[0]).toMatch(/interface PlanningPersistenceSafeContext \{\s*goalId\?: string;\s*artifactId\?: string;\s*expectedVersion\?: number;\s*actualVersion\?: number;\s*recoveredFromVersion\?: number;\s*\}/);
    expect(contractSources[1]).toMatch(/struct PlanningPersistenceSafeContext:[\s\S]*?let goalId: String\?[\s\S]*?let artifactId: String\?[\s\S]*?let expectedVersion: Int\?[\s\S]*?let actualVersion: Int\?[\s\S]*?let recoveredFromVersion: Int\?[\s\S]*?\n\}/);
  });

  test("keeps the real-filesystem runner deterministic with seventeen cases and ten failure points", () => {
    const output = execFileSync(repositoryRunner, [], {
      cwd: repoRoot,
      encoding: "utf8",
      maxBuffer: 1024 * 1024,
      timeout: 65_000,
      killSignal: "SIGKILL",
    }).trim();

    expect(output).toBe('{"failures":[],"failurePointsPassed":10,"passed":17}');
    expect(JSON.parse(output)).toEqual({ failures: [], failurePointsPassed: 10, passed: 17 });
  }, 70_000);

  test("records every mandatory decision, evidence boundary, and explicit deferral", () => {
    expect(existsSync(reviewPath), "Planning Persistence Architecture Review must exist").toBe(true);
    const review = readFileSync(reviewPath, "utf8");

    for (const evidence of [
      "Status: PASS", "Knowledge Library authority", "pure Engine", "only Repository I/O",
      "legal and redacted Contract", "ConversationState", "CBP1", "LLM", "network", "UI", "database",
      "Aggregate", "Event", "hash history", "aggregate version", "commit version", "schema version",
      "storage format version", "Baseline exceptions", "Coordinator", "sync", "delete", "migration",
      "encryption", "Goal → Stage → Quest → Milestone → Step", "generation timing", "runtime ownership",
      "approved local persistence boundary", "second product entry",
    ]) {
      expect(review, `review must document ${evidence}`).toContain(evidence);
    }
  });
});

function sourceFiles(root: string): string[] {
  return walk(root).filter((path) => path.endsWith(".swift")).sort();
}

function walk(path: string): string[] {
  if (!existsSync(path)) return [];
  if (!statSync(path).isDirectory()) return [path];
  return readdirSync(path).flatMap((entry) => walk(join(path, entry)));
}

function changedSince(baseline: string, paths: string[]): string[] {
  return execFileSync("git", ["diff", "--name-only", baseline, "--", ...paths], {
    cwd: repoRoot,
    encoding: "utf8",
    timeout: 10_000,
    killSignal: "SIGKILL",
  }).trim().split("\n").filter(Boolean);
}

function gitFile(revision: string, path: string): string {
  return execFileSync("git", ["show", `${revision}:${path}`], {
    cwd: repoRoot,
    encoding: "utf8",
    timeout: 10_000,
    killSignal: "SIGKILL",
  });
}

function stripConcurrencyException(source: string): string {
  return source
    .replace(/^nonisolated (?=(?:struct|enum)\s)/gm, "")
    .replace(/^((?:struct|enum)\s+\w+:[^{\n]*), Sendable \{/gm, "$1 {");
}

function typeIsolationExceptions(source: string): string[] {
  return [...source.matchAll(/^nonisolated (?:struct|enum)\s+(\w+)/gm)].map((match) => match[1]);
}

function sendableConformances(source: string): string[] {
  return [...source.matchAll(/^(?:nonisolated )?(?:struct|enum)\s+(\w+):[^{\n]*, Sendable \{/gm)]
    .map((match) => match[1]);
}

function sendableAssertions(typeNames: string[]): string {
  const assertions = typeNames.map((name) => `    requireSendable(${name}.self)`).join("\n");
  return `private func requireSendable<T: Sendable>(_: T.Type) {}\n\nprivate func assertPlanningContractModelsAreSendable() {\n${assertions}\n}\n`;
}

function pbxObject(source: string, comment: string, isa: string): { id: string; body: string } {
  const escapedComment = comment.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const match = source.match(new RegExp(
    `([A-F0-9]{24}) /\\* ${escapedComment} \\*/ = \\{\\n\\s*isa = ${isa};([\\s\\S]*?)\\n\\s*\\};`,
  ));
  expect(match, `${isa} object for ${comment} must exist`).not.toBeNull();
  return { id: match![1], body: match![2] };
}

function pbxObjectById(source: string, id: string, isa: string): string {
  const match = source.match(new RegExp(
    `${id} /\\*[^\n]*\\*/ = \\{\\n\\s*isa = ${isa};([\\s\\S]*?)\\n\\s*\\};`,
  ));
  expect(match, `${isa} object ${id} must exist`).not.toBeNull();
  return match![1];
}

function nativeTargetBuildConfigurations(source: string, targetName: string): Map<string, string> {
  const target = pbxObject(source, targetName, "PBXNativeTarget");
  const configurationListId = target.body.match(/buildConfigurationList = ([A-F0-9]{24}) /)?.[1];
  expect(configurationListId, `${targetName} must own a build configuration list`).toBeDefined();
  const configurationList = pbxObjectById(source, configurationListId!, "XCConfigurationList");
  const entries = [...configurationList.matchAll(/([A-F0-9]{24}) \/\* ([^*]+) \*\//g)];
  return new Map(entries.map(([, id, name]) => {
    const match = source.match(new RegExp(
      `${id} /\\* ${name} \\*/ = \\{\\n\\s*isa = XCBuildConfiguration;\\n\\s*buildSettings = \\{([\\s\\S]*?)\\n\\s*\\};\\n\\s*name = ${name};`,
    ));
    expect(match, `${targetName} ${name} must own build settings`).not.toBeNull();
    return [name, match![1]];
  }));
}

function buildSetting(settings: string, name: string): string | undefined {
  const escapedName = name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  return settings.match(new RegExp(`^\\s*${escapedName} = ([^;]+);`, "m"))?.[1];
}

function runWithDeadline(
  command: string,
  args: string[],
  timeoutSeconds: number,
  environment: NodeJS.ProcessEnv = process.env,
): {
  status: number;
  stdout: string;
  stderr: string;
} {
  const result = spawnSync("python3", ["-c", processTreeController, String(timeoutSeconds), command, ...args], {
    cwd: repoRoot,
    encoding: "utf8",
    env: { ...process.env, ...environment },
    maxBuffer: 4 * 1024 * 1024,
  });
  if (result.error) throw result.error;
  return { status: result.status ?? 1, stdout: result.stdout ?? "", stderr: result.stderr ?? "" };
}

function processExists(pid: number): boolean {
  try {
    process.kill(pid, 0);
    return true;
  } catch {
    return false;
  }
}

function successfulOutput(command: string, args: string[], timeoutSeconds: number): string {
  const result = runWithDeadline(command, args, timeoutSeconds);
  expect(result.status, result.stderr).toBe(0);
  return result.stdout.trim();
}
