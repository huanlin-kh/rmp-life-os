import { readFileSync } from "node:fs";

import { describe, expect, test } from "vitest";

import {
  PLANNING_PERSISTENCE_ERROR_CODES,
  PLANNING_PERSISTENCE_HELPER_ERROR_CODES,
  PLANNING_PERSISTENCE_PROHIBITIONS,
  PLANNING_PERSISTENCE_RECOVERY_ORDER,
  PLANNING_PERSISTENCE_RULES,
  PLANNING_PERSISTENCE_WARNING_CODES,
  decodeGoalPathComponent,
  encodeGoalPathComponent,
  formatCommitDirectory,
  validatePlanningPersistenceKnowledgeLibrary,
  type PlanningPersistenceKnowledgeLibrary,
} from ".";

type Mutable<T> = {
  -readonly [Key in keyof T]: T[Key] extends readonly (infer Item)[]
    ? Mutable<Item>[]
    : T[Key] extends object
      ? Mutable<T[Key]>
      : T[Key];
};

function cloneLibrary(): Mutable<PlanningPersistenceKnowledgeLibrary> {
  return structuredClone(
    PLANNING_PERSISTENCE_RULES,
  ) as unknown as Mutable<PlanningPersistenceKnowledgeLibrary>;
}

describe("Planning Persistence Knowledge Library", () => {
  test("defines storage format version 1 under Planning/v1", () => {
    expect(PLANNING_PERSISTENCE_RULES.storageFormatVersion).toBe(1);
    expect(PLANNING_PERSISTENCE_RULES.rootComponents).toEqual(["Planning", "v1"]);
  });

  test("locks the persistence directory and filename layout", () => {
    expect(PLANNING_PERSISTENCE_RULES.layout).toEqual({
      directories: {
        goals: "goals",
        commits: "commits",
        staging: "staging",
        quarantine: "quarantine",
      },
      filenames: {
        index: "index.json",
        indexBackup: "index.backup.json",
        head: "HEAD.json",
        headBackup: "HEAD.backup.json",
        aggregate: "aggregate.json",
        events: "events.jsonl",
        metadata: "metadata.json",
      },
    });
  });

  test("formats only supported commit directory versions", () => {
    expect(formatCommitDirectory(1)).toBe("v00000001");
    expect(formatCommitDirectory(99_999_999)).toBe("v99999999");
    expect(() => formatCommitDirectory(0)).toThrow("COMMIT_VERSION_OUT_OF_RANGE");
    expect(() => formatCommitDirectory(100_000_000)).toThrow(
      "COMMIT_VERSION_OUT_OF_RANGE",
    );
    expect(() => formatCommitDirectory(1.5)).toThrow("COMMIT_VERSION_OUT_OF_RANGE");
  });

  test("encodes Goal IDs as canonical UTF-8 percent-encoded path components", () => {
    const goalId = "goal/../中文";
    const encoded = "goal%2F%2E%2E%2F%E4%B8%AD%E6%96%87";

    expect(encodeGoalPathComponent(goalId)).toBe(encoded);
    expect(decodeGoalPathComponent(encoded)).toBe(goalId);
    expect(encodeGoalPathComponent("AZaz09-_~.")).toBe("AZaz09-_~%2E");
  });

  test("enforces the APFS 255-byte encoded Goal filename limit", () => {
    const safe255 = "a".repeat(255);
    const safe256 = "a".repeat(256);
    const encoded28ChineseCharacters = "%E4%B8%AD".repeat(28);
    const encoded29ChineseCharacters = "%E4%B8%AD".repeat(29);

    expect(encodeGoalPathComponent(safe255)).toBe(safe255);
    expect(decodeGoalPathComponent(safe255)).toBe(safe255);
    expect(encodeGoalPathComponent("中".repeat(28))).toBe(encoded28ChineseCharacters);
    expect(new TextEncoder().encode(encoded28ChineseCharacters)).toHaveLength(252);
    expect(() => encodeGoalPathComponent(safe256)).toThrow(
      "GOAL_PATH_COMPONENT_TOO_LONG",
    );
    expect(() => decodeGoalPathComponent(safe256)).toThrow(
      "GOAL_PATH_COMPONENT_TOO_LONG",
    );
    expect(new TextEncoder().encode(encoded29ChineseCharacters)).toHaveLength(261);
    expect(() => encodeGoalPathComponent("中".repeat(29))).toThrow(
      "GOAL_PATH_COMPONENT_TOO_LONG",
    );
    expect(() => decodeGoalPathComponent(encoded29ChineseCharacters)).toThrow(
      "GOAL_PATH_COMPONENT_TOO_LONG",
    );
  });

  test("rejects malformed, invalid UTF-8, and non-canonical Goal path components", () => {
    expect(() => encodeGoalPathComponent("")).toThrow("ENCODING_FAILED");

    for (const encoded of ["", "goal%", "goal%2", "goal%2f", "%FF", "%41", ".", "中文"]) {
      expect(() => decodeGoalPathComponent(encoded), encoded).toThrow(
        "INVALID_GOAL_PATH_COMPONENT",
      );
    }
  });

  test("locks recovery order and no-data-loss behavior", () => {
    expect(PLANNING_PERSISTENCE_RULES.recovery.order).toEqual([
      "primary_head",
      "backup_head",
      "descending_commits",
    ]);
    expect(PLANNING_PERSISTENCE_RULES.recovery).toMatchObject({
      quarantineCorruptArtifacts: true,
      deleteQuarantinedArtifacts: false,
      indexRebuildable: true,
      silentResetAllowed: false,
    });
  });

  test("passes library integrity validation", () => {
    expect(validatePlanningPersistenceKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("deep-freezes the complete authoritative export graph", () => {
    expectFrozenGraph(PLANNING_PERSISTENCE_RULES);
    expectFrozenGraph(PLANNING_PERSISTENCE_ERROR_CODES);
    expectFrozenGraph(PLANNING_PERSISTENCE_WARNING_CODES);
    expectFrozenGraph(PLANNING_PERSISTENCE_RECOVERY_ORDER);
    expectFrozenGraph(PLANNING_PERSISTENCE_PROHIBITIONS);

    const mutableRules = PLANNING_PERSISTENCE_RULES as unknown as {
      layout: { filenames: { head: string } };
    };
    const mutableErrors = PLANNING_PERSISTENCE_ERROR_CODES as unknown as string[];
    expect(() => {
      mutableRules.layout.filenames.head = "drifted.json";
    }).toThrow(TypeError);
    expect(() => mutableErrors.push("DRIFTED")).toThrow(TypeError);
    expect(PLANNING_PERSISTENCE_RULES.layout.filenames.head).toBe("HEAD.json");
    expect(PLANNING_PERSISTENCE_ERROR_CODES).toHaveLength(10);
  });

  test("classifies helper errors separately from the 10 public persistence errors", () => {
    expect(PLANNING_PERSISTENCE_HELPER_ERROR_CODES).toEqual([
      "COMMIT_VERSION_OUT_OF_RANGE",
      "INVALID_GOAL_PATH_COMPONENT",
      "GOAL_PATH_COMPONENT_TOO_LONG",
    ]);
    expect(PLANNING_PERSISTENCE_ERROR_CODES).not.toContain(
      "GOAL_PATH_COMPONENT_TOO_LONG",
    );
  });

  test("validates canonical lists using injected mutable copies", () => {
    const library = cloneLibrary();
    swapFirstTwo(library.recovery.order);
    swapFirstTwo(library.errorCodes);
    swapFirstTwo(library.warningCodes);

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toEqual(
      expect.arrayContaining([
        'recovery.order must contain ["primary_head","backup_head","descending_commits"]',
        "errorCodes must contain the 10 stable error codes in canonical order",
        "warningCodes must contain the 5 stable warning codes in canonical order",
      ]),
    );
  });

  test("keeps the validator prohibition oracle independent from Library construction", () => {
    const validatorSource = readFileSync(
      "src/core/planning-persistence-knowledge-library/validate-library.ts",
      "utf8",
    );
    const librarySource = readFileSync(
      "src/core/planning-persistence-knowledge-library/library.ts",
      "utf8",
    );
    const sharedSymbol = "PLANNING_PERSISTENCE_MODEL_INTEGRATION_PROHIBITION";

    expect(validatorSource).not.toContain(sharedSymbol);
    expect(validatorSource).not.toMatch(
      /import\s*\{[\s\S]*?PROHIBITION[\s\S]*?\}\s*from "\.\/library"/,
    );
    expect(librarySource).not.toContain(`export const ${sharedSymbol}`);

    const library = cloneLibrary();
    library.prohibitedImplementations[3] = "model integration";
    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      'prohibitedImplementations must contain ["Repository","FileManager","UI","AI/LLM","network","UserDefaults","SwiftData","CBP1 semantic changes"]',
    );
  });

  test("rejects duplicate stable errors with a locatable validation error", () => {
    const library = cloneLibrary();
    library.errorCodes.push("GOAL_NOT_FOUND");

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      "errorCodes contains duplicate value: GOAL_NOT_FOUND",
    );
  });

  test("rejects a missing stable warning with a locatable validation error", () => {
    const library = cloneLibrary();
    library.warningCodes = library.warningCodes.filter(
      (code) => code !== "INDEX_UPDATE_DEFERRED",
    );

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      "warningCodes must contain the 5 stable warning codes in canonical order",
    );
  });

  test("rejects a non-SHA-256 integrity algorithm", () => {
    const library = cloneLibrary();
    library.integrity.algorithm = "SHA-1";

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      "integrity.algorithm must be SHA-256",
    );
  });

  test("rejects weaker iOS file protection", () => {
    const library = cloneLibrary();
    library.fileProtection.ios = ".completeUnlessOpen";

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      "fileProtection.ios must be .complete",
    );
  });

  test("rejects unsafe or non-canonical Goal path encoding rules", () => {
    const library = cloneLibrary();
    library.goalPathEncoding.dotIsSafe = true;
    library.goalPathEncoding.uppercaseHex = false;

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toEqual(
      expect.arrayContaining([
        "goalPathEncoding.dotIsSafe must be false",
        "goalPathEncoding.uppercaseHex must be true",
      ]),
    );
  });

  test("rejects Goal path component byte-limit drift", () => {
    const library = cloneLibrary();
    library.maxGoalPathComponentBytes = 256;

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      "maxGoalPathComponentBytes must be 255",
    );
  });

  test("rejects invalid Aggregate and Event byte limits", () => {
    const library = cloneLibrary();
    library.byteLimits.aggregate = 16 * 1024 * 1024 - 1;
    library.byteLimits.event = 256 * 1024 + 1;

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toEqual(
      expect.arrayContaining([
        "byteLimits.aggregate must be 16777216",
        "byteLimits.event must be 262144",
      ]),
    );
  });

  test("rejects target or Event version gaps", () => {
    const library = cloneLibrary();
    library.versioning.targetVersionIncrement = 2;
    library.versioning.eventVersionsContiguous = false;
    library.versioning.eventsEndAtTargetVersion = false;

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toEqual(
      expect.arrayContaining([
        "versioning.targetVersionIncrement must be 1",
        "versioning.eventVersionsContiguous must be true",
        "versioning.eventsEndAtTargetVersion must be true",
      ]),
    );
  });

  test("rejects silent reset behavior", () => {
    const library = cloneLibrary();
    library.recovery.silentResetAllowed = true;

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(
      "recovery.silentResetAllowed must be false",
    );
  });

  test.each([
    {
      name: "layout",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.layout.filenames.metadata = "commit.json";
      },
      error: "layout.filenames.metadata must be metadata.json",
    },
    {
      name: "commit settings",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.commitDirectory.width = 7;
      },
      error: "commitDirectory.width must be 8",
    },
    {
      name: "persisted-byte hashing",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.integrity.hashesPersistedBytes = false;
      },
      error: "integrity.hashesPersistedBytes must be true",
    },
    {
      name: "all-artifact protection",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.fileProtection.appliesToAllArtifacts = false;
      },
      error: "fileProtection.appliesToAllArtifacts must be true",
    },
    {
      name: "quarantine behavior",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.recovery.quarantineCorruptArtifacts = false;
      },
      error: "recovery.quarantineCorruptArtifacts must be true",
    },
    {
      name: "quarantine deletion",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.recovery.deleteQuarantinedArtifacts = true;
      },
      error: "recovery.deleteQuarantinedArtifacts must be false",
    },
    {
      name: "index rebuild",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.recovery.indexRebuildable = false;
      },
      error: "recovery.indexRebuildable must be true",
    },
    {
      name: "prohibitions",
      mutate: (library: Mutable<PlanningPersistenceKnowledgeLibrary>) => {
        library.prohibitedImplementations.pop();
      },
      error:
        'prohibitedImplementations must contain ["Repository","FileManager","UI","AI/LLM","network","UserDefaults","SwiftData","CBP1 semantic changes"]',
    },
  ])("rejects $name drift", ({ mutate, error }) => {
    const library = cloneLibrary();
    mutate(library);

    expect(validatePlanningPersistenceKnowledgeLibrary(library).errors).toContain(error);
  });
});

function swapFirstTwo(values: readonly unknown[]): void {
  const mutableValues = values as unknown[];
  [mutableValues[0], mutableValues[1]] = [mutableValues[1], mutableValues[0]];
}

function expectFrozenGraph(value: unknown): void {
  if (value === null || typeof value !== "object") {
    return;
  }
  expect(Object.isFrozen(value)).toBe(true);
  for (const nestedValue of Object.values(value)) {
    expectFrozenGraph(nestedValue);
  }
}
