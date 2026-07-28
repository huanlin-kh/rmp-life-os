# Growth Path AI Knowledge Library

Status: CBP4 Step 1

Knowledge Version: 1.0.0

## 1. Purpose

This Library is the sole declarative knowledge source for CBP4 initial growth-path generation. It defines what evidence may enter generation, what a candidate may contain, how uncertainty and auditability are represented, and what authority the module does not have.

The TypeScript Library is the machine-authoritative representation of these rules. Validation accepts unknown input, rejects unknown properties at every declared object level, and fails closed with structured errors rather than throwing. Object keys are checked with the complete own-key set and data-property descriptors; policy arrays permit only `length` plus contiguous data indexes.

It does not contain an Engine, provider call, Prompt implementation, persistence, UI behavior, or fallback business content.

## 2. Single responsibility

CBP4 has exactly one generation responsibility: `goal_analysis`.

Allowed input evidence:

- `user_goal`;
- `deadline`;
- optional `user_context`.

Allowed candidate output:

- `goal_understanding`;
- `roadmap_summary`;
- `stage_skeletons`.

The candidate must remain compatible with the frozen CBP1 `GoalAnalysisCandidate`: one normalized goal understanding, one observable success definition, domain, path type, confidence, warnings, 3–8 Stage skeletons, and 3–6 Roadmap summary nodes. Every Stage skeleton must declare both `entry_evidence` and `completion_evidence` boundaries, plus its dependencies. Missing, reordered, or substituted evidence boundaries and optional dependencies are invalid.

Evidence boundaries are an ordered canonical sequence. Other policy lists are semantic exact sets: their order is not meaningful, but missing, duplicate, unknown, non-string, or sparse entries are invalid.

## 3. Progressive generation boundary

Initial generation must not create or infer canonical positioning, Quest, Milestone, Step, Today Action, M7, Personal Evolution Runtime, or dynamic replanning output. These belong to later generation moments and are explicitly outside CBP4.

## 4. Evidence and uncertainty

- Every material claim must be traceable to supplied evidence.
- Unsupported claims are forbidden.
- Missing context becomes an explicit warning, not invented certainty.
- Confidence is bounded to `[0, 1]`.
- Confidence below `0.6` requires at least one warning.
- A candidate never asserts canonical truth. Only a legal Command accepted through the frozen Planning lifecycle may change canonical state.

## 5. Version and audit knowledge

Every attempt records:

```text
generation_id
request_id
request_fingerprint
knowledge_version
prompt_version
schema_version
model_identifier
started_at
completed_at
latency_milliseconds
raw_response
validation_result
```

These fields belong to internal generation history. None may enter a public presentation DTO.

## 6. Failure rules

`timeout`, `malformed`, `invalid`, `stale`, and `provider_failed` attempts fail closed. They cannot write canonical state, publish a canonical Event, or advance the route. The last confirmed aggregate remains active. Retry creates a new request identity and a new audit record.

## 7. Authority boundary

The only authorized orchestration path remains:

```text
PlanningCoordinator
→ candidate generation
→ CBP4 validation
→ frozen CBP1 validation
→ active fingerprint check
→ legal Command
→ atomic persistence
→ frozen CBP3 projection
```

Views cannot call a provider. The Library cannot invoke a provider. A provider response cannot write an aggregate, publish a canonical Event, or advance a route directly.

## 8. Explicit prohibitions

- positioning, Quest, Milestone, Step, Today Action, M7, Personal Evolution Runtime, or dynamic-replanning generation;
- direct aggregate writes;
- direct canonical Event publication;
- direct route advancement;
- UI-to-provider access;
- Engine logic;
- provider invocation;
- persistence.
