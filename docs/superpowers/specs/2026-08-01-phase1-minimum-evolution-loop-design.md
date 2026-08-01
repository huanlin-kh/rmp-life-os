# RMP Phase1 Minimum Evolution Loop Design

- **Status:** APPROVED DIRECTION — DESIGN REVIEW PENDING
- **Date:** 2026-08-01
- **Selected approach:** Govern the existing first-time experience as one vertical evolution loop
- **Product runtime:** SwiftUI
- **Contract authority:** TypeScript RMP Core + JSON Schema
- **Persistence direction:** Closed Beta local-first through Repository-backed SwiftData
- **Current governed entry:** `docs/MilestoneDashboard.md`

## 1. Purpose

This design turns the existing first-time RMP experience into one governed,
recoverable path from confusion to a small piece of real-world evidence:

```text
Reality
→ Understanding
→ Direction
→ Action
→ Feedback
→ Evolution Record
```

The product succeeds when a first-time user can provide three concise pieces
of context, receive a grounded interpretation, commit to one action that takes
no more than 15 minutes, report the outcome, see an honest growth response, and
retain a first evolution record.

The product does not succeed merely because it creates a task, shows a timer,
or grants a reward.

## 2. Governance boundary

### 2.1 Current allowed work

The Milestone Dashboard currently allows only:

```text
EF0-A2 Application Contract only
```

M1–M6 remain Frozen and M7 remains locked. Therefore this design is a product
and architecture target, not authorization to implement the complete Phase1
loop now.

The currently executable slice must stop at EF0-A2 Contract artifacts. It must
not add runtime dispatch, Application Session, UI migration, Repository access,
SwiftData models, AI execution, prompts, state mutation, or new Engines.

### 2.2 Governance reconciliation required before EF0-A2 acceptance

The repository currently contains a governance inconsistency:

- the Dashboard and Foundation Registry render EF0-A2 as allowed;
- the EF0-A2 Human Authorization Record still describes activation as pending;
- the EF0-A2 Task Package still contains historical pre-activation language;
- untracked EF0-A2 Contract artifacts exist in a dirty working tree.

Before those Contract artifacts can be accepted, the governed records must be
reconciled to one exact baseline and one approved file allowlist. A passing
focused test is useful evidence, but it does not replace the governed baseline,
acceptance record, protected-path audit, or human decision.

### 2.3 Required stage order

```text
EF0-A2  Application Contract
→ EF0-A3  Application Session + Boundary Enforcement
→ EF0-A4  Runtime Verification
→ EF0-A5  Application Boundary Freeze
→ separately authorized Minimum Evolution Loop module work
```

Each transition requires its own Dashboard permission and human acceptance.

## 3. Existing product assets to govern and reuse

The implementation is not greenfield. The existing app already contains:

- first-launch routing and starter-guide visibility in `HomeView`;
- welcome, direction selection, goal input, AI-supported planning, beginner
  expedition, and reward presentation in `StarterGuidePage`;
- a presentation DTO for Goal, current position, current gap, first action,
  causal reason, and expected evidence;
- a `TodayFirstGamePage` entry that presents one action and offers a 15-minute
  start;
- focus timing, completion settlement, crystals, experience, and action records
  in the Action product area;
- local experience records and buffered telemetry, including a next-day return
  signal.

These are compatibility inputs, not architecture authority. Existing direct
SwiftUI-to-AI calls, direct `UserDefaults` writes, file-store access, notification
chains, and View-owned lifecycle decisions are classified as Legacy paths until
they are migrated through the accepted Application Boundary.

## 4. Product scope

### 4.1 Included

The first-time loop includes:

1. a welcome page;
2. exactly three initial questions;
3. structured AI-supported understanding;
4. a user-reviewable 90-day direction;
5. one current challenge expressed as an action of at most 15 minutes;
6. explicit user commitment;
7. recoverable action timing;
8. explicit outcome reporting;
9. product reward feedback;
10. a first evolution record;
11. privacy-safe funnel telemetry.

### 4.2 Excluded

Phase1 does not add or expand:

- Eight Islands;
- Earth Online;
- shops, equipment, pets, social features, or ranking;
- a second task tree, ability tree, chapter system, or competing planning
  hierarchy;
- remote synchronization or microservices;
- a parallel backend product entry;
- automatic identity evolution;
- autonomous agents;
- automatic negative capability or personality conclusions;
- full future Quest, Milestone, or Step generation during onboarding.

Existing out-of-scope product surfaces are not deleted by this design. They are
simply not dependencies or acceptance criteria for the Phase1 loop.

## 5. User journey

### 5.1 Welcome

The first screen answers one question: why should the user begin?

```text
欢迎来到 RMP

你的个人进化系统

这里不是记录任务
而是帮助你成为未来的自己
```

Primary action: `开始建立我的进化路径`.

### 5.2 Reality capture

The user answers exactly three questions:

1. `你现在最想改变什么？`
2. `你现在最大的困难是什么？`
3. `如果 90 天后有所改变，你希望看到什么？`

The first two use controlled options plus an explicit Other value. The third is
user-authored text. The user-authored desired outcome remains authoritative;
AI may clarify or propose a direction but must not silently replace it.

### 5.3 Understanding

The result is not a chat transcript. The first structured review contains:

- Current State;
- Main Blocker;
- 90-Day Direction.

The UI displays these fields as an interpretation to review, not as a diagnosis
or immutable truth. The user can confirm or request reinterpretation. First
Action is generated as a separate candidate only after the confirmed direction
has progressed through positioning and the legal current hierarchy. The whole
first-time product experience still delivers all four required outputs, but one
AI response is not allowed to skip the planning generation order.

### 5.4 Planning hierarchy

The internal planning hierarchy remains:

```text
Goal → Stage → Quest → Milestone → Step
```

Initial generation creates only Goal, Roadmap, and Stage skeleton. After
positioning, the system may create the one current Quest. Milestones are created
only after entering that Quest, and Steps only after entering one Milestone.

The first-time UI may hide this internal complexity, but it may not bypass the
legal generation order. `90-Day Direction` is a presentation of the Goal /
Roadmap / Stage skeleton, not a fully generated future plan.

### 5.5 First evolution challenge

The product may label the immediate experience `第一进化挑战`. It does not
create a second hierarchy or a new task authority.

A challenge is an Application Candidate until the user commits. After
commitment, the actual work is owned by the existing governed Action lifecycle.

Required challenge fields:

- stable candidate ID;
- title;
- short description;
- duration from 1 to 15 minutes;
- explicit success condition;
- learning signal;
- product reward preview;
- source Goal/version references;
- request fingerprint;
- expiry;
- status.

### 5.6 Action mode

The action screen answers one question: what should I do now?

It displays only the committed action, remaining time, success condition, and a
short friction-reducing prompt. Starting the timer is a semantic user Intent,
not a direct View mutation of canonical action state.

Timer state is recoverable from persisted start time, planned duration, pause or
interruption policy, and accepted lifecycle events. A repeating UI timer is only
a display mechanism.

### 5.7 Outcome and feedback

Timer expiry does not automatically mean failure. It moves the loop to
`awaiting_outcome`. The user explicitly reports:

- completed;
- incomplete;
- abandoned.

`Incomplete`, `Abandoned`, `Unknown`, and `Inconclusive` cannot automatically
become negative personality, identity, or capability evidence.

When completion is accepted, the user sees:

- the completed action;
- the agreed product reward;
- what observable evidence now exists;
- a concise change from the starting situation;
- the saved first evolution record.

Crystals, experience points, animation, and unlocks are Product/Application
effects. They do not prove that a Kernel-level identity or capability changed.

## 6. Lifecycle

The loop uses one closed, recoverable lifecycle:

```text
not_started
→ collecting_reality
→ analysis_generating
→ analysis_ready
→ positioning
→ challenge_generating
→ challenge_proposed
→ challenge_committed
→ action_running
→ awaiting_outcome
├─ completed → feedback_ready → evolution_recorded
└─ incomplete | abandoned → recovery_ready
```

Rules:

- only approved Intent / Command paths advance state;
- UI cannot assign canonical lifecycle state directly;
- retries use the same idempotency key and cannot duplicate Goal, Action,
  Outcome, reward, or evolution records;
- stale AI results and stale challenge candidates fail closed;
- relaunch resumes from the latest valid checkpoint and canonical versions;
- an accepted real-world Action or Outcome is not rolled back because reward,
  projection, or telemetry processing fails;
- failure to load a derived projection triggers rebuild or an explicit
  unavailable state, not reconstruction from UI guesses.

## 7. Application architecture

```text
User
↓
SwiftUI presentation
↓ semantic Intent / Query
Planning Application Boundary
↓
Application use case
├─ Planning work → PlanningCoordinator
├─ accepted commitment → existing Action authority
├─ candidate generation → AI Port
└─ persistence → Repository Ports
↓
structured Application Outcome + read-only ViewState
↓
SwiftUI presentation
```

No `FirstEvolutionCoordinator` is introduced. PlanningCoordinator remains the
only Planning workflow orchestrator. A future Minimum Evolution Loop use case
coordinates an application flow without becoming a second Planning authority,
Domain state machine, or canonical writer.

## 8. AI generation contract

### 8.1 Input

The AI job receives a purpose-limited, version-locked context containing:

- the three user inputs;
- stable user and Goal references;
- current relevant source versions;
- locale;
- prompt version;
- schema version;
- request fingerprint;
- permission snapshot.

It does not receive unrestricted user history or direct database access.

### 8.2 Understanding candidate

```json
{
  "currentState": "string",
  "mainBlocker": "string",
  "ninetyDayDirection": {
    "goal": "string",
    "roadmapSummary": "string",
    "stageSkeleton": [
      {
        "id": "string",
        "title": "string",
        "sequence": 1
      }
    ]
  }
}
```

After user confirmation, positioning, current Quest entry, and the legally
required current Milestone/Step progression, a separate request produces the
challenge candidate:

```json
{
  "title": "string",
  "description": "string",
  "durationMinutes": 15,
  "successCondition": "string",
  "learningSignal": "string"
}
```

### 8.3 Validation sequence

```text
JSON Schema
→ content and business rules
→ duration in 1...15
→ actionable success condition
→ source-version validation
→ request-fingerprint validation
→ safety and permission validation
→ candidate available for user review
```

Raw output, parsed candidate, validation results, model, latency, prompt version,
and final disposition are recorded in AI Generation Audit. New generation never
overwrites previously confirmed user data or accepted history.

### 8.4 Failure behavior

If AI is unavailable or invalid:

- Application returns a structured retryable or non-retryable result;
- UI does not invent fallback analysis or business content;
- a deterministic fallback may be offered only when it is defined and tested
  in an authorized Knowledge Library;
- the user input and recoverable checkpoint remain intact;
- retries cannot accept a response belonging to an older request fingerprint.

## 9. Application Contract target

Closed Beta uses an in-process Swift Adapter. HTTP is not required. TypeScript
types and JSON Schema remain authoritative; Swift is a parity-tested mirror.

### 9.1 Future Intent variants

- `beginFirstEvolution`
- `submitInitialReality`
- `confirmAnalysis`
- `requestAnalysisReinterpretation`
- `commitFirstChallenge`
- `startChallenge`
- `submitChallengeOutcome`
- `acknowledgeGrowthFeedback`

### 9.2 Future Query variants

- `getFirstEvolutionViewState`
- `getActiveChallengeViewState`
- `getFirstEvolutionRecord`

### 9.3 Outcome variants

- `success`
- `loading`
- `confirmationRequired`
- `stale`
- `empty`
- `unavailable`
- `retryableFailure`
- `nonRetryableFailure`

### 9.4 Request envelope

Mutation-capable requests carry Application-owned or validated forms of:

- contract version;
- request ID;
- subject ID;
- purpose;
- expected version;
- idempotency key;
- correlation ID.

The envelope cannot let SwiftUI choose a Domain Event, accepted aggregate
version, persistence result, model disposition, or reward settlement outcome.

### 9.5 ViewState boundary

ViewState contains only presentation-safe content, stable IDs, lifecycle
presentation, available user actions, and redacted public errors. It contains
no Repository, SwiftData record, storage path, provider, prompt, raw AI output,
mutable Domain Entity, service reference, or persistence closure.

## 10. Persistence design

The number of physical tables is not an acceptance metric. Closed Beta uses
Repository-backed SwiftData and preserves the following ten logical record
boundaries:

| Logical record | Responsibility |
| --- | --- |
| `human_agent` | Stable local subject identity and ownership |
| `application_checkpoint` | Recoverable first-loop position; not canonical Planning state |
| `reality_input_snapshot` | Immutable snapshot of the three submitted inputs and their version |
| `goal_version` | Confirmed Goal and 90-day direction history without overwrite |
| `ai_generation_audit` | Purpose, permission, context manifest, fingerprint, model, prompt, latency, raw reference, parsed candidate, validation, disposition |
| `challenge_candidate` | Expiring uncommitted 15-minute action candidate with source versions |
| `action_attempt` | Commitment, start, timing, accepted outcome, and Action references |
| `reward_ledger_entry` | Idempotent Product/Application reward settlement |
| `kernel_event` | Immutable accepted Goal, Action, Outcome, Feedback, or Evolution facts where authorized |
| `evolution_projection` | Rebuildable first evolution record and growth presentation |

Design decisions:

- Obstacle is captured inside the versioned Reality Input Snapshot rather than
  becoming an independent canonical aggregate solely to satisfy a table count.
- Conversations are not stored because this flow is not a chat. AI Generation
  Audit stores the governed generation history.
- Growth display is a Projection and cannot be directly incremented as a second
  state authority.
- Challenge Candidate is separate from the Action accepted after commitment.
- Reward Ledger is separate from Kernel Events.
- large or sensitive raw inputs, prompts, and model outputs use protected blob
  references rather than duplication across records.

## 11. Telemetry and success metrics

Required privacy-safe events:

```text
first_evolution_started
reality_submitted
analysis_presented
analysis_confirmed
challenge_committed
challenge_started
challenge_outcome_submitted
challenge_completed
growth_feedback_viewed
first_evolution_recorded
next_day_returned
```

Telemetry contains stable pseudonymous IDs, timestamps, duration buckets,
status, error category, and flow/version information. It must not copy the
user's desired outcome, obstacle text, raw AI response, or sensitive reflection.

Primary measures:

- first action completion rate, with the denominator defined as users who
  started the committed challenge;
- first-open to challenge-commit elapsed time;
- first-open to accepted completion elapsed time;
- feedback-view rate;
- first evolution record rate;
- next-calendar-day return rate;
- user response to `这个 App 让我更容易开始行动`.

Targets remain:

- first action completion rate above 50%;
- value-understanding response above 80%;
- next-day return above 30%.

The original seven-minute objective and a fixed 15-minute challenge cannot both
mean mandatory wall-clock completion. This design defines the seven-minute
target as first open through challenge commitment and action start. The normal
full loop target is at most 22 minutes: up to seven minutes to start plus up to
15 minutes to act and report the outcome. A user may finish sooner when the
success condition is already met. Analytics report time to commitment, time to
start, and time to accepted completion separately.

## 12. Error and recovery design

| Condition | Required result |
| --- | --- |
| Missing input | Field-specific validation; no AI request |
| AI timeout | Retryable Application outcome; inputs and checkpoint retained |
| Invalid schema | Candidate rejected and audited; no state change |
| Fingerprint mismatch | Stale result rejected; latest request remains active |
| Candidate expires | Re-generation required against current versions |
| App terminates during timer | Reconstruct display from accepted start and checkpoint |
| Duplicate completion | Idempotent existing receipt; no duplicate reward/event |
| Reward settlement fails | Action outcome remains accepted; reward retries independently |
| Projection write fails | Canonical facts remain; projection becomes stale/rebuildable |
| User abandons | Legal terminal disposition; no negative identity inference |
| Observation insufficient | Unknown/Inconclusive; no invented learning conclusion |

## 13. Testing strategy

### 13.1 Knowledge Library

- input option and validation cases;
- 15-minute action constraints;
- actionable success-condition cases;
- prohibited empty motivation and personality judgment cases;
- incomplete, abandoned, unknown, and inconclusive semantics;
- deterministic fallback cases if fallback is authorized.

Completion requires 100% Library test pass before Contract work.

### 13.2 Contract

- every Intent, Query, outcome, and ViewState variant;
- unknown version and variant fail closed;
- forbidden infrastructure and Domain fields rejected;
- Query purity;
- deterministic serialization where fingerprinted;
- TypeScript / JSON Schema / Swift shared-fixture parity.

### 13.3 Engine unit tests

- only the authorized stateless Engine behavior;
- no persistence, provider, or UI assertions in Engine unit tests;
- candidate and patch legality;
- stale input and invalid transition rejection.

### 13.4 Integration tests

- one complete first-time path;
- AI retry and stale response;
- relaunch during generation and during action;
- duplicate taps and duplicate delivery;
- completion followed by reward retry;
- projection rebuild;
- no bypass of the Application Boundary;
- no direct SwiftUI access to AI, Repository, SwiftData, storage, Kernel, or
  legal state transitions in the formal path.

### 13.5 Release verification

Every authorized implementation change runs:

- applicable TypeScript type checks;
- focused Knowledge, Contract, Engine, integration, and regression tests;
- protected-path and single-entry architecture audit;
- M1–M6 regression suite where required by the active Task Package;
- iOS Debug Build;
- real-device first-launch, background/resume, timer, completion, and reward
  verification.

## 14. Governed delivery sequence

### 14.1 Foundation completion

1. reconcile EF0-A2 governance records and exact isolated baseline;
2. review the existing untracked Contract draft only against the approved
   EF0-A2 scope;
3. complete Contract validation evidence and human acceptance;
4. stop before EF0-A3;
5. separately authorize and complete EF0-A3, EF0-A4, and EF0-A5.

### 14.2 Minimum Evolution Loop module

After separate Dashboard authorization:

1. Knowledge Library;
2. Contract;
3. Engine implementation;
4. Engine unit tests;
5. pipeline integration tests;
6. Architecture Review;
7. Freeze.

No step authorizes its successor. Detailed file-level implementation plans are
written only after the governing Task Package fixes the exact scope, baseline,
allowlist, commands, and protected paths.

### 14.3 Product migration

Migration is vertical and incremental:

1. formal first-launch request entry;
2. Reality input and analysis presentation;
3. challenge commitment;
4. Action timing and outcome;
5. feedback, reward, and evolution record;
6. telemetry and recovery validation;
7. Legacy path removal only after equivalent formal behavior is proven.

At every migration checkpoint there remains exactly one formal writer and one
recoverable lifecycle.

## 15. Acceptance criteria

The Phase1 loop is accepted only when all of the following are true:

1. A first-time user enters through one formal Application Boundary.
2. The user answers exactly three initial questions.
3. AI-supported understanding is structured, versioned, audited, validated,
   fingerprint-bound, and presented for user review.
4. Initial planning creates only the allowed hierarchy depth.
5. The first action is concrete, has an explicit success condition, and is no
   longer than 15 minutes.
6. Challenge Candidate and committed Action are distinct.
7. Timer display is recoverable and does not own canonical state.
8. Timer expiry does not automatically create a negative failure fact.
9. Completion creates at most one accepted Outcome and one reward settlement.
10. The growth page explains observable change without claiming unsupported
    identity or capability evolution.
11. The first evolution record can be rebuilt from its authoritative sources.
12. AI, reward, projection, and telemetry failures have explicit independent
    recovery behavior.
13. Sensitive text is absent from telemetry and public errors.
14. The formal SwiftUI path has no direct Repository, SwiftData, storage, AI,
    Kernel, or legal-transition bypass.
15. Applicable type checks, tests, architecture reviews, regressions, and iOS
    Debug Build pass.
16. M1–M6 remain unchanged unless a separately approved Exception Rule exists.
17. M7 and later product systems remain locked until explicitly authorized.

## 16. Decision summary

The selected approach governs and reuses the existing product rather than
building a parallel Phase1 backend. The first evolution loop is one vertical
Application use case, not six independently authoritative services. TypeScript
defines the contract, SwiftUI delivers the product, PlanningCoordinator retains
Planning orchestration authority, accepted actions reuse the existing Action
lifecycle, and local persistence stays behind Repository ports.

The immediate next executable work remains EF0-A2 Application Contract only.
The complete Minimum Evolution Loop begins only after the Application Boundary
is accepted and a later Dashboard entry explicitly authorizes it.
