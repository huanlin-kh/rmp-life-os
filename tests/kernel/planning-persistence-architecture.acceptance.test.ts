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
const reviewedTypeCoherenceException = [
  "src/core/conversation-state/requirements.ts",
  "src/core/conversation-state/state.ts",
  "src/core/conversation-state/transitions.test.ts",
  "src/core/conversation-state/transitions.ts",
];

const runnerWatchdogController = String.raw`
import os
import signal
import subprocess
import sys
import tempfile
import time


def validated_stage_pid():
    pid_path = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_HANG_PID_FILE")
    identity = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_HANG_IDENTITY")
    if pid_path is None or identity is None:
        return None
    try:
        content = open(pid_path, encoding="utf-8").read().strip()
        pid = int(content)
    except (FileNotFoundError, ValueError):
        return None
    if pid <= 1 or str(pid) != content:
        return None
    command = subprocess.run(
        ["ps", "-o", "command=", "-p", str(pid)],
        capture_output=True,
        text=True,
        timeout=1.0,
    ).stdout
    return pid if identity in command else None


def emergency_cleanup_stage():
    pid = validated_stage_pid()
    if pid is None:
        return True
    try:
        os.killpg(pid, signal.SIGTERM)
    except ProcessLookupError:
        return True
    deadline = time.monotonic() + 1.0
    while time.monotonic() < deadline and validated_stage_pid() == pid:
        time.sleep(0.01)
    if validated_stage_pid() != pid:
        return True
    try:
        os.killpg(pid, signal.SIGKILL)
    except ProcessLookupError:
        return True
    deadline = time.monotonic() + 1.0
    while time.monotonic() < deadline and validated_stage_pid() == pid:
        time.sleep(0.01)
    return validated_stage_pid() != pid


def wait_for_inner_stage_cleanup():
    deadline = time.monotonic() + 2.5
    while time.monotonic() < deadline:
        if validated_stage_pid() is None:
            return True
        time.sleep(0.01)
    return emergency_cleanup_stage()


def stop_runner(process):
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        return True
    try:
        process.wait(timeout=2.5)
        return wait_for_inner_stage_cleanup()
    except subprocess.TimeoutExpired:
        pass
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    try:
        process.wait(timeout=1.0)
    except subprocess.TimeoutExpired:
        return False
    return emergency_cleanup_stage()


def captured_output(stdout_file, stderr_file):
    stdout_file.seek(0)
    stderr_file.seek(0)
    return stdout_file.read(), stderr_file.read()


def wait_until_ready(process):
    readiness_path = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_READY_FILE")
    if readiness_path is None:
        return True
    deadline = time.monotonic() + 5.0
    while time.monotonic() < deadline:
        try:
            if open(readiness_path, encoding="utf-8").read() == "READY":
                return True
        except FileNotFoundError:
            pass
        if process.poll() is not None:
            return False
        time.sleep(0.01)
    return False

timeout_seconds = float(sys.argv[1])
command = sys.argv[2:]

with tempfile.TemporaryFile(mode="w+t") as stdout_file, tempfile.TemporaryFile(mode="w+t") as stderr_file:
    process = subprocess.Popen(
        command,
        stdout=stdout_file,
        stderr=stderr_file,
        text=True,
        start_new_session=True,
    )
    if not wait_until_ready(process):
        stopped = stop_runner(process)
        stdout, stderr = captured_output(stdout_file, stderr_file)
        sys.stdout.write(stdout or "")
        sys.stderr.write(stderr or "")
        print("runner readiness handshake failed", file=sys.stderr)
        raise SystemExit(126 if stopped else 125)
    try:
        process.wait(timeout=timeout_seconds)
    except subprocess.TimeoutExpired:
        stopped = stop_runner(process)
        stdout, stderr = captured_output(stdout_file, stderr_file)
        sys.stdout.write(stdout or "")
        sys.stderr.write(stderr or "")
        if not stopped:
            print(f"watchdog failed to stop runner process group {process.pid}", file=sys.stderr)
            raise SystemExit(125)
        print(f"process timed out after {timeout_seconds:g}s", file=sys.stderr)
        raise SystemExit(124)

    stdout, stderr = captured_output(stdout_file, stderr_file)
    sys.stdout.write(stdout or "")
    sys.stderr.write(stderr or "")
    raise SystemExit(process.returncode)
`;

const cbp1Baseline = "0672f1f4";
const cbp1ContractModelsPath = "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift";
const baselineExceptionAuditPath = "tests/kernel/planning-architecture.acceptance.test.ts";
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
  test.each(["", "malformed", "0", "-7"])("rejects unsafe hang PID hook content %j", (content) => {
    expect(parseSafePID(content)).toBeUndefined();
    expect(validatedLivePID(content, "must-not-match")).toBeUndefined();
  });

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
      const result = runWithDeadline(repositoryRunner, [], 10, {
        ...process.env,
        TMPDIR: temporaryRoot,
        PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_SECONDS: "0.1",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_STAGE: "compile",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_MODE: "term-resistant",
        PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_AUDIT_FILE: auditPath,
      });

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

  test("inner runner is ready before outer timeout and cleans its directly owned active Stage", () => {
    const temporaryRoot = mkdtempSync(join(tmpdir(), "planning-persistence-inner-owner-"));
    const readinessPath = join(temporaryRoot, "ready");
    const auditPath = join(temporaryRoot, "signals.log");
    const stagePIDPath = join(temporaryRoot, "stage.pid");
    const stageIdentity = `planning-owned-stage-${process.pid}-${Date.now()}`;
    let emergencyPID: number | undefined;
    try {
      const result = runWithDeadline(repositoryRunner, [], 0.1, {
        ...process.env,
        TMPDIR: temporaryRoot,
        PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_SECONDS: "3600",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_STAGE: "compile",
        PLANNING_PERSISTENCE_REPOSITORY_HANG_MODE: "term-resistant",
        PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_AUDIT_FILE: auditPath,
        PLANNING_PERSISTENCE_REPOSITORY_HANG_PID_FILE: stagePIDPath,
        PLANNING_PERSISTENCE_REPOSITORY_HANG_IDENTITY: stageIdentity,
        PLANNING_PERSISTENCE_REPOSITORY_READY_FILE: readinessPath,
      });

      expect(result.status, result.stderr).toBe(124);
      expect(result.stderr).toContain("process timed out after 0.1s");
      expect(readFileSync(readinessPath, "utf8")).toBe("READY");
      const signalEntries = readFileSync(auditPath, "utf8").trim().split("\n").map((entry) => entry.split(" "));
      expect(signalEntries.map(([name]) => name)).toEqual(["TERM", "KILL"]);
      const termToKillMilliseconds = (Number(signalEntries[1][1]) - Number(signalEntries[0][1])) * 1_000;
      expect(termToKillMilliseconds).toBeGreaterThanOrEqual(900);
      expect(termToKillMilliseconds).toBeLessThan(1_500);
      const stagePID = parseSafePID(readFileSync(stagePIDPath, "utf8"));
      expect(stagePID).toBeDefined();
      expect(processExists(stagePID!)).toBe(false);
      expect(readdirSync(temporaryRoot).sort()).toEqual(["ready", "signals.log", "stage.pid"]);
      expect(readFileSync(repositoryRunner, "utf8")).toContain(
        "Cleanup ownership: directly launched active Stage PID/process group only",
      );
      expect(readFileSync(repositoryRunner, "utf8")).toContain(
        "Arbitrary grandchildren that daemonize into another session are outside this guarantee",
      );
    } finally {
      if (existsSync(stagePIDPath)) {
        emergencyPID = validatedLivePID(readFileSync(stagePIDPath, "utf8"), stageIdentity);
      }
      if (emergencyPID !== undefined) process.kill(emergencyPID, "SIGKILL");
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
    expect(cbp1Changes, "CBP1 exception must change only ContractModels.swift and its closed baseline-exception audit").toEqual([
      cbp1ContractModelsPath,
      baselineExceptionAuditPath,
    ]);

    const baseline = gitFile(cbp1Baseline, cbp1ContractModelsPath);
    const current = readFileSync(join(repoRoot, cbp1ContractModelsPath), "utf8");
    expect(current, "CBP1 exception must add at least one type-level nonisolated marker").not.toBe(baseline);
    expect(typeIsolationExceptions(current), "CBP1 exception declaration set changed").toEqual(cbp1ContractModelTypes.slice(9));
    expect(sendableConformances(current), "CBP1 Sendable declaration set changed").toEqual(cbp1ContractModelTypes);
    expect(stripConcurrencyException(current), "CBP1 fields, order, raw values, defaults, and logic changed").toBe(baseline);
    const baselineExceptionAudit = readFileSync(join(repoRoot, baselineExceptionAuditPath), "utf8");
    expect(baselineExceptionAudit).toContain("CBP-BASELINE-EX1-Type-Coherence.md");
    expect(baselineExceptionAudit).toContain("**Status:** CLOSED — PASS");
    for (const path of reviewedTypeCoherenceException) expect(baselineExceptionAudit).toContain(`"${path}"`);
    expect(changedSince(coreBaseline, frozenCorePaths), "unreviewed M1-M6 frozen files changed").toEqual(reviewedTypeCoherenceException);
    const exception = readFileSync(join(repoRoot, "docs/Exceptions/CBP-BASELINE-EX1-Type-Coherence.md"), "utf8");
    expect(exception).toContain("**Status:** CLOSED — PASS");
    for (const path of reviewedTypeCoherenceException) expect(exception).toContain(`\`${path}\``);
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
  const result = spawnSync("python3", ["-c", runnerWatchdogController, String(timeoutSeconds), command, ...args], {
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

function parseSafePID(content: string): number | undefined {
  if (content.trim() === "") return undefined;
  const pid = Number(content);
  return Number.isSafeInteger(pid) && pid > 1 ? pid : undefined;
}

function validatedLivePID(content: string, identity: string): number | undefined {
  const pid = parseSafePID(content);
  if (pid === undefined) return undefined;
  try {
    const command = execFileSync("ps", ["-o", "command=", "-p", String(pid)], { encoding: "utf8" });
    return command.includes(identity) ? pid : undefined;
  } catch {
    return undefined;
  }
}

function successfulOutput(command: string, args: string[], timeoutSeconds: number): string {
  const result = runWithDeadline(command, args, timeoutSeconds);
  expect(result.status, result.stderr).toBe(0);
  return result.stdout.trim();
}
