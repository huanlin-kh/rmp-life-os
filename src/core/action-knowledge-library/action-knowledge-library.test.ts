import { describe, expect, test } from "vitest";

import {
  ACTION_KNOWLEDGE_LIBRARY,
  VALID_ACTION_TYPES,
  validateActionKnowledgeLibrary,
  validateLibrary,
} from "./index";
import type { ActionKnowledge, ActionType } from "./types";

const REQUIRED_ACTION_TYPES: readonly ActionType[] = [
  "research",
  "contact",
  "create",
  "practice",
  "record",
  "submit",
  "review",
];

describe("Action Knowledge Library", () => {
  test("passes library integrity validation", () => {
    expect(validateActionKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("exports validateLibrary alias", () => {
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("supports all required action types", () => {
    expect(VALID_ACTION_TYPES).toEqual(REQUIRED_ACTION_TYPES);
  });

  test("provides at least 3 templates per action type", () => {
    for (const actionType of REQUIRED_ACTION_TYPES) {
      expect(ACTION_KNOWLEDGE_LIBRARY.filter((action) => action.actionType === actionType).length).toBeGreaterThanOrEqual(3);
    }
  });

  test("uses a 15 minute duration for every built-in action", () => {
    expect(ACTION_KNOWLEDGE_LIBRARY.every((action) => action.durationMinutes === 15)).toBe(true);
  });

  test("includes fallback strategies for every built-in action", () => {
    expect(ACTION_KNOWLEDGE_LIBRARY.every((action) => action.fallbackStrategy.trim().length > 0)).toBe(true);
  });

  test("includes expected evidence for every built-in action", () => {
    expect(ACTION_KNOWLEDGE_LIBRARY.every((action) => action.expectedEvidence.trim().length > 0)).toBe(true);
  });

  test("includes next action hints for every built-in action", () => {
    expect(ACTION_KNOWLEDGE_LIBRARY.every((action) => action.nextActionHint.trim().length > 0)).toBe(true);
  });

  test("contains the service offer create template", () => {
    expect(ACTION_KNOWLEDGE_LIBRARY).toContainEqual(
      expect.objectContaining({
        actionType: "create",
        title: "写出一个最小服务方案",
        durationMinutes: 15,
        nextActionHint: "进入 contact。",
      }),
    );
  });

  test("contains the 3-user contact template", () => {
    expect(ACTION_KNOWLEDGE_LIBRARY).toContainEqual(
      expect.objectContaining({
        actionType: "contact",
        title: "联系3位潜在用户",
        successCriteria: "发送3条真实消息。",
        expectedEvidence: "聊天记录。",
      }),
    );
  });

  test("detects duplicate action ids", () => {
    const duplicate = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);

    const result = validateActionKnowledgeLibrary({ actionLibrary: [ACTION_KNOWLEDGE_LIBRARY[0], duplicate] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Duplicate Action.id: ${duplicate.id}`);
  });

  test("rejects invalid actionType", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.actionType = "wait" as ActionType;

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} has invalid actionType: wait`);
  });

  test("requires durationMinutes to be greater than 0", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.durationMinutes = 0;

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have durationMinutes > 0`);
  });

  test("requires id to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.id = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain("Action must have id");
  });

  test("requires domain to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.domain = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have domain`);
  });

  test("requires title to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.title = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have title`);
  });

  test("requires description to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.description = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have description`);
  });

  test("requires startCondition to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.startCondition = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have startCondition`);
  });

  test("requires successCriteria to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.successCriteria = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have successCriteria`);
  });

  test("requires expectedEvidence to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.expectedEvidence = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have expectedEvidence`);
  });

  test("requires fallbackStrategy to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.fallbackStrategy = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have fallbackStrategy`);
  });

  test("requires nextActionHint to be non-empty", () => {
    const invalid = cloneAction(ACTION_KNOWLEDGE_LIBRARY[0]);
    invalid.nextActionHint = "";

    const result = validateActionKnowledgeLibrary({ actionLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Action ${invalid.id} must have nextActionHint`);
  });

  test("detects orphan action types with fewer than 3 templates", () => {
    const library = ACTION_KNOWLEDGE_LIBRARY.filter((action) => action.actionType !== "review");

    expect(validateActionKnowledgeLibrary({ actionLibrary: library })).toEqual({
      ok: false,
      errors: ["ActionType review must have at least 3 actions"],
    });
  });
});

function cloneAction(action: ActionKnowledge): ActionKnowledge {
  return { ...action };
}
