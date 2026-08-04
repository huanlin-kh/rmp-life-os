# RMP Personal Evolution Paradigm Authority Suite Design

- **Status:** APPROVED DESIGN — IMPLEMENTATION PLAN PENDING
- **Date:** 2026-08-04
- **User decision:** APPROVED
- **Design approach:** Authority specification suite with formal succession and preserved frozen history
- **Current execution gate:** `EF0-A2 Application Contract only`
- **Implementation authority:** NONE

## 1. Purpose

This design defines how the supplied “RMP：个人进化智能系统” framework will become a coherent upstream product authority for future RMP development.

The source material must not be copied into one oversized manifesto or scattered across frozen documents. Its claims will be deduplicated, normalized, assigned to the correct authority layer, reviewed for consistency, and published as a formally versioned specification suite.

The suite must make this product decision durable:

> RMP does not primarily manage tasks. RMP helps a person observe, understand, govern, test, and update how they change over time.

The suite changes product doctrine and future development criteria. It does not authorize a new Engine, Runtime, database, API, UI, game mechanic, M7 implementation, or modification of M1–M6 Frozen modules.

## 2. Governing constraints

1. `docs/MilestoneDashboard.md` remains the sole execution entry.
2. The current Allowed Next Step remains `EF0-A2 Application Contract only`.
3. M1–M6 remain Frozen and M7 remains locked.
4. Existing frozen documents remain immutable historical authorities until a named successor is reviewed and frozen.
5. A successor must state exactly what it inherits, supersedes, preserves, and leaves unauthorized.
6. Future module implementation must continue to follow MDS:

   ```text
   Knowledge Library
   → Contract
   → Engine / Runtime
   → Unit Test
   → Integration Test
   → Architecture Review
   → Freeze
   ```

7. SwiftUI remains the product delivery surface.
8. TypeScript RMP Core remains the Contract, JSON Schema, state-machine, and semantic authority layer.
9. Next.js remains test, preview, and Mock only.
10. PlanningCoordinator remains the sole Planning orchestration entry.
11. CSE remains the sole semantic commit authority.
12. AI, UI, Repository, Projection, Event Consumer, and game state cannot directly modify canonical personal state.

## 3. Selected approach

### 3.1 Decision

Use an authority specification suite, not a single doctrine document and not direct edits to historical frozen documents.

```text
Product Paradigm
→ Personal Evolution Theory
→ Product Positioning
→ Product Architecture
→ Kernel Specification
→ Data and Intelligence Architecture
→ Content and Game Experience Principles
→ Product Authority Index
→ Paradigm Alignment Standard
→ Dashboard / MDS / Task Package / Delivery
```

### 3.2 Rejected alternatives

#### One master manifesto

Rejected because product paradigm, scientific claims, Kernel semantics, data design, experience principles, and execution governance would become inseparable. Consumers could not tell which statement is normative for which layer.

#### Direct modification of frozen documents

Rejected because it would erase succession history, weaken Freeze semantics, and make new claims indistinguishable from previously approved claims.

## 4. Product decision portfolio

The user-approved allocation is a portfolio-level governance rule:

| Allocation | Authority scope | Primary question |
| ---: | --- | --- |
| 55% | Product paradigm and Personal Evolution Theory | What is human growth, and how can it be observed and validated? |
| 20% | Kernel conceptual design | What entities, claims, transitions, evidence, governance, and feedback rules preserve semantic integrity? |
| 10% | Product strategy and positioning | What category is RMP, who is it for, and why does it matter? |
| 10% | Data and intelligence architecture | How does longitudinal evidence become governed personal and aggregate intelligence? |
| 5% | Content, gamification, and concrete product mechanics | How is verified change made understandable, visible, and engaging? |

These percentages are not document word-count targets and do not apply mechanically to each infrastructure task. Each Phase or Milestone must record its actual allocation and explain material deviation. UI breadth, reward systems, and gameplay volume cannot be counted as Personal Evolution progress unless they serve an accepted evolution-semantic responsibility.

## 5. Shared semantic invariants

Every document in the suite must preserve the following invariants.

### 5.1 Better is user-governed

RMP cannot define one universal “better person.”

For product purposes, a better state means:

> A state that is better aligned with the user-confirmed Meaning, Value, Goal, and Future Self Direction, subject to reality evidence, safety, agency, reversibility where possible, and long-term sustainability.

The system may reveal inconsistency, risk, uncertainty, or opportunity. It cannot replace the user’s ultimate Meaning, Identity, Goal, Challenge, or Decision.

### 5.2 Human State is dynamic and evidence-bound

Human State may include:

- capability;
- cognition and beliefs;
- psychological and emotional state;
- health;
- wealth;
- relationships;
- resources and attention;
- environment;
- strengths and constraints;
- behavior patterns;
- influence and creative expression;
- active goals and current life context.

No dimension becomes canonical merely because AI inferred it. A state claim must retain, as applicable:

```text
Claim
+ Supporting Evidence
+ Counter-evidence
+ Context and Applicability
+ Confidence or Uncertainty
+ Valid Time
+ Source and Authority
+ Unknowns and Contradictions
```

A number such as “product design 60%” is not meaningful without an explicit rubric, context, evidence, scale, and validity window.

### 5.3 Causal understanding remains hypothetical until validated

Personal Causal Graph edges must distinguish:

- Observation;
- Correlation;
- User Interpretation;
- Causal Hypothesis;
- Validated Conditional Pattern.

The graph cannot present correlation, AI explanation, or a single experience as causal truth. Competing explanations and failed validations must remain visible.

### 5.4 Transition probability is not destiny

State Transition Probability is a purpose-scoped decision Projection. It must retain conditions, assumptions, evidence coverage, uncertainty, alternatives, time window, and invalidation rules. It cannot define a person’s ceiling or create a future fact.

### 5.5 Personal Objective Function is constructed with the user

The Personal Objective Function Builder helps the user express and revise Meaning, Values, Goals, constraints, trade-offs, opportunity cost, and current-stage priorities. It does not mathematically optimize the person toward a system-selected life.

### 5.6 Four minimum units remain distinct

```text
Minimum action unit
= Reality Experiment / Action

Minimum evidence unit
= Evolution Evidence

Minimum system learning unit
= Governed Model Update

Minimum personal evolution unit
= Validated Adaptive Change
```

Identity Evidence is a high-impact subtype of Evolution Evidence. One completed task or challenge cannot automatically form Identity Change.

### 5.7 Five product functions do not become five executable Engines

The approved product functions are:

```text
Self
→ Meaning
→ Evolution
→ Feedback
→ Identity Update
→ New Self
```

Their formal interpretations are:

| Product function | Formal interpretation |
| --- | --- |
| Self Model | Governed entities, claims, and purpose-scoped Projection describing current accepted, candidate, conflicting, and unknown self-understanding |
| Meaning | User-owned Meaning and Value expression plus objective-function clarification |
| Evolution | Gap, Bottleneck, Leverage, Challenge, Strategy, and transition capabilities |
| Feedback | Reality comparison, reflection, learning, and causal analysis capabilities |
| Identity Update | High-impact user-governed identity evolution path |

They do not replace the existing analytical Engine set:

- Context Engine;
- Causal Engine;
- Decision Engine;
- Reality Feedback Engine;
- Learning Engine;
- Model Update Engine.

Meaning and Identity remain user-sovereignty domains. They must not be implemented as autonomous Engines that decide what matters or who the user is.

### 5.8 Evolution dimensions differ from state dimensions

The five product Evolution Dimensions are:

1. Capability Evolution;
2. Cognition Evolution;
3. Behavior Evolution;
4. Identity Evolution;
5. Influence Evolution.

Health, wealth, relationships, psychological state, resources, environment, and life stage are Human State inputs and outcomes. A state increase or decrease does not automatically imply evolution or regression.

### 5.9 Game state has no personal-truth authority

Level, rank, equipment, character, base, badge, crystal, XP, and world state may make accepted growth evidence visible. They cannot prove or modify real Capability, Meaning, Value, Identity, Life State, or human worth.

## 6. Formal authority artifacts

### 6.1 Product Paradigm Specification v1.0

**File:** `docs/RMP-Life-OS-Product-Paradigm-Specification-v1.0.md`

**Responsibility:** Establish the new category-level paradigm and the first principles of a Personal Evolution Intelligence System.

**Required content:**

- RMP manages human change rather than task volume;
- human growth as observable and governable state transition;
- Self-Model Correction as a core operation;
- Personal Objective Function construction;
- the distinction between current self, possible selves, and user-owned future direction;
- Personal Evolution Science as a computable, falsifiable, revisable product discipline;
- the role of reality evidence, agency, uncertainty, and longitudinal continuity;
- why AI, UI, gamification, and raw data are enabling layers rather than the product core.

### 6.2 Personal Evolution Theory v2.0

**File:** `docs/RMP-Life-OS-Personal-Evolution-Theory-v2.0.md`

**Responsibility:** Define what Personal Evolution means and the conditions under which the system may say that change occurred.

**Succession:** Formally succeed the frozen Personal Evolution Theory v1.0 while preserving its authority and safety invariants.

**Required content:**

- Evolution Ontology;
- Dynamic Human State Model;
- Transformation and Evolution Transition;
- Evolution Direction, Gap, Alignment, Bottleneck, and Leverage;
- Possibility Space and Future Self Direction;
- five driving variables: Meaning, Identity, Capability, Environment, Feedback History;
- five Evolution Dimensions;
- non-linear change and Phase Transition;
- Internal Alignment and multi-objective trade-offs;
- addition, deletion, replacement, correction, and synthesis as distinct transformation forms;
- Identity Ceiling as a hypothesis, not a diagnosis;
- Evolution Evidence and Identity Evidence;
- regression, reinforcement, transfer, persistence, and sustainability;
- explicit criteria for No Change, Unknown, Conflict, and Inconclusive.

### 6.3 Product Positioning Specification v2.0

**File:** `docs/RMP-Life-OS-Product-Positioning-Specification-v2.0.md`

**Responsibility:** Define the product category, user problem, promise, differentiation, strategic horizon, and moat.

**Succession:** Formally succeed Product Positioning Specification v1.0 without rewriting its historical record.

**Required content:**

- Personal Evolution Intelligence System / Personal Evolution OS category;
- explicit non-categories: task manager, habit tracker, generic AI assistant, game, diagnostic system, and autonomous life optimizer;
- core user problem: lack of a stable self-correction and longitudinal learning loop;
- six ultimate user questions;
- category promise and honest current-product boundary;
- Evolution Ontology, Evolution Model, governed data loop, and longitudinal intelligence as the strategic moat;
- AI as reasoning infrastructure rather than the moat itself;
- product success based on validated adaptive change, not engagement or task completion alone;
- future network value from privacy-governed growth knowledge, not social pressure.

### 6.4 Personal Evolution OS Product Architecture v3.0

**File:** `docs/RMP-Life-OS-Personal-Evolution-OS-Product-Architecture-v3.0.md`

**Responsibility:** Map paradigm and theory into product capabilities, boundaries, loops, and consumer experiences.

**Succession:** Formally succeed Personal Intelligence OS Product Architecture v2.0 and reconcile with Personal Evolution Intelligence Architecture v3.0 and Full Evolution Architecture v1.0.

**Required content:**

- six ultimate questions and their product capability owners;
- five product functions and four loops;
- Human Model × World Model × Feedback Loop;
- Personal Evolution Navigation and dynamic rerouting;
- Self, World, Interpretation, Prediction, Decision, Reality Experiment, Feedback, Learning, Capability, and Identity Evolution roles;
- Evolution State, Gap, Bottleneck, Challenge, Strategy, and Leverage responsibilities;
- Personal Evolution Graph as a derived product view;
- product data flow from reality input to the next context;
- one-page-one-question and “complexity in the background” experience principles;
- relationship to Earth Online, Character Growth, Life Blueprint, AI Evolution Brain, and Evolution Unlock;
- explicit current MVP and deferred scope.

### 6.5 Evolution Kernel Specification v3.0

**File:** `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v3.0.md`

**Responsibility:** Define the canonical semantic rules required to represent, evaluate, propose, govern, and version personal change without turning inference into fact.

**Succession:** Formally succeed Kernel Specification v2.0 while preserving existing Entity, CSE, Event, user-sovereignty, and Engine non-persistence invariants.

**Required content:**

- canonical Entity, governed Claim, Value Object, Candidate, Proposal, Projection, Command, and Event distinctions;
- Human State claims and legal Life State transition semantics;
- Evidence, counter-evidence, source, time, scope, uncertainty, and contradiction requirements;
- Evolution Evidence classification;
- Causal Hypothesis and conditional-pattern lifecycle;
- Prediction and State Transition Probability boundaries;
- Reality Feedback, Learning Candidate, and target-specific Model Update Proposal;
- Identity Update as an L3 user-governed path;
- Model Update → Event → rebuilt next Context requirement;
- six analytical Engines and orchestration boundaries;
- rejection, correction, defer, withdrawal, no-update, and no-change paths;
- safety rules for psychology, identity, causal attribution, and normative judgments.

### 6.6 Evolution Data and Intelligence Architecture v2.0

**File:** `docs/RMP-Life-OS-Evolution-Data-and-Intelligence-Architecture-v2.0.md`

**Responsibility:** Define the logical data, provenance, versioning, Projection, learning, privacy, and longitudinal-intelligence architecture.

**Required content:**

- immutable Entity Versions and effective/record time;
- Evolution Evidence and counter-evidence relationships;
- Experience, Meaningful Event, Memory Candidate, and accepted Memory distinctions;
- Personal Evolution Graph;
- Personal Causal Graph Projection with typed edges and validation maturity;
- Capability, Behavior, Cognition, Identity, and Influence history;
- longitudinal pattern detection and invalidation;
- model, prompt, policy, source, confidence, and request-fingerprint provenance;
- per-user isolation and purpose-scoped access;
- opt-in, de-identification, minimum cohort, bias review, and withdrawal requirements for aggregate learning;
- Evolution Knowledge Graph and Human Evolution Knowledge as derived, non-authoritative aggregate intelligence;
- no database vendor, remote-sync, or graph-database implementation commitment.

### 6.7 Evolution Content and Game Experience Principles v1.0

**File:** `docs/RMP-Life-OS-Evolution-Content-and-Game-Experience-Principles-v1.0.md`

**Responsibility:** Define how Personal Evolution concepts become understandable content and motivating product experience without becoming a competing truth system.

**Required content:**

- reflection and feedback content must separate event, interpretation, emotion, causal hypothesis, learning, and identity implication;
- product language cannot diagnose, shame, rank human worth, or force optimism;
- content must disclose uncertainty and give the user correction and rejection paths;
- Identity Evidence display and Future Self Continuity;
- game rewards as participation feedback and accepted-evidence presentation;
- character, rank, equipment, badge, base, and world semantics;
- prohibition on game values becoming Capability or Identity authority;
- content traceability to accepted versions or clearly labelled candidates;
- one screen answers one core question;
- content and gameplay remain 5% of the portfolio and cannot drive semantic shortcuts.

### 6.8 Product Authority Index

**File:** `docs/RMP-Life-OS-Product-Authority-Index.md`

**Responsibility:** Provide the single readable succession and conflict-resolution index for product authorities.

It must list for every authority:

- title and version;
- status;
- authority type;
- predecessor and successor;
- upstream and downstream consumers;
- implementation authority;
- protected invariants;
- applicable acceptance test and Freeze Record.

The index does not replace `MilestoneDashboard.md`. The Dashboard decides what may execute; the Authority Index decides what approved product meaning an authorized task must inherit.

### 6.9 Paradigm Alignment Standard

**File:** `docs/RMP-Paradigm-Alignment-Standard.md`

**Responsibility:** Make the paradigm operational in future planning and architecture review.

Every new Phase, Milestone, module, or material product-scope change must answer:

1. What human state change is this intended to support?
2. Which of the six ultimate questions does it answer?
3. What Evolution Gap, Bottleneck, Leverage, or causal hypothesis is involved?
4. What real-world evidence could validate or falsify the hypothesis?
5. How does Feedback become a governed Model Update or No-update?
6. How does the next cycle actually read the accepted new version?
7. How are Meaning, Identity, Challenge, and final Decision kept under user sovereignty?
8. Which `55/20/10/10/5` category owns the work?
9. Does the change create a competing hierarchy, second source of truth, second product entry, or direct AI/UI persistence path?
10. If the change is content or gamification, which accepted evidence does it present and what can it never claim?

## 7. Source-content allocation

The supplied source’s 29 sections will be retained by concept, not by repetition.

| Source theme | Primary authority |
| --- | --- |
| Ultimate definition, why RMP exists, state transition, personal objective function, Personal Evolution Science | Product Paradigm |
| Human State, Possibility Space, Evolution Dynamics, five variables, five dimensions, Phase Transition, Bottleneck, Leverage, Internal Alignment, Synthesis, Identity Evidence | Personal Evolution Theory |
| Product category, non-categories, user problem, strategic moat, AI boundary, network effect | Product Positioning |
| Six questions, five functions, four loops, navigation, Human + World + Feedback, product capability system | Product Architecture |
| Claims, evidence, causal hypotheses, feedback, model correction, identity governance, transition rules | Kernel Specification |
| Longitudinal Intelligence, Evolution Memory, Personal Evolution Graph, Causal Graph, data flywheel, aggregate learning | Data and Intelligence Architecture |
| Reflection Intelligence, growth content, visible evidence, Future Self Continuity, character and game semantics | Content and Game Experience Principles |

Cross-cutting concepts may be referenced from multiple documents, but only one document owns each definition.

## 8. Runtime meaning and data flow

The suite must converge on one governed Personal Evolution loop:

```text
Reality Input
→ Observation / Outcome / Evidence Candidate
→ Validation and Authority Check
→ Accepted Reality Record
→ Version-locked Self / World / Meaning Context
→ Interpretation and Competing Causal Hypotheses
→ Prediction and User-owned Decision
→ Growth Challenge / Reality Experiment Candidate
→ User Commitment
→ Action
→ Outcome
→ Reality Feedback Proposal
→ Reflection and Learning Candidate
→ Target-specific Model Update Proposal or No-update
→ Human Governance
→ CSE Commit
→ Entity Version + Event + Audit
→ Rebuilt Next Context
→ Changed Next Understanding / Prediction / Action
→ Later Transfer and Persistence Validation
```

The loop is not closed merely because an action is completed, a reward is granted, a diary entry is stored, or a feedback form is submitted.

## 9. Governance integration

After the suite is written and accepted, the implementation plan may propose tightly scoped updates to:

- `docs/MilestoneDashboard.md`;
- `docs/RMP-Module-Development-Standard.md`;
- `docs/FreezePolicy.md`;
- `docs/RMP-Roadmap.md`;
- `docs/CHANGELOG.md`;
- applicable Task Package templates;
- architecture acceptance tests.

The intended governance order is:

```text
Milestone Dashboard
→ Product Authority Index
→ Paradigm Alignment
→ MDS
→ Authorized Task Package
→ Knowledge Library
→ Contract
→ Engine / Runtime
→ Tests
→ Architecture Review
→ Freeze
```

No documentation change may silently change the Dashboard’s Allowed Next Step.

## 10. Review and publication lifecycle

The specification family will be treated as one atomic authority suite:

```text
Candidate Specifications
→ Cross-document Consistency Review
→ Architecture Acceptance Test
→ User Review and Explicit Confirmation
→ Suite Freeze Record
→ Authority Index Activation
```

The implementation plan should create:

- one suite-wide architecture review record;
- one suite-wide Freeze Record listing every frozen document and its exact baseline;
- one acceptance test suite protecting succession, boundaries, portfolio allocation, semantic invariants, and the unchanged Dashboard gate.

Individual specifications still carry their own status and succession declarations. The suite review cannot be used to hide a failed or unresolved document-specific issue.

## 11. Verification requirements

Acceptance tests must protect at least:

1. all nine authority artifacts exist and declare the correct status and implementation boundary;
2. successor documents preserve named historical predecessors;
3. the `55/20/10/10/5` portfolio rule is explicit;
4. the six ultimate questions are covered;
5. five product functions remain distinct from six analytical Engines;
6. Dynamic Human State claims require evidence, context, uncertainty, source, and time semantics;
7. Personal Causal Graph edges distinguish observation, correlation, interpretation, hypothesis, and validated conditional pattern;
8. State Transition Probability is a Projection, not fate or fact;
9. better-state direction remains user-governed;
10. Identity Evidence cannot automatically produce Identity Change;
11. a loop requires Feedback → governed Model Update or No-update → next Context;
12. game values cannot define Capability, Identity, Meaning, Life State, or human worth;
13. Product Authority Index does not replace the Dashboard;
14. Dashboard still allows only `EF0-A2 Application Contract only`;
15. M1–M6 remain Frozen and M7 remains locked;
16. existing applicable architecture and milestone regressions continue to pass.

Verification commands and exact test files will be defined in the implementation plan after this design receives written user review.

## 12. Failure and conflict handling

### 12.1 Source claim conflicts with frozen safety invariants

Preserve the user’s product intent while normalizing the claim into Candidate, Hypothesis, Projection, or user-governed semantics. Do not weaken user sovereignty, fact/inference separation, CSE authority, or evidence requirements.

### 12.2 Two successor documents define the same term differently

Stop the suite freeze. Assign one definition owner in the Product Authority Index and replace other definitions with references.

### 12.3 A strategic statement implies current implementation

Label current, MVP, deferred, and long-term scopes separately. A future product promise cannot be used as implementation evidence.

### 12.4 Portfolio allocation is materially skewed

The relevant Phase or Milestone must document the deviation, cause, duration, and correction path. Game and UI output cannot be relabelled as theory or Kernel work.

### 12.5 Aggregate intelligence risks privacy or overgeneralization

Keep learning per-user by default. Cross-user learning requires explicit authorization, de-identification, minimum cohort rules, bias and representativeness review, withdrawal semantics, and separation from canonical personal truth.

## 13. Out of scope

This design does not authorize:

- implementation of Human State Model Runtime;
- new Kernel Entity, Engine, Coordinator, or Projection code;
- Personal Causal Graph storage;
- State Transition Probability algorithms;
- Evolution Knowledge Graph infrastructure;
- cross-user model training;
- database, graph database, vector database, or remote-sync selection;
- AI Provider, prompt, or autonomous Agent implementation;
- SwiftUI feature development;
- game-system expansion;
- M1–M6 Frozen changes;
- M7 activation;
- a change to the current EF0-A2 file allowlist.

## 14. Design acceptance criteria

This design is successful when the subsequent specification suite:

1. retains every core idea from the supplied framework without preserving redundant argumentation;
2. gives every concept one clear authority owner;
3. makes Personal Evolution Theory the dominant product investment;
4. preserves existing Kernel and human-governance invariants;
5. turns the `55/20/10/10/5` allocation into an auditable development rule;
6. distinguishes product doctrine from implementation completion;
7. prevents future modules from bypassing the paradigm, Dashboard, MDS, PlanningCoordinator, or CSE;
8. remains testable through document and architecture acceptance tests;
9. preserves all historical frozen documents;
10. leaves the current delivery gate unchanged.

## 15. Approved design decisions

The user explicitly approved:

1. treating Self, Meaning, Evolution, Feedback, and Identity Update as product functions rather than five executable Engines;
2. using formal successor versions and preserving frozen history;
3. applying `55/20/10/10/5` as portfolio-level governance rather than document word count;
4. adopting the shared semantic invariants in this design;
5. integrating future development through Paradigm Alignment, MDS, Task Packages, reviews, and acceptance tests;
6. using the nine-artifact authority suite defined above.

The next required step after written review of this design is to create a detailed implementation plan. No specification-suite implementation begins from this design alone.
