# Goal Readiness and Path Quality Gate Design

Date: 2026-07-13
Status: Approved design, pending implementation plan

## 1. Problem

The starter guide currently treats a generic local fallback as a successful AI result when the premium architect does not return within 2.2 seconds. The fallback produces reusable phrases such as “边界确认”“路径成形”“最终验收”, persists them, and presents “AI 已理解你的目标”.

This violates the single-entry rule and creates a false-success state. It can also split persistence: fallback decomposition and summary can be new while a previously stored authoritative architecture remains present.

The system must never claim to understand an underspecified goal such as “学会编程”. It must clarify the goal first, generate a complete architecture only after the endpoint is sufficiently defined, independently review semantic quality, and persist only an accepted result.

## 2. Product Decisions

- Clarification happens inside the current goal-entry page.
- One question is shown at a time.
- Each question contains 3–5 AI-generated options plus a custom-answer entry.
- The system asks at most five questions.
- If the goal is still not ready after five answers, generation stops and the user is asked to rewrite the goal.
- Quality has priority over the previous 2–3 second target. Formal architecture generation and review may take approximately 8–20 seconds.
- No generic architecture or summary fallback is allowed.

## 3. System Boundaries

The flow is split into six bounded units:

1. `GoalProfileAnalysisService`
   - Extracts only facts explicitly stated in the original goal into a contract-valid profile patch.
   - Marks unsupported dimensions unresolved instead of inferring an answer.
   - Does not decide readiness, generate questions, generate paths, or save state.

2. `GoalReadinessEngine`
   - Reads a structured goal profile.
   - Uses deterministic readiness rules from the knowledge library.
   - Selects the single highest-value unresolved dimension.
   - Does not call an LLM and does not save state.

3. `GoalClarificationQuestionService`
   - Receives one unresolved dimension and the current goal profile.
   - Produces one question, 3–5 options, and structured patches.
   - Does not decide whether the goal is ready.

4. `GoalPathArchitectAIService`
   - Runs only after readiness passes.
   - Produces a complete path architecture with explicit state transitions and evidence.
   - Does not save state.

5. `GoalPathQualityGate`
   - Runs deterministic structural validation.
   - Calls a fresh-context semantic Critic after structure passes.
   - Returns `accept`, `repair`, or `clarify`.
   - Allows at most one architect repair.

6. `ExpeditionBlueprintStore`
   - Is the only final persistence entry.
   - Atomically stores the accepted architecture and all compatibility projections.
   - Never persists a draft or rejected path as a formal architecture.

## 4. Goal Readiness Profile

```json
{
  "originalGoal": "学会编程",
  "normalizedGoal": "",
  "goalDomain": "learning",
  "intendedOutcome": "",
  "applicationContext": "",
  "successEvidence": [],
  "constraints": {
    "deadline": "30天"
  },
  "resolvedDimensions": [],
  "unresolvedDimensions": [
    "intendedOutcome",
    "applicationContext",
    "successEvidence"
  ],
  "readiness": "needsClarification",
  "questionCount": 0
}
```

Readiness requires all of the following:

- a normalized goal with a recognizable endpoint;
- a non-empty intended outcome;
- a defined application context;
- at least one observable success-evidence statement;
- no blocking unresolved dimension.

Model confidence alone cannot mark a goal ready.

## 5. Clarification Contract

```json
{
  "questionId": "question_1",
  "targetDimension": "applicationContext",
  "question": "你最希望用编程完成什么？",
  "options": [
    {
      "id": "build_app",
      "title": "开发一个 App",
      "profilePatch": {
        "applicationContext": "独立开发可运行的 App"
      }
    }
  ],
  "customAnswerAllowed": true
}
```

Rules:

- A question targets exactly one unresolved dimension.
- Options must add information, not paraphrase the original goal.
- Every option carries a structured, contract-valid profile patch.
- A custom answer is normalized into the same patch format before merging.
- Resolved dimensions are not asked again.
- The next question is selected only after the prior patch is merged and readiness is reevaluated.
- Five unsuccessful rounds transition to `clarificationLimitReached`.

## 6. State Machine

```text
idle
→ evaluatingGoal
→ clarifying
→ readyForArchitecture
→ generatingArchitecture
→ reviewingArchitecture
→ succeeded
```

Failure and recovery states:

```text
clarifying → clarificationLimitReached
generatingArchitecture → generationFailed
reviewingArchitecture → repairRequested → generatingArchitecture
reviewingArchitecture → clarificationRequested → clarifying
reviewingArchitecture → qualityRejected
```

Invariants:

- `succeeded` always contains an accepted `GoalPathArchitecture`.
- A timeout or invalid response never transitions to `succeeded`.
- Editing the original goal invalidates the active clarification session and generated draft.
- Every asynchronous request carries a goal fingerprint; stale results cannot update current state.
- Formal persistence happens only on the `reviewingArchitecture → succeeded` transition.
- Clarification session state may be persisted separately for resume, but it cannot populate formal path fields.

## 7. Path Architecture Contract Extension

Each backend stage must expose its real state transition:

```json
{
  "id": "stage_2",
  "title": "独立构建",
  "stateBefore": "只能跟随教程完成零散练习",
  "stateAfter": "可以独立完成一个可运行的小程序",
  "goalContribution": "证明用户具备把想法转成程序的能力",
  "entryEvidence": [
    "已经掌握目标方向所需的基础语法"
  ],
  "completionEvidence": [
    "脱离教程完成一个可以运行的作品",
    "能够解释作品的主要结构和运行过程"
  ],
  "dependsOn": ["stage_1"],
  "canRunInParallelWith": []
}
```

The architecture must map every confirmed success-evidence item to at least one stage. Its final stage must directly close the normalized goal.

## 8. Quality Gate

### 8.1 Deterministic validation

The structural validator rejects:

- invalid counts, IDs, references, tracks, loops, or dependency cycles;
- stages without `stateBefore`, `stateAfter`, `goalContribution`, entry evidence, or completion evidence;
- success evidence not covered by any stage;
- duplicate state transitions or evidence;
- summary nodes without valid source stages and evidence references;
- known generic fallback phrases;
- a final stage that does not map to the success definition.

### 8.2 Independent semantic Critic

The Critic receives the ready goal profile and complete architecture in a fresh context. It does not generate a replacement path.

```json
{
  "decision": "accept | repair | clarify",
  "issues": [
    {
      "stageId": "stage_2",
      "type": "generic_stage",
      "reason": "该阶段可以原样用于完全不同的目标"
    }
  ],
  "missingSuccessEvidence": [],
  "repairInstructions": []
}
```

It reviews:

- goal specificity;
- observable state change;
- real-world verifiability;
- causal completeness;
- final-goal closure;
- unsupported invention.

Handling:

- `accept`: persist and present.
- `repair`: send explicit issues to the Architect once, then rerun both gates.
- `clarify`: return the missing dimension to the clarification flow.
- A second rejection becomes `qualityRejected`; the UI offers retry and never substitutes a template.

## 9. Frontend Projection

The frontend path is a controlled projection of accepted backend stages, not a second independent story.

```json
{
  "title": "独立构建",
  "summary": "脱离教程完成可运行作品",
  "sourceStageIds": ["stage_2"],
  "evidenceIds": ["evidence_2_1"]
}
```

Every displayed node must trace to backend state changes and completion evidence. The phrases in the reported screenshot—“边界确认”“路径成形”“首果验证”“核心达成”“最终验收”—are explicit rejection fixtures.

## 10. UI Behavior

On the current goal-entry page:

1. The user enters a goal and taps the understanding action.
2. Explicit facts are extracted into the goal profile, then readiness is evaluated without navigation.
3. If incomplete, the readiness engine selects one missing dimension and one clarification question appears beneath the retained goal input.
4. The user selects one of 3–5 options or enters a custom answer.
5. The profile patch is merged and the next readiness decision runs.
6. When ready, the primary action becomes “生成我的成长路径”.
7. Generation shows honest phases: understanding, architecture generation, and quality review.

Failures show retry or rewrite actions. The UI never displays “AI 已理解你的目标” before an accepted architecture exists.

## 11. Timing Policy

- Readiness evaluation is local and immediate.
- Clarification question generation has its own visible loading and retry state.
- Formal Architect plus Critic is allowed approximately 8–20 seconds.
- There is no 2.2-second architecture timeout that converts to success.
- Route-generation latency budgets remain separate and cannot alter architecture validity.

## 12. Verification

### Unit tests

- readiness profiles for learning, project, career, income, health, relationship, exploratory, and maintenance goals;
- fact extraction rejects invented outcomes, contexts, and success evidence;
- structured patch validation and merge behavior;
- one-dimension-per-question enforcement;
- no repeated questions;
- five-question limit;
- every state-machine transition and illegal transition;
- stage state-transition and evidence coverage validation;
- generic fallback rejection.

### Integration tests

- “学会编程” enters clarification and cannot generate directly;
- “学会编程并独立发布一个记账 App” can reach architecture generation;
- timeout, malformed output, critic rejection, stale request, and goal edits cannot publish success;
- critic `clarify` returns to the same clarification session;
- only accepted architecture is atomically persisted;
- every frontend node traces to backend stage and evidence;
- old formal architecture cannot coexist with a new fallback summary.

### Golden dataset

Create a dedicated goal-path dataset covering all supported domains and path structures. It includes underspecified goals, valid specific goals, generic-stage adversarial cases, fabricated-evidence cases, and the exact screenshot fallback. Model, prompt, or validator changes must pass this regression before release.

## 13. Removal and Migration

- Remove the architecture-success fallback branch from `StarterGuidePage`.
- Retire `fallbackSummaryPath` from the formal goal-understanding flow.
- Do not use `fallbackDecomposition` as an accepted architecture substitute.
- On a new goal fingerprint, prevent any previously stored architecture or summary from being presented as current.
- Existing accepted records remain readable through compatibility projection; incomplete legacy records are treated as requiring regeneration.
