# RMP Planning AI Pipeline

Status: DESIGN APPROVED

## 1. Boundary

The MVP may use one model endpoint with multiple versioned responsibilities. Logical separation is mandatory even when the provider is shared. Each responsibility has its own input contract, output schema, prompt version, validator, and audit record.

AI adapters do not persist domain state. They return candidate data to `PlanningCoordinator`.

## 2. Pipeline and Timing

```text
Goal submitted
→ Goal Normalizer
→ Goal Router
→ Path Architect
→ Path Compressor
→ Output Validator
→ user confirms Roadmap

User starts positioning
→ Positioning Question Generator
→ Starting Position Resolver
→ user confirms position

Position resolved
→ Current Quest Generator

Quest entered
→ Milestone Generator

Milestone opened
→ Step Generator
```

Dynamic replanning is disabled until Phase 7.

## 3. Responsibilities

### Goal Normalizer

Input: goal, deadline, optional context.

Output: original goal, normalized goal, success definition, missing information, and confidence.

### Goal Router

Output: domain, subdomain, goal type, path type, confidence, and classification reason. This output is internal.

Path type is a closed enum: `linear`, `parallel`, `iterative`, `exploratory`, `maintenance`, or `hybrid`.

### Path Architect

Creates three to eight Stages with entry evidence, completion evidence, dependencies, tracks, and loop rules. It does not create tasks, Quests, Milestones, or Steps.

### Path Compressor

Creates three to six user-facing summary nodes. Every node references source Stage IDs. It may merge presentation nodes but may not modify the authoritative Stage skeleton.

### Positioning Question Generator

Creates three to eight Stage options with evidence-based descriptions and optional follow-up rules. It must provide a `none_of_these` path and must not ask for vague percentages.

### Starting Position Resolver

Returns completed Stage IDs, exactly one current Stage ID, upcoming Stage IDs, confidence, and whether one to three follow-up questions are needed.

### Current Quest Generator

Returns exactly one Quest for the current Stage. Any future-Quest array or roadmap payload is invalid.

### Milestone Generator

Returns three to six outcomes for the current Quest. Each outcome has observable completion evidence and dependency references. Task-like output is rejected.

### Step Generator

Returns executable Steps for one Milestone. Each Step has an instruction, completion criterion, estimated minutes, order, and recommended state.

### Output Validator

Checks cross-domain drift, missing stages, inconsistent granularity, task-as-stage, step-as-milestone, unverifiable criteria, duplicates, invalid references, and conflicts with completed evidence.

### Dynamic Replanner

Phase 7 only. It proposes a new version after user correction, changed constraints, skipped work, repeated failure, or deadline change. It never activates or overwrites a version without explicit confirmation.

## 4. Structured Output Rules

- Every responsibility returns JSON matching its declared JSON Schema.
- JSON parsing, schema validation, reference validation, and business-rule validation run before persistence.
- An invalid structured response may be retried once with a concise validation error.
- A second invalid response produces a retryable failure and no domain write.
- Low-confidence output must include warnings or request more information.
- Raw model output is never shown directly to the user.

## 5. Generation Audit

Every call creates an `AIGeneration` record containing generation and Goal IDs, responsibility, schema version, request fingerprint, prompt version, model, provider request ID when available, timestamps, latency, retry count, terminal status, protected raw response, parsed candidate, validation results, and the accepted entity version when applicable.

Stale requests remain in audit history but cannot update the active aggregate.

## 6. Error and Concurrency Policy

- Network failure, timeout, malformed JSON, schema failure, and business-rule failure are distinct errors.
- Request IDs and fingerprints are checked immediately before commit.
- Cancelling or replacing a Goal marks in-flight generations cancelled or stale.
- UI retry creates a new generation record and does not mutate the failed record.
- AI success does not advance product state until the coordinator accepts a legal patch.

## 7. User Visibility

The user sees normalized goal, success definition, summary path, positioning choices, resolved position, current Quest, Milestones, Steps, and material warnings.

The user does not see router internals, full Stage graph data, prompt text, raw model output, validator internals, token data, or model/provider details.

## 8. Initial Automated Cases

The first AI integration suite contains at least twenty cases covering all six path types, abstract and multi-goal input, unverifiable goals, impossible deadlines, duplicate IDs, dangling dependencies, cycles, low confidence without warnings, cross-domain drift, invalid summary references, future Quest leakage, task-like Milestones, and stale output after Goal change.
