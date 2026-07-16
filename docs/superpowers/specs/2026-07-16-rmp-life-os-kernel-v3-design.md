# RMP Life OS Kernel v3 Architecture Design

Status: ARCHIVED / NON-AUTHORITATIVE
Date: 2026-07-16
Scope: Kernel architecture only
Implementation status: Not implemented and not formally frozen
Supersedes: None; historical draft only

> This document is retained for architectural history only. It is not an approved technical architecture and must not be used to plan or implement Kernel work. The canonical product-semantic authority is `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`.

## 0. Authority and Boundary

Kernel v3 is a compatible evolution of the frozen M1 Kernel. It does not replace `ConversationState`, CSE, `StateTransition`, or M1-M6 contracts.

This document defines architecture and contract boundaries only. It does not authorize implementation. Future work must first be opened by `docs/MilestoneDashboard.md`, then follow MDS in order:

```text
Knowledge Library
→ Contract
→ Engine
→ Unit Test
→ Integration Test
→ Architecture Review
→ Freeze
```

Kernel contains no UI, page, island, gameplay, concrete business feature, Prompt, persistence implementation, or remote synchronization design.

## 1. Kernel Constitution

### 1.1 Entity Admission Gate

Every proposed Kernel root entity must answer all three questions:

1. Why can it not remain ordinary business-module data?
2. Is it consumed by at least three independent core systems?
3. Would deleting it break a core life-operating invariant?

For question 3, “unable to run” means the system can no longer complete or explain its required life loop, not merely that a process crashes.

Examples:

- Goal qualifies because Earth Online, planning, execution, learning, and AI all depend on it.
- A competitive execution mode does not qualify because it is module gameplay.
- Coins do not qualify because deleting them does not break the life loop.
- Habit, Emotion, Health, or Skill Tree must not enter Kernel as independent roots merely because they are useful product concepts. Their facts belong in existing Identity, State, Action, Experience, or module domains unless they independently pass all three questions.

Every admitted root must register its consumers and deletion consequence. Value Objects, projections, and module records must not be promoted to roots for storage convenience.

### 1.2 Entity, Engine, Projection, and Infrastructure

| Kind | Responsibility | Examples | Owns canonical life facts? |
| --- | --- | --- | --- |
| Entity | Describes what exists or happened | Identity, Goal, Experience | Yes |
| Engine | Calculates how data may change | Causal, Feedback, Model Update | No |
| Projection | Rebuildable purpose-specific view | Resource Availability | No |
| Infrastructure | Governs commit, history, trust, and access | Event Ledger, Version, Permission, Audit | Governance facts only |

`Memory` is an Entity. `MemoryConsolidationEngine` is the capability that proposes changes to it.

Engines are stateless calculators. They cannot persist, call one another, mutate `ConversationState`, modify `currentStep`, append committed events, or bypass CSE.

### 1.3 Unique State Authority

```mermaid
flowchart TB
    U["Upper Systems"]
    KF["Kernel Facade<br/>single command and query entry"]
    EN["Stateless Engines"]
    CSE["Existing M1 CSE<br/>sole semantic commit authority"]
    EL["Immutable Event Ledger"]
    EP["Temporal Entity Projections"]
    LC["Life Context"]

    U --> KF --> EN
    EN -->|"Patch + Proposed Events"| CSE
    CSE -->|"atomic append"| EL
    CSE -->|"new versions"| EP
    EL --> EP --> LC
    LC --> EN
```

Kernel v3 uses temporal snapshots plus an immutable event ledger. Snapshots answer current and historical queries quickly; events preserve how and why every accepted change occurred.

## Part 1: Overall Ten-Layer Architecture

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

Two first-class flows share the same learning loop.

Self-directed flow:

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
→ Identity / Life State
```

World-driven flow:

```text
World Change
→ Relevance Evaluation
→ Decision
→ Action
→ Feedback
→ Reflection
→ Experience
→ Memory
→ Self Model Update
```

World and Meaning converge at Decision. Updated Identity and Life State enter the next Life Context, so the following decision uses a better model.

## Part 2: Detailed Layer Design

### 2.1 Shared Bitemporal Envelope

All canonical entities use:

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

- Effective time records when something was true in life.
- Recorded time records when the system learned it.
- Corrections create new versions; they never rewrite old events.
- Material fields may reference claim-level confidence assessments.

### 2.2 Layer 1 — Identity

**Responsibility:** Relatively stable answers to “who am I?”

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

Engines: `IdentityProjectionEngine`, `StabilityClassificationEngine`, `ModelUpdateEngine`.

Current performance, energy, and emotion belong to Life State. Stable does not mean immutable; it means higher evidence and confirmation thresholds.

### 2.3 Layer 2 — State

**Responsibility:** Time-varying answers to “how am I now?”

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

Engines: `LifeStateProjectionEngine`, `TrendEngine`, `StateReconciliationEngine`, `LifeStateTransitionEngine`.

Life State cannot jump from one score to another without evidence, confidence, transition policy, and an accepted proposal.

### 2.4 Layer 3 — World

**Responsibility:** Source-governed external facts relevant to the user's life.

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

Engines: `WorldIngestionEngine`, `RelevanceEngine`, `WorldProjectionEngine`.

Opportunity and Risk are observation types, not root entities. External adapters write to staging and cannot directly commit World facts.

World changes enter the operating loop only after relevance, source, time, permission, and confidence validation.

### 2.5 Layer 4 — Meaning & Intent

**Responsibility:** Why the user acts and where they intend to go.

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

Engines: `GoalAlignmentEngine`, `GoalLifecycleEngine`, `IntentInterpretationEngine`.

Every Goal requires Meaning. Roadmap remains owned by the Planning authority. Stage, Quest, Milestone, and Step are generated progressively, never all at initial planning time.

### 2.6 Layer 5 — Decision

**Responsibility:** Preserve a choice, its analysis, prediction, real outcome, and quality review.

```ts
interface Decision {
  goalId?: GoalId
  meaningId: MeaningId
  triggeringWorldObservationIds: WorldObservationId[]
  contextSnapshotId: LifeContextSnapshotId
  resourceAvailabilityRef?: ResourceAvailabilitySnapshotId
  question: string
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

Engines: `DecisionAnalysisEngine`, `PredictionEngine`, `DecisionEvaluationEngine`, `CausalEngine`.

Decision quality uses information available at decision time, not hindsight alone.

### 2.7 Layer 6 — Action

**Responsibility:** The smallest committed and trackable execution unit.

```ts
interface Action {
  goalId: GoalId
  decisionId?: DecisionId
  roadmapRef?: ExternalEntityRef
  resourceAvailabilityRef?: ResourceAvailabilitySnapshotId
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

Engines: `ActionLifecycleEngine`, `ActionSettlementEngine`, `ActionRecommendationEngine`.

Timers, focus modes, competitions, rewards, and presentation remain module behavior. v3 consumes M6 Action through compatibility adapters rather than creating a second authority.

### 2.8 Layer 7 — Learning

**Responsibility:** Convert reality into reusable learning and controlled model change.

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

Engines: `FeedbackEngine`, `ReflectionEngine`, `ExperienceSynthesisEngine`, `MemoryConsolidationEngine`, `ModelUpdateEngine`, `CausalEngine`.

One outcome may add Memory evidence but normally cannot create a validated Memory or stable Identity update by itself.

### 2.9 Resource Availability Projection

Resource is required for feasibility reasoning but does not become a canonical root because its facts already belong to Identity, State, and World.

```ts
interface ResourceAvailabilitySnapshot {
  id: ResourceAvailabilitySnapshotId
  ownerId: UserId
  purpose: "goal" | "decision" | "action" | "context"
  targetRef: GoalId | DecisionId | ActionId
  asOf: Instant
  timeAvailability: AvailabilityAssessment
  energyAvailability: AvailabilityAssessment
  financialAvailability: AvailabilityAssessment
  capabilityAvailability: AvailabilityAssessment[]
  toolAvailability: AvailabilityAssessment[]
  supportAvailability: AvailabilityAssessment[]
  sourceVersionRefs: EntityVersionRef[]
  confidenceRef: ConfidenceAssessmentId
  projectionPolicyVersion: string
}
```

```text
Identity + Life State + World
→ Resource Availability Projection
→ Goal / Decision / Action / Life Context
```

It copies no source truth, is immutable for a request, and can be deleted and rebuilt. Therefore it is registered as a Kernel Projection, not in the root-entity admission table.

### 2.10 Layer 8 — Life Context

**Responsibility:** Assemble a minimum-sufficient, permission-controlled, version-locked context for one request.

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
  resourceAvailabilityRef?: ResourceAvailabilitySnapshotId
  conflicts: ContextConflict[]
  omittedData: ContextOmission[]
  permissionSnapshotId: PermissionSnapshotId
  assemblyPolicyVersion: string
  fingerprint: string
}
```

Engines: `ContextAssemblyEngine`, `ContextRelevanceEngine`, `ContextConflictEngine`, `ResourceAvailabilityProjectionEngine`.

Life Context is not the whole user database copied into a Prompt. It records inclusions, omissions, source versions, conflicts, permission, confidence, and policy.

### 2.11 Layer 9 — AI Operating

**Responsibility:** Reason, predict, route capabilities, and verify responses without owning life facts.

Engines:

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

Kernel routes abstract capabilities. It does not know concrete islands, pages, or product navigation.

### 2.12 Layer 10 — Infrastructure

Infrastructure contains:

- Event Ledger
- Process Manager
- Data Confidence System
- Version System
- Permission System
- Audit System
- Causal Graph storage
- Repository and external-adapter contracts
- Transactional Outbox

There is no independent `Event Engine`. CSE remains the only semantic commit authority; Event Ledger and Process Manager govern recording and follow-up commands.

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

interface Claim {
  id: ClaimId
  subjectRef: EntityOrPathRef
  predicate: string
  value: unknown
  effectiveWindow: TimeWindow
  sourceRefs: SourceRef[]
  confidenceRef: ConfidenceAssessmentId
}

interface ConfidenceAssessment {
  targetRef: EntityOrClaimRef
  score: number
  grade: "very_low" | "low" | "medium" | "high" | "very_high"
  sourceType: "self_report" | "behavior" | "sensor" | "external" | "ai_inference"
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

interface CausalLink {
  causeRef: EntityOrEventRef
  effectRef: EntityOrEventRef
  relation: "hypothesized" | "supported" | "challenged" | "rejected"
  lag?: DurationRange
  evidenceRefs: EvidenceRef[]
  alternativeCauseRefs: EntityOrEventRef[]
  confidenceRef: ConfidenceAssessmentId
}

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
  policyVersion: string
}

interface AuditRecord {
  id: AuditId
  ownerId: UserId
  actor: ActorRef
  actionType: string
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
```

Confidence source values such as self-report `0.5` and behavior `0.9` are versioned policy priors, not hard-coded Engine truth.

### 2.13 Life State Transition Engine

Conceptual name: Human State Transition Engine. Canonical technical name: `LifeStateTransitionEngine`, chosen to avoid collision with frozen M1 `StateTransition`.

```ts
interface LifeStateTransitionRequest {
  currentStateVersionRef: EntityVersionRef
  proposedChanges: StateChange[]
  evidenceRefs: EvidenceRef[]
  causalLinkRefs: CausalLinkId[]
  confidenceRefs: ConfidenceAssessmentId[]
  effectiveAt: Instant
  transitionPolicyVersion: string
}

interface LifeStateTransitionResult {
  acceptedChanges: StateChange[]
  rejectedChanges: RejectedStateChange[]
  proposedPatch: LifeStatePatch
  proposedEvents: ProposedEvent[]
  explanation: TransitionExplanation
}
```

Responsibilities:

- verify evidence sufficiency and effective time;
- verify source diversity, confidence, and counter-evidence;
- apply versioned transition rules;
- separate dynamic State change from stable Identity change;
- return a proposal or structured rejection.

It cannot save State, approve its own policy, or commit events.

```text
Behavior evidence
→ Data Confidence
→ Causal and alternative explanations
→ Model Update Proposal
→ Life State Transition validation
→ CSE Commit
→ LifeStateUpdated
```

Boundary:

| Component | Question |
| --- | --- |
| Model Update Engine | What should the life model change? |
| Life State Transition Engine | Is evidence sufficient for this State transition? |
| CSE | Is this patch structurally legal and how is it atomically committed? |

## Part 3: ER and Core Relationships

```mermaid
erDiagram
    USER ||--|| IDENTITY_PROFILE : owns
    USER ||--o{ LIFE_STATE_SNAPSHOT : has_versions
    USER ||--o{ WORLD_OBSERVATION : observes
    USER ||--o{ MEANING : defines
    USER ||--o{ GOAL : pursues

    MEANING ||--o{ GOAL : grounds
    WORLD_OBSERVATION }o--o{ DECISION : triggers
    GOAL ||--o{ DECISION : frames
    GOAL ||--o{ ACTION : owns
    DECISION ||--|{ DECISION_OPTION : contains
    DECISION ||--o{ ACTION : authorizes

    IDENTITY_PROFILE ||--o{ RESOURCE_AVAILABILITY : sources
    LIFE_STATE_SNAPSHOT ||--o{ RESOURCE_AVAILABILITY : sources
    WORLD_OBSERVATION }o--o{ RESOURCE_AVAILABILITY : sources
    RESOURCE_AVAILABILITY }o--o{ DECISION : constrains
    RESOURCE_AVAILABILITY }o--o{ ACTION : constrains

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

    LIFE_CONTEXT_SNAPSHOT }o--o{ WORLD_OBSERVATION : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ GOAL : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ DECISION : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ ACTION : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ EXPERIENCE : references
    LIFE_CONTEXT_SNAPSHOT }o--o{ MEMORY : references
    LIFE_CONTEXT_SNAPSHOT }o--o| RESOURCE_AVAILABILITY : references
```

Cross-aggregate links use stable IDs. `DecisionOption`, traits, indicators, predictions, and availability components are Value Objects, not roots.

### 3.1 Root Admission Audit

| Root | At least three consumers | Deletion consequence |
| --- | --- | --- |
| IdentityProfile | State, Goal, Context, AI, Learning | Long-term user understanding fails |
| LifeStateSnapshot | Goal, Decision, Action, Context, AI | Current position cannot be determined |
| WorldObservation | Goal, Decision, Context, Prediction | World interaction loses evidence |
| Meaning | Goal, Decision, Context, AI | Goals lose purpose alignment |
| Goal | Decision, Action, Learning, Context | Life loop loses direction |
| Decision | Goal, Action, Feedback, Learning | Choice quality cannot be learned |
| Action | Goal, Feedback, State, Learning | Execution loop cannot operate |
| Feedback | Action, Decision, Experience, State | Outcomes cannot be sensed |
| Reflection | Experience, Memory, Causal, AI | Explanations cannot be challenged |
| Experience | Memory, Identity, State, Context | History cannot become learning |
| Memory | Decision, Action, Context, AI | Long-term personalized learning fails |
| ModelUpdateProposal | Identity, State, Learning, Audit | Model evolution becomes unsafe |
| LifeContextSnapshot | Reasoning, Prediction, Router, Audit | AI becomes context-free chat |
| KernelEvent | Projection, Version, Audit, Causal | Change cannot be replayed or explained |
| ConfidenceAssessment | State, Decision, Context, AI | Evidence reliability cannot be distinguished |
| CausalLink | State, Decision, Learning, Prediction | Causal understanding cannot accumulate |

`ResourceAvailabilitySnapshot` is intentionally excluded because it is a rebuildable Projection.

## Part 4: State Machines

### 4.1 Goal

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

The states remain compatible with M1: `active | paused | completed | abandoned`. Completion requires evidence. Terminal goals are not reopened; a linked new Goal is created.

### 4.2 Decision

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

A committed Decision retains its original Context, World, Resource, assumptions, and predictions.

### 4.3 Action

```mermaid
stateDiagram-v2
    [*] --> pending: ActionCreated
    pending --> started: ActionStarted
    started --> completed: ActionCompleted
    started --> failed: ActionFailed
    failed --> pending: ActionRetried
    completed --> [*]
```

Kernel exposes `pending | started | completed | failed`. M6 `idle/ready` map to pending, `running/paused` to started, completed to completed, and failed/cancelled to failed with preserved `failureKind`.

### 4.4 Experience

```mermaid
stateDiagram-v2
    [*] --> captured: ExperienceCaptured
    captured --> reflected: ReflectionAttached
    reflected --> consolidated: MemoryConsolidated
    consolidated --> applied: LearningApplied
    consolidated --> reflected: EvidenceChallengesLearning
    applied --> reflected: OutcomeChallengesLearning
    reflected --> retired: ExperienceInvalidated
    consolidated --> retired: ExperienceSuperseded
    applied --> retired: ExperienceSuperseded
    retired --> [*]
```

Retirement preserves history. New evidence can challenge a previous interpretation without erasing it.

### 4.5 Model Update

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

### 4.6 Life State Transition

```mermaid
stateDiagram-v2
    [*] --> proposed: StateChangeProposed
    proposed --> evidence_check: EvidenceValidationStarted
    evidence_check --> rejected: EvidenceInsufficient
    evidence_check --> policy_check: EvidenceSufficient
    policy_check --> awaiting_confirmation: StableOrHighRiskEffect
    policy_check --> accepted: LowRiskDynamicState
    awaiting_confirmation --> accepted: UserConfirmed
    awaiting_confirmation --> rejected: UserRejected
    accepted --> applied: CSECommitted
    accepted --> rejected: VersionConflict
    applied --> [*]
    rejected --> [*]
```

Illegal transitions change no Entity and produce a structured rejection Audit Event.

## Part 5: Event Flow

Events are past-tense facts. Domain Events record accepted life changes, Integration Events notify upper projections, and Audit Events record permission, rejection, and AI decisions.

Engines do not call one another. A Process Manager converts committed events into the next command while preserving `correlationId`, `causationId`, idempotency, retry, and checkpoint state.

### 5.1 World-Driven Example

```text
WorldObservationRecorded
→ WorldRelevanceEvaluated
→ DecisionOpened
→ ResourceAvailabilityProjected
→ OptionSelected
→ ActionStarted
→ ActionCompleted
→ FeedbackRecorded
→ ExperienceCaptured
→ MemoryEvidenceAppended
→ ModelUpdateProposed
→ LifeStateTransitionAccepted
→ LifeStateUpdated
```

### 5.2 Fifteen-Minute Focus Example

```text
ActionCompleted
→ FeedbackRecorded
→ ExperienceCaptured
→ MemoryEvidenceAppended
→ LifeStateTransitionProposed
→ LifeStateUpdated or StateTransitionRejected
→ GrowthProjectionRefreshRequested
```

One focus session cannot directly label the user “strong at execution.” It can update a low-risk current observation. Stable capability requires repeated cross-time evidence and confirmation.

### 5.3 Atomicity and Failure

Each accepted CSE commit atomically writes:

1. new Entity Version;
2. Domain Event;
3. Audit Record;
4. Outbox Message;
5. Process checkpoint.

Downstream failure never rolls back an accepted life fact. It creates a retryable process state. Duplicate idempotency keys cannot produce duplicate life changes. Stale expected versions fail with `CONCURRENT_MODIFICATION`.

## Part 6: AI Invocation Flow

```mermaid
sequenceDiagram
    participant User
    participant Input as Input Gateway
    participant Context as Context Assembly
    participant Resource as Resource Projection
    participant Reason as Reasoning
    participant Router as Agent Router
    participant Verify as Response Verification
    participant Audit
    participant CSE

    User->>Input: I do not know what to do about my future
    Input->>Context: Assemble(direction_support)
    Context->>Resource: Project relevant availability
    Resource-->>Context: Version-locked projection
    Context-->>Input: LifeContextSnapshot + fingerprint
    Input->>Reason: Facts, conflicts, causal links, resources
    Reason-->>Input: Hypotheses + evidence + uncertainty
    Input->>Router: Capability request
    Router-->>Input: Route plan
    Input->>Verify: Schema + permissions + fingerprints + references
    Verify->>Audit: Structured rationale and validation
    Verify-->>User: Advice + evidence + uncertainty
    opt User accepts a proposed change
        User->>CSE: Explicit Command
        CSE-->>User: Commit Receipt
    end
```

Context Assembly reads Identity, current State, relevant World, Meaning, active Goal, open Decision, recent Action/Event, Experience, Memory, and Resource Availability. It records omitted data and conflicts.

Agent routing returns an auditable capability plan:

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

AI output must pass:

```text
JSON Schema
→ Request Fingerprint
→ Context Fingerprint
→ Permission Recheck
→ Entity Version Freshness
→ Evidence References
→ Confidence Language
→ Business Rules
→ Safety Policy
```

Every generation records model, Prompt version, latency, raw-result reference, parsed result, validation result, route policy, and Context version. Audit stores structured rationale, not hidden chain of thought.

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

## Part 7: MVP and Implementation Decomposition

### 7.1 First Vertical Slice

```text
World or Meaning input
→ Goal / Decision
→ M6 Action compatibility reference
→ Feedback
→ Experience
→ Memory Candidate
→ Model Update Proposal
→ Life State Transition
→ New Life State Version
→ Readable Life Context
```

First implementation capabilities:

- temporal envelope, commands, events, versions, audit, confidence, permission;
- root-entity admission knowledge;
- World-to-Decision trace;
- Resource Availability Projection contract;
- Life State Transition knowledge, contract, and later stateless Engine;
- read-only M1 Goal and M6 Action adapters;
- Feedback, Experience, Memory Candidate, Model Update Proposal;
- deterministic Context Assembly and AI boundary validation;
- no required live LLM integration.

Deferred:

- automated external-world ingestion;
- causal discovery from insufficient longitudinal data;
- long-horizon prediction;
- dynamic multi-Agent implementations;
- automatic stable-Identity changes;
- cross-user graphs;
- remote synchronization;
- population models;
- automatic Memory rewriting.

### 7.2 MDS Modules

Kernel v3 is not one giant milestone. Logical decomposition:

1. **K3 Foundation** — Time, Event, Version, Confidence, Permission, Audit, admission and transition knowledge.
2. **K3 Life Model** — Identity, State, World, Meaning, Resource Projection, M1/M6 adapters.
3. **K3 Learning Loop** — Decision, Feedback, Reflection, Experience, Memory, Model Update, Causal Link, Life State Transition.
4. **K3 Life Context** — Assembly, relevance, conflict, resource availability, permission, fingerprint.
5. **K3 AI Operating** — Reasoning, Prediction, Router, Verification, generation audit.

Each module independently follows the complete MDS sequence. Downstream work consumes only frozen upstream contracts.

### 7.3 Acceptance Scenarios

1. Coins and competitive gameplay fail the Kernel admission gate.
2. Resource Availability rebuilds from source versions and never becomes a competing truth.
3. A World change is traceable through Decision, Action, Feedback, Experience, and model update.
4. One failed Action changes dynamic State evidence but not stable Identity.
5. Self-report and behavioral claims coexist with distinct confidence.
6. Valid-time and recorded-time historical queries return different views when appropriate.
7. Life State cannot change without evidence and transition policy.
8. Stable or high-risk changes require confirmation.
9. Duplicate commands do not create duplicate life changes.
10. Stale versions, invalid AI fingerprints, and unauthorized Context data are rejected.
11. Late evidence creates a new version rather than rewriting history.
12. Revoked sources trigger reevaluation of derived Context, Resource, Memory, and inference.

### 7.4 Invariants

```text
Kernel depends on no upper module.
Every root passes the three-question admission gate.
Entity stores what exists.
Engine calculates how change may occur.
Projection is rebuildable and never becomes a competing truth.
CSE remains the sole semantic commit authority.
World participates in the core life loop.
Life State changes require evidence, confidence, policy, and legal commit.
Every material change has Event, Version, Time, Actor, Reason, and evidence.
Every AI read passes through Life Context and Permission.
Every AI write remains a Proposal until legally committed.
```

## 8. Freeze Boundary

After written approval, this document may freeze the Kernel v3 architecture candidate for:

- ten-layer boundaries;
- root-entity admission constitution;
- Entity, Engine, Projection, and Infrastructure separation;
- self-directed and World-driven loops;
- Resource Availability Projection boundary;
- Life State Transition Engine boundary;
- state machines, events, AI flow, and MVP decomposition;
- M1-M6 compatibility direction.

It does not freeze code, Schema, repository, confidence weights, transition thresholds, Prompt, model, external connectors, or synchronization. Formal implementation Freeze requires Dashboard authorization and every MDS gate.
