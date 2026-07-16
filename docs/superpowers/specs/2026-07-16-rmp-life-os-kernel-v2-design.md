# RMP Life OS Kernel v2.0 Architecture Design

Status: ARCHIVED / NON-AUTHORITATIVE
Date: 2026-07-16
Scope: Kernel architecture only
Implementation status: Not implemented; prohibited as an implementation authority

> This document is retained for architectural history only. It is not an approved technical architecture and must not be used to plan or implement Kernel work. The canonical product-semantic authority is `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`.

## 0. Document Authority and Freeze Boundary

This document defines the approved architecture candidate for RMP Life OS Kernel v2.0. It does not authorize implementation and does not modify the frozen M1-M6 modules.

Repository governance remains authoritative:

- `docs/MilestoneDashboard.md` currently allows only Closed Beta Preparation.
- Any future implementation must follow `docs/RMP-Module-Development-Standard.md`.
- Every new module must progress through Knowledge Library, Contract, Engine, Unit Test, Integration Test, Architecture Review, and Freeze.
- Kernel v2.0 extends the existing M1 Kernel. It does not replace `ConversationState`, CSE, `StateTransition`, or any M1-M6 frozen contract.

The architecture in this document may be treated as frozen only at the conceptual and contract-boundary level. No TypeScript, Swift, JSON Schema, Engine, Prompt, model, repository, or synchronization implementation is frozen by this document.

## 1. Kernel Admission Constitution

Kernel is the minimum shared life-operating substrate. It contains no page, island, user journey, visual concept, or module-specific behavior.

Every proposed Kernel entity must answer all three questions:

1. Why can it not reasonably remain inside a normal business module?
2. Is it consumed by at least three independent core systems?
3. Would deleting it break a core operating invariant or make the life loop semantically unable to run?

For question 3, “unable to run” means that the system can no longer complete or explain its required life-operating loop; it does not merely mean that a process crashes. An entity that only improves convenience, presentation, or one module's behavior must remain outside Kernel.

Additional rules:

- Every accepted Kernel entity must register at least three consumers and its deletion impact.
- Value Objects must not be promoted to Aggregate Roots merely for storage convenience.
- Kernel must not depend on Earth Online, any growth island, any page, or any concrete Agent name.
- Upper systems depend on Kernel contracts; Kernel never imports upper-system contracts.

## Part 1: Overall Architecture

### 2. Architecture Decision

Kernel v2.0 uses a dual-state architecture:

- Temporal Entity Snapshots provide fast current and historical queries.
- An immutable Event Ledger preserves every accepted change, its cause, actor, evidence, and time.
- Stateless Engines calculate proposals.
- The existing CSE remains the sole semantic commit authority.

Pure event sourcing was rejected for v2.0 because ten-year replay, migration, local-first SwiftData operation, and debugging would carry excessive first-version complexity. A versioned relational model without a complete event ledger was rejected because it would weaken causal traceability, auditability, and model-update provenance.

```mermaid
flowchart TB
    U["Upper Systems<br/>Earth Online / Growth Systems / AI Agents"]
    API["Kernel Facade<br/>Single read and command entry"]
    CSE["Existing M1 CSE<br/>Sole semantic commit authority"]

    subgraph K["RMP Life OS Kernel v2.0"]
        E["Entity Plane<br/>What exists"]
        X["Engine Plane<br/>How change is calculated"]
        L["Life Context Layer<br/>What matters now"]
        I["Infrastructure Plane<br/>Event / Time / Confidence / Version / Permission / Audit"]
    end

    LEDGER["Immutable Event Ledger"]
    SNAP["Temporal Entity Projections"]

    U --> API
    API --> X
    X -->|"Patch + Proposed Events"| CSE
    CSE -->|"validate and commit"| LEDGER
    CSE -->|"project new versions"| SNAP
    SNAP --> E
    LEDGER --> E
    E --> L
    I --> E
    I --> X
    L --> X
```

### 3. Entity, Engine, and Infrastructure Separation

| Kind | Question answered | Examples | May own life state? |
| --- | --- | --- | --- |
| Entity | What is true or recorded? | Identity, Goal, Experience, Memory | Yes |
| Engine | How should data be evaluated or changed? | Causal Engine, Feedback Engine, Model Update Engine | No |
| Infrastructure | How is change kept reliable and governed? | Event, Confidence, Time, Version, Permission, Audit | Governance records only |

`Memory` is an Entity containing durable experience-derived knowledge. `MemoryConsolidationEngine` is the capability that evaluates Experiences and proposes Memory changes.

Engines:

- do not persist state;
- do not append committed events;
- do not call one another;
- do not change `currentStep`;
- do not mutate `ConversationState`;
- return only contract-authorized patches, proposed events, evidence references, and structured explanations.

### 4. Ten-Layer Model

1. Identity
2. State
3. World
4. Meaning & Intent
5. Decision
6. Action
7. Learning
8. Life Context
9. AI Operating
10. Infrastructure

The required life flow is:

```text
Meaning
→ Goal
→ Decision
→ Action
→ Feedback
→ Reflection
→ Experience
→ Memory
→ Model Update Proposal
→ New Identity or Life State Version
```

Model Update Engines may only propose changes. Stable Identity data is never overwritten by an AI response.

## Part 2: Detailed Layer Design

### 5. Shared Temporal Entity Envelope

All Kernel entities use the same bitemporal envelope:

```ts
interface TemporalEntity<T> {
  id: EntityId
  ownerId: UserId
  entityType: KernelEntityType
  schemaVersion: string
  entityVersion: number
  data: T
  status: EntityStatus

  createdAt: Instant
  updatedAt: Instant
  effectiveFrom: Instant
  effectiveTo?: Instant
  recordedAt: Instant

  sourceRefs: SourceRef[]
  confidenceRef: ConfidenceAssessmentId
  supersedesVersionId?: EntityVersionId
}
```

- `effectiveFrom/effectiveTo` describe when a fact is valid in the user's life.
- `recordedAt` describes when the system learned the fact.
- Historical corrections create new versions and never rewrite an old event.
- Claim-level confidence may be more granular than the entity-level summary confidence.

### 6. Layer 1 — Identity

**Responsibility:** Store relatively stable aspects of who the user is.

**Aggregate Root:** `IdentityProfile`

```ts
interface IdentityProfile {
  basicIdentity: IdentityFact[]
  lifeRoles: LifeRole[]
  personalityTraits: TraitClaim[]
  coreValues: RankedValue[]
  interests: Preference[]
  stableCapabilities: CapabilityClaim[]
  longTermTendencies: TendencyClaim[]
}
```

**Engines:**

- `IdentityProjectionEngine`
- `StabilityClassificationEngine`
- `ModelUpdateEngine`

**Rules and relationships:**

- Stable does not mean immutable; it means that a higher evidence and confirmation threshold applies.
- Short-term energy, emotion, and current capability performance belong to State.
- Learning supplies evidence; Life Context reads a version-locked view; AI may propose but never directly mutate Identity.

### 7. Layer 2 — State

**Responsibility:** Describe how the user is doing now and how that condition changes over time.

**Aggregate Root:** `LifeStateSnapshot`

```ts
interface LifeStateSnapshot {
  career: DomainState
  wealth: DomainState
  health: DomainState
  relationships: DomainState
  learning: DomainState
  energy: MeasuredState
  emotion: MeasuredState
  capabilityStates: CapabilityState[]
}

interface DomainState {
  level?: number
  description: string
  indicators: IndicatorValue[]
  constraints: ConstraintRef[]
  trend: "improving" | "stable" | "declining" | "unknown"
}
```

**Engines:**

- `LifeStateProjectionEngine`
- `TrendEngine`
- `StateReconciliationEngine`

**Relationships:** Goal and Decision read State constraints; Action and Feedback provide observations; Model Update may propose a new snapshot.

### 8. Layer 3 — World

**Responsibility:** Store source-governed external facts relevant to the user's life and decisions, not a copy of the internet.

**Aggregate Root:** `WorldObservation`

```ts
interface WorldObservation {
  scope: "city" | "family" | "work" | "social" | "industry" | "market"
  subject: string
  observationType:
    | "environment"
    | "trend"
    | "technology_change"
    | "opportunity"
    | "risk"
    | "external_change"
  statement: string
  impactHypothesis?: string
  geography?: string
  validUntil?: Instant
  externalSourceRefs: ExternalSourceRef[]
}
```

**Engines:**

- `WorldIngestionEngine`
- `RelevanceEngine`
- `WorldProjectionEngine`

Opportunity and Risk are observation types, not new Aggregate Roots. External connectors are Infrastructure Adapters and cannot directly write Kernel entities.

### 9. Layer 4 — Meaning & Intent

**Responsibility:** Store why the user acts and where they intend to go.

**Aggregate Roots:** `Meaning`, `Goal`

```ts
interface Meaning {
  vision: string
  longTermDirections: Direction[]
  intrinsicMotivations: Motivation[]
  rankedValues: RankedValue[]
  lifePrinciples: Principle[]
}

interface Goal {
  meaningId: MeaningId
  parentGoalId?: GoalId
  horizon: "vision" | "10_year" | "5_year" | "3_year" | "annual" | "current"
  statement: string
  successCriteria: SuccessCriterion[]
  priority: number
  targetWindow?: TimeWindow
  roadmapRef?: ExternalEntityRef
  state: GoalState
}
```

**Engines:**

- `GoalAlignmentEngine`
- `GoalLifecycleEngine`
- `IntentInterpretationEngine`

**Rules:**

- `meaningId` is mandatory for every Goal.
- Vision in Meaning expresses purpose; a vision-horizon Goal expresses a trackable commitment.
- Stage, Quest, Milestone, and Step are generated progressively by the Planning authority, not eagerly by Kernel.
- `roadmapRef` references the existing Planning authority. Kernel does not create a duplicate Roadmap entity.
- During MVP, Goal authority remains the existing M1 representation and v2 consumes it through an adapter.

### 10. Layer 5 — Decision

**Responsibility:** Preserve a choice, its options, analysis, prediction, actual outcome, and later quality review.

**Aggregate Root:** `Decision`; `DecisionOption` is a Value Object.

```ts
interface Decision {
  goalId?: GoalId
  meaningId: MeaningId
  question: string
  contextSnapshotId: LifeContextSnapshotId
  options: DecisionOption[]
  selectedOptionId?: DecisionOptionId
  predictedImpacts: PredictedImpact[]
  actualOutcomeRefs: FeedbackId[]
  qualityAssessment?: DecisionQuality
  state: DecisionState
}

interface DecisionOption {
  id: DecisionOptionId
  label: string
  benefits: AssessmentItem[]
  costs: AssessmentItem[]
  risks: AssessmentItem[]
  opportunityCosts: AssessmentItem[]
  assumptions: Assumption[]
}
```

**Engines:**

- `DecisionAnalysisEngine`
- `PredictionEngine`
- `DecisionEvaluationEngine`
- `CausalEngine`

Decision quality is judged using information available at the decision time, not solely by whether the eventual outcome was good.

### 11. Layer 6 — Action

**Responsibility:** Store a user's smallest committed, trackable execution unit.

**Aggregate Root:** `Action`

```ts
interface Action {
  goalId: GoalId
  decisionId?: DecisionId
  roadmapRef?: ExternalEntityRef
  actionObjective: string
  expectedDuration?: Duration
  scheduledWindow?: TimeWindow
  executionStatus: "pending" | "started" | "completed" | "failed"
  startedAt?: Instant
  endedAt?: Instant
  completionEvidenceRefs: EvidenceRef[]
  failureReason?: string
  failureKind?: "execution_failure" | "blocked" | "cancelled"
}
```

**Engines:**

- `ActionLifecycleEngine`
- `ActionSettlementEngine`
- `ActionRecommendationEngine`

Timers, focus modes, competition rules, and presentation remain module concerns. During MVP, Action authority remains M6 and v2 consumes Action Session data through an adapter.

### 12. Layer 7 — Learning

**Responsibility:** Convert outcomes into explanations, reusable experience, durable memory, and controlled model updates.

**Aggregate Roots:**

```ts
interface Feedback {
  actionId?: ActionId
  decisionId?: DecisionId
  expectedOutcome?: string
  observedOutcome: string
  evidenceRefs: EvidenceRef[]
  variance?: string
}

interface Reflection {
  feedbackIds: FeedbackId[]
  interpretation: string
  contributingFactors: FactorAssessment[]
  alternativeExplanations: string[]
  lessons: string[]
}

interface Experience {
  feedbackIds: FeedbackId[]
  reflectionIds: ReflectionId[]
  situation: string
  behavior: string
  outcome: string
  significance: string
}

interface Memory {
  experienceIds: ExperienceId[]
  pattern: string
  applicability: ApplicabilityCondition[]
  futureGuidance: string
  counterEvidenceRefs: EvidenceRef[]
  maturity: "candidate" | "validated" | "retired"
}

interface ModelUpdateProposal {
  targetEntityId: EntityId
  targetPath: string
  previousValue: unknown
  proposedValue: unknown
  evidenceRefs: EvidenceRef[]
  causalLinkRefs: CausalLinkId[]
  confidenceRef: ConfidenceAssessmentId
  reviewMode: "automatic_policy" | "user_confirmation" | "expert_review"
  state:
    | "proposed"
    | "validating"
    | "awaiting_confirmation"
    | "accepted"
    | "applied"
    | "rejected"
    | "superseded"
}
```

**Engines:**

- `FeedbackEngine`
- `ReflectionEngine`
- `ExperienceSynthesisEngine`
- `MemoryConsolidationEngine`
- `ModelUpdateEngine`

One event may provide Memory evidence but normally cannot create a validated Memory by itself.

### 13. Layer 8 — Life Context

**Responsibility:** Assemble the minimum sufficient, permission-controlled, version-locked context for one request.

**Aggregate Root:** `LifeContextSnapshot`

```ts
interface LifeContextSnapshot {
  purpose: ContextPurpose
  asOf: Instant
  identityVersionRefs: EntityVersionRef[]
  stateVersionRefs: EntityVersionRef[]
  worldObservationRefs: WorldObservationId[]
  meaningRefs: MeaningId[]
  activeGoalRefs: GoalId[]
  openDecisionRefs: DecisionId[]
  recentActionRefs: ActionId[]
  recentEventRefs: EventId[]
  experienceRefs: ExperienceId[]
  memoryRefs: MemoryId[]
  resourceRefs: ResourceRef[]
  conflicts: ContextConflict[]
  omittedData: ContextOmission[]
  permissionSnapshotId: PermissionSnapshotId
  assemblyPolicyVersion: string
  fingerprint: string
}
```

**Engines:**

- `ContextAssemblyEngine`
- `ContextRelevanceEngine`
- `ContextConflictEngine`

Life Context is not the complete user database copied into a prompt. It records what was included, what was omitted, why, under which permission, and from which versions.

### 14. Layer 9 — AI Operating

**Responsibility:** Analyze, predict, route capabilities, and verify AI results without owning life facts.

**Engines:**

- `AIReasoningEngine`
- `AIPredictionEngine`
- `AIAgentRouter`
- `AIResponseVerificationEngine`

```ts
type AgentCapability =
  | "meaning_clarification"
  | "cognitive_reframing"
  | "decision_support"
  | "action_planning"
  | "reflection"
```

Kernel routes abstract capabilities. Upper modules register implementations. Kernel never routes to a page, island, or concrete visual product concept.

### 15. Layer 10 — Infrastructure

**Responsibility:** Make every change temporal, reliable, authorized, replayable, and auditable.

Infrastructure includes:

- Event Ledger
- Data Confidence System
- Version System
- Permission System
- Audit Log
- Causal Graph
- Repository contracts
- External Adapter contracts
- Transactional Outbox
- Process Manager checkpoints

```ts
interface KernelEvent<TPayload> {
  id: EventId
  eventType: string
  eventVersion: number
  ownerId: UserId
  aggregateType: KernelEntityType
  aggregateId: EntityId
  aggregateVersion: number
  payload: TPayload
  actor: ActorRef
  commandId: CommandId
  causationId?: EventId
  correlationId: CorrelationId
  occurredAt: Instant
  recordedAt: Instant
  evidenceRefs: EvidenceRef[]
  confidenceRef?: ConfidenceAssessmentId
  schemaVersion: string
}

interface ConfidenceAssessment {
  targetRef: EntityOrClaimRef
  score: number
  grade: "very_low" | "low" | "medium" | "high" | "very_high"
  dimensions: {
    sourceReliability: number
    directness: number
    freshness: number
    corroboration: number
    consistency: number
    sampleAdequacy: number
  }
  uncertaintyReasons: string[]
  conflictingClaimRefs: ClaimId[]
  calculatedAt: Instant
  policyVersion: string
}

interface Claim {
  id: ClaimId
  subjectRef: EntityOrPathRef
  predicate: string
  value: unknown
  effectiveWindow: TimeWindow
  sourceRefs: SourceRef[]
  confidenceRef: ConfidenceAssessmentId
}

interface PermissionSnapshot {
  id: PermissionSnapshotId
  ownerId: UserId
  requester: ActorRef
  purpose: ContextPurpose
  resolvedScopes: PermissionScope[]
  permittedDomains: KernelDomain[]
  maximumSensitivity: SensitivityLevel
  policyVersion: string
  createdAt: Instant
}

interface AuditRecord {
  id: AuditId
  ownerId: UserId
  actionType: string
  actor: ActorRef
  commandId?: CommandId
  eventIds: EventId[]
  contextSnapshotId?: LifeContextSnapshotId
  permissionSnapshotId?: PermissionSnapshotId
  decision: "allowed" | "rejected" | "generated" | "committed"
  reasonCodes: string[]
  evidenceRefs: EvidenceRef[]
  policyVersions: PolicyVersionRef[]
  requestedAt: Instant
  decidedAt: Instant
}

interface CausalLink {
  causeRef: EntityOrEventRef
  effectRef: EntityOrEventRef
  relation: "hypothesized" | "supported" | "challenged" | "rejected"
  lag?: DurationRange
  evidenceRefs: EvidenceRef[]
  alternativeCauseRefs: EntityOrEventRef[]
  confidenceRef: ConfidenceAssessmentId
}
```

Self-report confidence such as `0.5` and behavioral confidence such as `0.9` are configurable policy priors, not hard-coded Engine constants.

### 16. Kernel Entity Admission Audit

| Root entity | Why it is not module data | Core consumers | Deletion consequence |
| --- | --- | --- | --- |
| IdentityProfile | Shared stable user model | State, Goal, Context, AI, Learning | Long-term user understanding becomes impossible |
| LifeStateSnapshot | Cross-domain current-state truth | Goal, Decision, Action, Context, AI | The system cannot determine where the user currently is |
| WorldObservation | Shared governed external fact | Goal, Decision, Context, Prediction | Decisions lose traceable world evidence |
| Meaning | Common value and purpose root | Goal, Decision, Context, AI | Goals lose their reason and alignment invariant |
| Goal | Shared direction and ownership root | Decision, Action, Learning, Context | The life loop loses direction |
| Decision | Choice-prediction-outcome record | Goal, Action, Feedback, Learning | The system cannot learn decision quality |
| Action | Bridge from intent to reality | Goal, Feedback, State, Learning | The execution loop cannot operate |
| Feedback | Expected-versus-observed result | Action, Decision, Experience, State | The system cannot sense outcomes |
| Reflection | Auditable interpretation layer | Experience, Memory, Causal, AI | Learning causes cannot be inspected or challenged |
| Experience | Reusable factual learning unit | Memory, Identity, State, Context | History cannot become growth evidence |
| Memory | Durable pattern and guidance | Decision, Action, Context, AI | AI cannot learn the user over time |
| ModelUpdateProposal | Safe boundary from learning to mutation | Identity, State, Learning, Audit | The learned model cannot evolve safely |
| LifeContextSnapshot | Request-scoped fact boundary | Reasoning, Prediction, Router, Audit | AI degrades to context-free chat |
| KernelEvent | Immutable record of change | Projection, Version, Audit, Causal | Change cannot be replayed or explained |
| ConfidenceAssessment | Reliability of facts and inference | State, Decision, Context, AI | Self-report and evidence cannot be distinguished |
| CausalLink | Shared causal hypothesis representation | State, Decision, Learning, Prediction | The system cannot accumulate causal understanding |

Permission, Audit, and Version records are Infrastructure governance records rather than life-domain entities.

## Part 3: ER Relationship Design

### 17. ER Diagram

```mermaid
erDiagram
    USER ||--|| IDENTITY_PROFILE : owns
    USER ||--o{ LIFE_STATE_SNAPSHOT : has_versions
    USER ||--o{ WORLD_OBSERVATION : observes
    USER ||--o{ MEANING : defines
    USER ||--o{ GOAL : pursues

    MEANING ||--o{ GOAL : grounds
    GOAL ||--o{ GOAL : decomposes_into
    GOAL ||--o{ DECISION : frames
    GOAL ||--o{ ACTION : owns

    DECISION ||--|{ DECISION_OPTION : contains
    DECISION ||--o| DECISION_OPTION : selects
    DECISION ||--o{ ACTION : authorizes

    ACTION ||--o{ FEEDBACK : produces
    DECISION ||--o{ FEEDBACK : receives_outcome
    FEEDBACK }o--o{ REFLECTION : interpreted_by
    FEEDBACK }o--o{ EXPERIENCE : contributes_to
    REFLECTION }o--o{ EXPERIENCE : explains
    EXPERIENCE }o--o{ MEMORY : consolidated_into
    EXPERIENCE ||--o{ MODEL_UPDATE_PROPOSAL : supports
    MEMORY ||--o{ MODEL_UPDATE_PROPOSAL : supports
    MODEL_UPDATE_PROPOSAL }o--|| IDENTITY_PROFILE : may_update
    MODEL_UPDATE_PROPOSAL }o--|| LIFE_STATE_SNAPSHOT : may_update

    LIFE_CONTEXT_SNAPSHOT }o--o{ GOAL : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ DECISION : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ ACTION : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ EXPERIENCE : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ MEMORY : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ WORLD_OBSERVATION : references

    KERNEL_EVENT }o--|| USER : belongs_to
    KERNEL_EVENT }o--o| CONFIDENCE_ASSESSMENT : evaluated_by
    CAUSAL_LINK }o--o{ KERNEL_EVENT : connects
```

### 18. Aggregate Boundaries

| Aggregate Root | Internal Value Objects | External references |
| --- | --- | --- |
| IdentityProfile | Trait, Value, Preference, StableCapability | Evidence, Confidence |
| LifeStateSnapshot | DomainState, Indicator, CapabilityState | Constraint, Evidence, Confidence |
| Meaning | Direction, Motivation, Principle | Identity |
| Goal | SuccessCriterion, TimeWindow | Meaning, Parent Goal, Roadmap |
| Decision | DecisionOption, Prediction, Assumption | Goal, Context, Feedback |
| Action | Schedule, Completion Evidence | Goal, Decision, Roadmap |
| Feedback | Expected/Observed Outcome, Variance | Action, Decision, Evidence |
| Reflection | Factor, Alternative Explanation, Lesson | Feedback |
| Experience | Situation, Behavior, Outcome, Significance | Feedback, Reflection |
| Memory | Pattern, Applicability, Guidance | Experience, Counter-evidence |
| LifeContextSnapshot | Omission and policy metadata | Version-locked Kernel references |

Cross-aggregate references use stable IDs. Mutable objects are never embedded across aggregate boundaries.

### 19. Core Data Flow

```mermaid
flowchart LR
    M["Meaning<br/>Why"]
    G["Goal<br/>Where"]
    D["Decision<br/>Which choice"]
    A["Action<br/>What now"]
    F["Feedback<br/>What happened"]
    R["Reflection<br/>Why it happened"]
    E["Experience<br/>What was learned"]
    MEM["Memory<br/>What remains useful"]
    MU["Model Update Proposal"]
    IS["New Identity / State Version"]

    M --> G --> D --> A --> F --> R --> E --> MEM --> MU --> IS
    IS -.->|"next Life Context"| D
```

Required traceability:

- Goal traces to Meaning.
- Action traces to Goal and, when applicable, Decision.
- Experience traces to Feedback or explicit external-event evidence.
- Memory traces to one or more Experiences.
- Identity and State updates trace to an accepted Model Update Proposal.
- Every commit has Event, Version, Time, Reason, Actor, and evidence metadata.

### 20. Causal Flow

Example hypothesis:

```text
Sleep decline
→ Energy decline
→ Action completion decline
→ Goal delay
```

The system stores this first as a hypothesis, not a fact. `CausalLink` must preserve evidence, counter-evidence, alternative explanations, expected lag, relation state, and confidence. AI output must distinguish observed fact, correlation, causal hypothesis, and supported causal relationship.

### 21. Self-Report and Behavior Conflict

For “I am strong at execution” versus a 90-day completion rate of 30%:

1. Store two independent Claims with their sources and effective windows.
2. Evaluate source reliability, freshness, directness, repetition, and corroboration.
3. Keep the conflict visible rather than deleting the weaker claim.
4. Propose a dynamic Capability State such as “current execution consistency is low.”
5. Accumulate cross-time and cross-context evidence.
6. Only then propose a stable Identity Capability change.

One behavior cannot redefine personality, and self-narrative cannot indefinitely override behavioral evidence.

## Part 4: State Machines

### 22. Goal State Machine

The v2 Goal lifecycle preserves the frozen M1 states:

```ts
type GoalState = "active" | "paused" | "completed" | "abandoned"
```

```mermaid
stateDiagram-v2
    [*] --> active: GoalCreated
    active --> paused: GoalPaused
    paused --> active: GoalResumed
    active --> completed: GoalCompleted
    active --> abandoned: GoalAbandoned
    paused --> abandoned: GoalAbandoned
    completed --> [*]
    abandoned --> [*]
```

- Goal candidates are not persisted Goals before confirmation.
- Completion requires success-criterion evidence.
- `completed` and `abandoned` are terminal; renewed pursuit creates a linked new Goal.
- Goal Switch continues through the existing `switchPending` mechanism.

### 23. Decision State Machine

```ts
type DecisionState =
  | "framing"
  | "analyzing"
  | "awaiting_choice"
  | "committed"
  | "observing"
  | "reviewed"
  | "cancelled"
```

```mermaid
stateDiagram-v2
    [*] --> framing: DecisionOpened
    framing --> analyzing: FrameConfirmed
    analyzing --> awaiting_choice: AnalysisCompleted
    awaiting_choice --> analyzing: AnalysisReopened
    awaiting_choice --> committed: OptionSelected
    committed --> observing: DecisionActivated
    observing --> reviewed: OutcomeReviewed
    framing --> cancelled: DecisionCancelled
    analyzing --> cancelled: DecisionCancelled
    awaiting_choice --> cancelled: DecisionCancelled
    reviewed --> [*]
    cancelled --> [*]
```

Analysis requires options, benefits, costs, risks, opportunity costs, and assumptions. A committed Decision is never rewritten; correction creates a new version.

### 24. Action State Machine

```ts
type ActionState = "pending" | "started" | "completed" | "failed"
```

```mermaid
stateDiagram-v2
    [*] --> pending: ActionCreated
    pending --> started: ActionStarted
    started --> completed: ActionCompleted
    started --> failed: ActionFailed
    failed --> pending: ActionRetried
    completed --> [*]
```

M6 compatibility mapping:

| M6 Action Session | v2 Action |
| --- | --- |
| idle / ready | pending |
| running / paused | started |
| completed | completed |
| failed / cancelled | failed, with a preserved `failureKind` |

Direct `pending → completed`, completion without evidence, and attempt reuse after retry are forbidden.

### 25. Experience State Machine

```ts
type ExperienceState = "captured" | "reflected" | "consolidated" | "applied" | "retired"
```

```mermaid
stateDiagram-v2
    [*] --> captured: ExperienceCaptured
    captured --> reflected: ReflectionAttached
    reflected --> consolidated: MemoryConsolidated
    consolidated --> applied: LearningApplied
    consolidated --> reflected: NewEvidenceRequiresReview
    applied --> reflected: OutcomeChallengesLearning
    reflected --> retired: ExperienceInvalidated
    consolidated --> retired: ExperienceSuperseded
    applied --> retired: ExperienceSuperseded
    retired --> [*]
```

Retirement preserves history. New evidence may challenge a consolidated or applied interpretation without erasing the old version.

### 26. Model Update Governance State Machine

```mermaid
stateDiagram-v2
    [*] --> proposed: ModelUpdateProposed
    proposed --> validating: ValidationStarted
    validating --> awaiting_confirmation: StableOrHighRiskTarget
    validating --> accepted: LowRiskAutomaticPolicy
    awaiting_confirmation --> accepted: UserConfirmed
    awaiting_confirmation --> rejected: UserRejected
    validating --> rejected: ValidationFailed
    proposed --> superseded: BetterProposalCreated
    awaiting_confirmation --> superseded: BetterProposalCreated
    accepted --> applied: CSECommitted
    accepted --> rejected: CommitConflict
    applied --> [*]
    rejected --> [*]
    superseded --> [*]
```

Only low-risk, reversible, dynamic State updates may use automatic policy. Core values, principles, personality, stable capability, long-term tendency, and long-term direction require confirmation by default.

### 27. Unified Transition Commit

```text
Command
→ Contract Validation
→ Permission Check
→ Expected Version Check
→ Engine Proposal
→ Transition Validation
→ CSE Atomic Commit
→ Domain Event
→ New Entity Version
→ Audit Record
```

An illegal transition changes no Entity, produces a structured rejection and Audit Event, and preserves the attempted Command and target state.

## Part 5: Event Flow

### 28. Event Categories

| Category | Purpose | Examples |
| --- | --- | --- |
| Domain Event | A life fact has been accepted | `ActionCompleted`, `GoalPaused` |
| Integration Event | An upper module should refresh its projection | `GrowthProjectionRefreshRequested` |
| Audit Event | A request, rejection, permission, or AI decision occurred | `TransitionRejected`, `AIAdviceGenerated` |

Domain Event names are past tense. Events are facts, never commands.

### 29. Process Manager

Events do not cause Engines to call one another. A stateless, policy-driven Kernel Process Manager converts committed events into the next Command while preserving correlation, causation, idempotency, retry, and checkpoint metadata.

```mermaid
flowchart LR
    EV["Committed Event"]
    PM["Kernel Process Manager"]
    CMD["Next Command"]
    ENG["Authorized Engine"]
    PROP["Patch + Proposed Event"]
    CSE["CSE Commit"]
    EV --> PM --> CMD --> ENG --> PROP --> CSE --> EV
```

The Process Manager performs no domain calculation and does not mutate an Entity.

### 30. Fifteen-Minute Focus Completion

```text
ActionCompleted
→ FeedbackRecorded
→ ExperienceCaptured
→ MemoryEvidenceAppended
→ LifeStateUpdated
→ GrowthProjectionRefreshRequested
```

```mermaid
sequenceDiagram
    participant Module as Execution Module
    participant KF as Kernel Facade
    participant AE as Action Settlement Engine
    participant CSE
    participant EL as Event Ledger
    participant PM as Process Manager
    participant FE as Feedback Engine
    participant LE as Learning Engines
    participant SE as State Engine
    participant OUT as Integration Outbox

    Module->>KF: CompleteAction(actionId, evidence, expectedVersion)
    KF->>AE: validate evidence and outcome
    AE-->>CSE: Action Patch + ActionCompleted
    CSE->>EL: commit ActionCompleted
    CSE-->>Module: Commit Receipt
    EL-->>PM: ActionCompleted
    PM->>FE: GenerateFeedback
    FE-->>CSE: Feedback + FeedbackRecorded
    CSE->>EL: commit FeedbackRecorded
    EL-->>PM: FeedbackRecorded
    PM->>LE: CaptureExperience
    LE-->>CSE: Experience + ExperienceCaptured
    CSE->>EL: commit ExperienceCaptured
    EL-->>PM: ExperienceCaptured
    PM->>SE: RecalculateRelevantState
    SE-->>CSE: LifeState Patch + LifeStateUpdated
    CSE->>EL: commit LifeStateUpdated
    EL-->>PM: ExperienceCaptured
    PM->>LE: EvaluateMemoryEvidence
    LE-->>CSE: Memory evidence patch
    CSE->>EL: commit MemoryEvidenceAppended
    CSE->>OUT: GrowthProjectionRefreshRequested
```

`GrowthUpdated` is not a Kernel life event because growth presentation belongs to upper systems. Kernel records the underlying Experience, Memory evidence, and State change, then emits an Integration Event.

### 31. Failure, Atomicity, and Idempotency

- Evidence failure leaves Action in `started` and records a rejected Command.
- Downstream Feedback failure never rolls back an accepted `ActionCompleted` fact.
- Failed process steps remain pending for idempotent retry and eventually enter a governed dead-letter state.
- A CSE commit atomically writes the Entity Version, Domain Event, Audit Record, Outbox Message, and Process checkpoint.
- The same idempotency key produces at most one domain change.
- Aggregate versions are strictly ordered; cross-aggregate flow uses `correlationId` rather than assuming a global order.
- Stale commands fail with `CONCURRENT_MODIFICATION` and never silently overwrite state.

```ts
interface KernelCommand {
  commandId: CommandId
  idempotencyKey: string
  ownerId: UserId
  targetId: EntityId
  expectedEntityVersion: number
  requestedAt: Instant
  actor: ActorRef
  payload: unknown
}
```

### 32. Event Evolution

- Event Ledger entries are append-only.
- `eventType + eventVersion` identifies a schema.
- Upcasters translate old events into current in-memory representations.
- Breaking semantic changes create a new event type.
- Sensitive payloads are stored by protected reference; encrypted erasure may remove content without breaking ledger topology.

## Part 6: AI Invocation Flow

### 33. Context Assembly Request

```ts
interface ContextAssemblyRequest {
  ownerId: UserId
  purpose: ContextPurpose
  inputFingerprint: string
  asOf: Instant
  validTimeWindow?: TimeWindow
  recentEventWindow?: Duration
  requestedDomains: KernelDomain[]
  maximumSensitivity: SensitivityLevel
  tokenBudget: number
  requester: ActorRef
}
```

Assembly order:

1. Classify the request purpose.
2. Freeze a Permission Snapshot.
3. Read versions valid at `asOf`.
4. Select relevant Goal, Decision, Action, Event, Experience, Memory, and World observations.
5. Evaluate confidence, freshness, conflict, and missing data.
6. Apply purpose limitation, sensitivity, and token budget.
7. Record omitted data and reasons.
8. Produce `LifeContextSnapshot` and fingerprint.

### 34. Example: “I Do Not Know What to Do About My Future”

The assembled context may contain:

- current Goal: validate an entrepreneurial direction;
- current phase: product development;
- recent State: declining execution and energy;
- historical Memory: uncertainty often produces over-planning;
- recent events: planning frequency rose while completion fell;
- current resources and constraints;
- a visible conflict between self-report and behavior;
- omitted unrelated sensitive domains.

The AI must not infer this from chat history alone.

### 35. Full AI Flow

```mermaid
sequenceDiagram
    participant User
    participant Input as Input Gateway
    participant Context as Context Assembly Engine
    participant Router as AI Agent Router
    participant Reason as AI Reasoning Engine
    participant Predict as AI Prediction Engine
    participant Agent as Capability Agent
    participant Verify as Response Verification
    participant Audit as Audit Log
    participant CSE

    User->>Input: I do not know what to do about my future
    Input->>Context: Assemble(direction_support)
    Context-->>Input: LifeContextSnapshot + fingerprint
    Input->>Router: input + context metadata
    Router-->>Input: Route Plan
    par reason analysis
        Input->>Reason: structured context
        Reason-->>Input: hypotheses + evidence + uncertainty
    and scenario analysis
        Input->>Predict: goals + state + causal links
        Predict-->>Input: scenarios + assumptions
    end
    Input->>Agent: capability request
    Agent-->>Input: structured advice
    Input->>Verify: schema + policy + fingerprints + references
    Verify->>Audit: model, prompt, latency, validation, rationale
    alt valid
        Verify-->>User: advice + evidence + uncertainty
    else invalid
        Verify-->>User: governed fallback
    end
    opt user accepts a change
        User->>CSE: explicit Command
        CSE-->>User: Commit Receipt
    end
```

### 36. Router Contract

```ts
interface AgentRoutePlan {
  contextSnapshotId: LifeContextSnapshotId
  primaryCapability: AgentCapability
  supportingCapabilities: AgentCapability[]
  reasonCodes: RouteReasonCode[]
  requiredData: KernelDomain[]
  riskLevel: "low" | "medium" | "high"
  humanConfirmationRequired: boolean
  routePolicyVersion: string
}
```

For the example request, the route may prioritize `meaning_clarification` and support it with `cognitive_reframing` and `decision_support`. Concrete Agent or island mappings belong above Kernel.

### 37. Reasoning and Prediction Contracts

```ts
interface ReasoningResult {
  contextSnapshotId: LifeContextSnapshotId
  observedFacts: EvidenceBackedClaim[]
  hypotheses: ReasoningHypothesis[]
  conflicts: ContextConflict[]
  missingInformation: MissingInformation[]
  recommendations: Recommendation[]
  confidenceRef: ConfidenceAssessmentId
}

interface PredictionResult {
  contextSnapshotId: LifeContextSnapshotId
  baselineScenario: Scenario
  alternativeScenarios: Scenario[]
  assumptions: Assumption[]
  causalLinkRefs: CausalLinkId[]
  horizon: TimeWindow
  uncertaintyRange: UncertaintyRange
  invalidationSignals: Signal[]
  confidenceRef: ConfidenceAssessmentId
}
```

Reasoning output separates observed facts, hypotheses, conflicts, missing information, and recommendations. Prediction output contains baseline and alternative scenarios, assumptions, causal references, horizon, uncertainty range, invalidation signals, and confidence.

Predictions are conditional scenarios, not prophecies. Low-confidence inference must not be phrased as certainty.

### 38. AI Verification and Audit

Every AI response passes:

```text
Schema Validation
→ Request Fingerprint Match
→ Context Fingerprint Match
→ Permission Recheck
→ Entity Version Freshness
→ Evidence Reference Validation
→ Confidence Language Check
→ Business Rule Validation
→ Safety Policy
```

```ts
interface AIGenerationRecord {
  requestId: string
  contextSnapshotId: LifeContextSnapshotId
  contextFingerprint: string
  inputFingerprint: string
  agentCapability: AgentCapability
  modelProvider: string
  modelId: string
  modelVersion?: string
  promptId: string
  promptVersion: string
  routePolicyVersion: string
  startedAt: Instant
  completedAt: Instant
  latencyMs: number
  rawResultRef: EncryptedBlobRef
  parsedResultRef?: ArtifactRef
  validationResult: ValidationResult
  confidenceRef?: ConfidenceAssessmentId
}
```

Audit stores structured rationale, evidence references, assumptions, omissions, policy decisions, and validation results. It does not persist a model's hidden chain of thought.

## Part 7: Infrastructure Governance and MVP

### 39. Data Confidence Policy

Confidence applies to individual Claims as well as entity summaries. Dimensions are source reliability, directness, freshness, corroboration, consistency, and sample adequacy.

Illustrative source priors may begin with self-report `0.50`, behavior `0.90`, sensor `0.90`, verified external evidence `0.85`, human observation `0.65`, and AI inference `0.35`. These values are policy candidates only. Final scores must account for freshness, context, sample quality, and conflicting evidence.

Conflicting Claims coexist. The system must not simply keep the highest score and erase the rest.

### 40. Permission System

Permission checks:

```text
Actor
× Data domain
× Purpose
× Operation
× Time range
× Sensitivity
```

```ts
interface PermissionGrant {
  id: PermissionGrantId
  ownerId: UserId
  grantee: ActorRef
  scopes: PermissionScope[]
  purposes: ContextPurpose[]
  allowedOperations: Array<"read" | "propose" | "execute">
  validFrom: Instant
  validUntil?: Instant
  maximumSensitivity: SensitivityLevel
  domainRestrictions: KernelDomain[]
  revocable: boolean
  policyVersion: string
}
```

Health, wealth, and intimate relationships default to sensitive or higher. Permission to read one domain for one purpose does not imply permission for another purpose.

### 41. Version System

Kernel manages:

- Entity Version
- Schema Version
- Event Version
- Policy Version
- Prompt and Model Version

Every AI result locks the exact Entity Version Set, Context Assembly Policy, Confidence Policy, Permission Snapshot, Route Policy, Prompt Version, and Model ID used at generation time.

### 42. Audit and Privacy

Audit answers who acted, what data versions were read, what permission applied, what rule allowed or rejected the action, what evidence supported it, what AI configuration ran, whether validation passed, and whether state actually changed.

Long-term storage is divided into:

1. structured facts and references;
2. separately encrypted sensitive text, attachments, and raw model output;
3. minimum-sufficient derived summaries.

When source content is revoked, derived Memories, Context snapshots, and AI inferences are marked `source_revoked` and scheduled for reevaluation. Cryptographic erasure may remove protected payloads while a non-sensitive tombstone preserves ledger topology.

### 43. External Data

External sources enter through Adapter → Staging → Schema/Source/Permission Validation → CSE Commit → `WorldObservation`. Adapters transform protocols only and cannot make life judgments or directly write Kernel entities.

### 44. MVP Scope

The MVP proves one thin but complete loop:

```text
Meaning
→ Goal
→ Decision
→ Existing M6 Action
→ Feedback
→ Experience
→ Memory Candidate
→ Model Update Proposal
→ New Life State Version
→ Readable Life Context
```

**Implement in the first version:**

- temporal envelope, IDs, versions, Event Ledger, Command contract;
- CSE Commit Adapter, idempotency, optimistic concurrency, Outbox, Audit;
- Repository protocols;
- Identity, State, Meaning, Decision, Feedback, Reflection, Experience, Memory, Model Update Proposal, Context, Confidence, and Causal Link contracts;
- user-entered or trusted-import World Observations;
- read-only Goal and Action compatibility adapters;
- minimum Confidence, Reconciliation, Decision Lifecycle, Feedback, Experience, Memory, Model Update, Context Assembly, and Causal hypothesis Engines;
- owner-domain-purpose-operation permission checks;
- AI request/response contracts, schema and fingerprint verification, and generation audit;
- no mandatory real LLM integration.

**Defer:**

- automated external-world ingestion;
- advanced causal discovery;
- long-horizon multi-scenario prediction;
- dynamic multi-Agent routing implementations;
- automatic stable-Identity updates;
- cross-user relationship graphs;
- remote synchronization;
- population or federated models;
- automatic Memory rewriting;
- full historical replay optimization;
- advanced cross-device key recovery.

### 45. MDS Implementation Decomposition

Kernel v2.0 must not be implemented as one giant module. Proposed order:

1. **K2 Foundation** — Time, Event, Version, Confidence, Permission, Audit, Repository contracts.
2. **K2 Life Model** — Identity, State, World, Meaning, Goal/Action compatibility adapters.
3. **K2 Learning Loop** — Decision, Feedback, Reflection, Experience, Memory, Model Update, Causal Link.
4. **K2 Life Context** — Assembly, relevance, conflict, permissions, fingerprint.
5. **K2 AI Operating** — Reasoning, Prediction, Router, Verification, generation audit.

Each module independently follows MDS from Knowledge Library through Freeze. A downstream module consumes only frozen upstream contracts.

### 46. M1-M6 Compatibility

- Do not modify existing `ConversationState`, `Goal`, `RMPStep`, or Action Loop types.
- Compatibility Adapters project v1 data into read-only v2 temporal references.
- v2 never writes back by overwriting v1 fields.
- A new Kernel Facade is the only public v2 command entry.
- The CSE Commit Adapter invokes existing transition semantics and coordinates repository persistence without changing M1's semantic authority.
- Any implementation need to modify frozen scope stops work and invokes the Exception Rule.

### 47. MVP Acceptance Scenarios

1. One failure updates dynamic execution State but not stable Identity capability.
2. Self-report and 90-day behavioral evidence coexist with separate confidence.
3. The system answers both valid-time and recorded-time historical queries.
4. A 15-minute focus completion is traceable through Feedback, Experience, Memory evidence, and State.
5. Stable Identity updates wait for confirmation; low-risk dynamic State follows policy.
6. “I do not know what to do about my future” reads the correct versions, permissions, and historical patterns.
7. An Agent without relationship-domain permission cannot assemble relationship history.
8. A stale Command is rejected without overwriting a newer version.
9. Duplicate submission does not create a second life change.
10. AI schema or fingerprint mismatch cannot produce a commit.
11. Late-arriving evidence creates a new version without rewriting old events.
12. Revoked sources mark derived Memory and inference for reevaluation.

### 48. Architecture Invariants

```text
Kernel does not depend on any upper module.
Entity stores what exists.
Engine calculates how change may occur.
Engine does not persist state or call another Engine.
CSE remains the sole semantic commit authority.
Every change has Event, Version, Time, Actor, Reason, and evidence.
Every material Claim can reference Confidence.
Every AI read passes through Life Context and Permission.
Every AI write is only a Proposal until legally committed.
Every stable model update is traceable, rejectable, and reversible by version.
```

### 49. Freeze Decision

This document freezes the approved architecture candidate for:

- ten-layer boundaries;
- Entity, Engine, and Infrastructure separation;
- Kernel admission gate;
- core life data flow;
- aggregate relationships;
- state machine semantics;
- Event, Time, Confidence, Permission, Version, and Audit principles;
- M1-M6 compatibility direction;
- MVP scope and implementation decomposition.

It does not freeze implementation. Formal implementation Freeze requires the Dashboard to permit the work and every MDS gate to pass.
