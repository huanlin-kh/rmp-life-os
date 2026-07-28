import { describe, expect, test } from "vitest";

import {
  GROWTH_PATH_AI_KNOWLEDGE,
  validateLibrary,
  validateGrowthPathAIKnowledgeLibrary,
  type GrowthPathAIKnowledgeLibrary,
} from ".";

type Mutable<T> = {
  -readonly [Key in keyof T]: T[Key] extends readonly (infer Item)[]
    ? Mutable<Item>[]
    : T[Key] extends object
      ? Mutable<T[Key]>
      : T[Key];
};

function cloneLibrary(): Mutable<GrowthPathAIKnowledgeLibrary> {
  return structuredClone(
    GROWTH_PATH_AI_KNOWLEDGE,
  ) as unknown as Mutable<GrowthPathAIKnowledgeLibrary>;
}

describe("Growth Path AI Knowledge Library", () => {
  test("limits CBP4 to the initial goal-analysis responsibility", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.responsibility).toBe("goal_analysis");
    expect(GROWTH_PATH_AI_KNOWLEDGE.allowedOutputs).toEqual([
      "goal_understanding",
      "roadmap_summary",
      "stage_skeletons",
    ]);
    expect(GROWTH_PATH_AI_KNOWLEDGE.limits.stageCount).toEqual({ min: 3, max: 8 });
    expect(GROWTH_PATH_AI_KNOWLEDGE.limits.summaryNodeCount).toEqual({ min: 3, max: 6 });
  });

  test("requires evidence boundaries and dependencies for every Stage skeleton", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.stageSkeletonRequirements).toEqual({
      requiredEvidenceBoundaries: ["entry_evidence", "completion_evidence"],
      dependenciesRequired: true,
    });
  });

  test("requires evidence-aware uncertainty instead of invented certainty", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.evidence).toEqual({
      sourceKinds: ["user_goal", "deadline", "user_context"],
      claimsMustBeTraceable: true,
      unsupportedClaimsForbidden: true,
      missingContextMustBecomeWarning: true,
    });
    expect(GROWTH_PATH_AI_KNOWLEDGE.uncertainty).toEqual({
      confidenceRange: { min: 0, max: 1 },
      lowConfidenceThreshold: 0.6,
      lowConfidenceRequiresWarning: true,
      candidateMayNotAssertCanonicalTruth: true,
    });
  });

  test("records version and validation evidence without exposing it to the UI", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.versioning).toEqual({
      knowledgeVersion: "1.0.0",
      promptVersionRequired: true,
      schemaVersionRequired: true,
      modelIdentifierRequired: true,
    });
    expect(GROWTH_PATH_AI_KNOWLEDGE.audit.requiredFields).toEqual([
      "generation_id",
      "request_id",
      "request_fingerprint",
      "knowledge_version",
      "prompt_version",
      "schema_version",
      "model_identifier",
      "started_at",
      "completed_at",
      "latency_milliseconds",
      "raw_response",
      "validation_result",
    ]);
    expect(GROWTH_PATH_AI_KNOWLEDGE.audit.publicPresentationFields).toEqual([]);
  });

  test("fails closed and preserves the last confirmed aggregate", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.failures).toEqual({
      terminalStatuses: ["timeout", "malformed", "invalid", "stale", "provider_failed"],
      canonicalWriteAllowed: false,
      preserveLastConfirmedAggregate: true,
      retryRequiresNewRequestIdentity: true,
    });
  });

  test("forbids downstream generation and authority bypasses", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.prohibitions).toEqual([
      "positioning_generation",
      "quest_generation",
      "milestone_generation",
      "step_generation",
      "today_action_generation",
      "dynamic_replanning",
      "m7",
      "personal_evolution_runtime",
      "direct_aggregate_write",
      "direct_event_publish",
      "direct_route_advance",
      "ui_provider_access",
      "engine",
      "provider_invocation",
      "persistence",
    ]);
  });

  test("validates the canonical library", () => {
    expect(validateGrowthPathAIKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("keeps the machine-authoritative version and enum policies frozen", () => {
    expect(GROWTH_PATH_AI_KNOWLEDGE.versioning.knowledgeVersion).toBe("1.0.0");
    expect(GROWTH_PATH_AI_KNOWLEDGE.failures.terminalStatuses).toEqual([
      "timeout",
      "malformed",
      "invalid",
      "stale",
      "provider_failed",
    ]);
    expect(Object.isFrozen(GROWTH_PATH_AI_KNOWLEDGE)).toBe(true);
    expect(Object.isFrozen(GROWTH_PATH_AI_KNOWLEDGE.limits)).toBe(true);
    expect(Object.isFrozen(GROWTH_PATH_AI_KNOWLEDGE.allowedInputs)).toBe(true);
    expect(Object.isFrozen(GROWTH_PATH_AI_KNOWLEDGE.uncertainty.confidenceRange)).toBe(true);
    expect(Object.isFrozen(GROWTH_PATH_AI_KNOWLEDGE.audit.requiredFields)).toBe(true);
  });

  test.each([null, {}, { limits: null }, { allowedInputs: "user_goal" }])(
    "fails closed for malformed input %j without throwing",
    (input) => {
      expect(() => validateGrowthPathAIKnowledgeLibrary(input)).not.toThrow();
      expect(validateGrowthPathAIKnowledgeLibrary(input)).toEqual({
        ok: false,
        errors: expect.any(Array),
      });
    },
  );

  test("rejects unknown root and nested capability fields", () => {
    const rootUnknown = cloneLibrary() as Record<string, unknown>;
    rootUnknown.unapprovedCapability = true;
    const nestedUnknown = cloneLibrary();
    (nestedUnknown.evidence as Record<string, unknown>).unapprovedCapability = true;

    expect(validateGrowthPathAIKnowledgeLibrary(rootUnknown)).toEqual({
      ok: false,
      errors: expect.arrayContaining(["unknown key root.unapprovedCapability"]),
    });
    expect(validateGrowthPathAIKnowledgeLibrary(nestedUnknown)).toEqual({
      ok: false,
      errors: expect.arrayContaining(["unknown key evidence.unapprovedCapability"]),
    });
  });

  test.each([
    ["throwing getter", () => {
      const library = cloneLibrary() as Record<string, unknown>;
      Object.defineProperty(library, "responsibility", {
        enumerable: true,
        get: () => { throw new Error("read denied"); },
      });
      return library;
    }],
    ["revoked Proxy", () => {
      const { proxy, revoke } = Proxy.revocable({}, {});
      revoke();
      return proxy;
    }],
  ])("never throws for %s", (_name, createInput) => {
    const input = createInput();
    expect(() => validateGrowthPathAIKnowledgeLibrary(input)).not.toThrow();
    expect(validateGrowthPathAIKnowledgeLibrary(input)).toEqual({
      ok: false,
      errors: expect.arrayContaining(["validation failed: unsafe input"]),
    });
  });

  test.each([
    ["non-enumerable key", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => Object.defineProperty(library, "hidden", { value: true })],
    ["symbol key", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => Object.defineProperty(library, Symbol("hidden"), { value: true })],
    ["array method override", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => Object.defineProperty(library.allowedInputs, "includes", { value: () => true })],
    ["array accessor index", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => Object.defineProperty(library.allowedInputs, "0", { get: () => "user_goal" })],
  ] as const)("rejects %s that bypasses ordinary enumeration", (_name, mutate) => {
    const library = cloneLibrary();
    mutate(library);
    expect(validateGrowthPathAIKnowledgeLibrary(library)).toEqual({ ok: false, errors: expect.any(Array) });
  });

  test("accepts reordered policy sets but rejects reordered boundaries and duplicate replacements", () => {
    const reorderedSet = cloneLibrary();
    reorderedSet.allowedInputs.reverse();
    const reorderedBoundaries = cloneLibrary();
    reorderedBoundaries.stageSkeletonRequirements.requiredEvidenceBoundaries.reverse();
    const duplicateReplacement = cloneLibrary();
    duplicateReplacement.allowedInputs[1] = duplicateReplacement.allowedInputs[0];

    expect(validateGrowthPathAIKnowledgeLibrary(reorderedSet)).toEqual({ ok: true, errors: [] });
    expect(validateGrowthPathAIKnowledgeLibrary(reorderedBoundaries)).toEqual({ ok: false, errors: expect.any(Array) });
    expect(validateGrowthPathAIKnowledgeLibrary(duplicateReplacement)).toEqual({ ok: false, errors: expect.any(Array) });
  });

  test.each([
    ["allowedInputs", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => delete library.allowedInputs[0]],
    ["allowedOutputs", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => delete library.allowedOutputs[0]],
    ["prohibitions", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => delete library.prohibitions[0]],
    ["evidence boundaries", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => delete library.stageSkeletonRequirements.requiredEvidenceBoundaries[0]],
    ["failure statuses", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => delete library.failures.terminalStatuses[0]],
    ["audit fields", (library: Mutable<GrowthPathAIKnowledgeLibrary>) => delete library.audit.requiredFields[0]],
  ] as const)("rejects a sparse %s policy array", (_name, mutate) => {
    const library = cloneLibrary();
    mutate(library);

    expect(validateGrowthPathAIKnowledgeLibrary(library)).toEqual({
      ok: false,
      errors: expect.any(Array),
    });
  });

  test.each([
    {
      name: "responsibility expansion",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.responsibility = "quest_generation";
      },
      error: "responsibility must be goal_analysis",
    },
    {
      name: "eager Quest output",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.allowedOutputs.push("quest" as never);
      },
      error: "allowedOutputs must contain only goal_understanding, roadmap_summary, stage_skeletons",
    },
    {
      name: "missing Today Action prohibition",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.prohibitions = library.prohibitions.filter(
          (prohibition) => prohibition !== "today_action_generation",
        );
      },
      error: "prohibitions must contain the canonical prohibitions",
    },
    {
      name: "missing Stage completion evidence boundary",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.stageSkeletonRequirements = {
          requiredEvidenceBoundaries: ["entry_evidence"],
          dependenciesRequired: true,
        };
      },
      error: "stageSkeletonRequirements.requiredEvidenceBoundaries must contain the canonical evidence boundaries",
    },
    {
      name: "optional Stage dependencies",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.stageSkeletonRequirements = {
          requiredEvidenceBoundaries: ["entry_evidence", "completion_evidence"],
          dependenciesRequired: false,
        };
      },
      error: "stageSkeletonRequirements.dependenciesRequired must be true",
    },
    {
      name: "canonical write on failure",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.failures.canonicalWriteAllowed = true;
      },
      error: "failures.canonicalWriteAllowed must be false",
    },
    {
      name: "missing fingerprint audit",
      mutate: (library: Mutable<GrowthPathAIKnowledgeLibrary>) => {
        library.audit.requiredFields = library.audit.requiredFields.filter(
          (field) => field !== "request_fingerprint",
        );
      },
      error: "audit.requiredFields must contain the canonical audit fields",
    },
  ])("rejects $name", ({ mutate, error }) => {
    const library = cloneLibrary();
    mutate(library);

    expect(validateGrowthPathAIKnowledgeLibrary(library)).toEqual({
      ok: false,
      errors: expect.arrayContaining([error]),
    });
  });
});
