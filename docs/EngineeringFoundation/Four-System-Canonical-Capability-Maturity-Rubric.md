# Relay Four-System Component Capability and Three-Layer Integrity Rubric

Status: **HUMAN AUTHORIZED / THREE LAYERS / 100-POINT INTEGRITY**

## Identity and scope

- Repository path: `docs/EngineeringFoundation/Four-System-Canonical-Capability-Maturity-Rubric.md`
- Generation authority: Four-System Canonical Rubric Human Authority, 2026-08-21.
- Fixed governance Parent: `7db0113da212bbbb17607fb4342ee94595b863a8`.
- Layer 1 scores Security, Audit, Evaluation and Recovery only inside `rmp-ai-relay`.
- Layer 2 scores the SwiftUI product, planning chain, necessary UI/Core, Exact 80 and client↔Relay integration.
- Layer 3 scores Hosted CI, deployment, Secret/Provider, Exact 80 and release operations.
- No layer may be named or used as a substitute for another layer.

## 100-point integrity

A layer can score 100 only when all required capabilities have formal Evidence, all mandatory tests pass, known and unattributed failures are zero, P0/P1 gaps are zero, critical `NOT EXECUTED` items are zero, Human declarations substitute for no machine evidence, scope and title match, and every source is frozen and reproducible. A failure outside Layer 1 may avoid a Layer 1 deduction only when its test path and non-overlap are recorded and the failure is charged to Layer 2.

Final byte size, line count and SHA-256 are bound by the corrected Candidate Tree and reported with the Candidate identity. A file cannot contain its own ordinary SHA-256 without a self-reference cycle.

## Layer 1 status calculation — Relay Four-System Component Capability

Each check is worth exactly five points.

- `PASS`: 5/5, supported by identified immutable evidence.
- `PARTIAL`: only completed named subchecks score; no subjective interpolation.
- `FAIL`: 0/5.
- `NOT EXECUTED`: 0/5.
- `NOT APPLICABLE`: requires a written authority basis and renormalization across the remaining checks; it never grants points automatically.

Within one system, a single evidence artifact may support multiple distinct propositions, but one proposition cannot be counted twice. Missing, dangling, SHA-mismatched or non-authoritative evidence scores zero.

## Axis A — Capability Maturity

### A1 Authority, Contract and boundary definition — 15

| Check | Points | Canonical proposition |
|---|---:|---|
| A1.1 | 5 | A single, strict authority and public Contract identity exist. |
| A1.2 | 5 | System boundaries, ordering and forbidden bypasses are explicit. |
| A1.3 | 5 | Unknown, malformed or unauthorized conditions are defined to fail closed without sensitive disclosure. |

### A2 Runtime implementation and Fail-Closed execution — 25

| Check | Points | Canonical proposition |
|---|---:|---|
| A2.1 | 5 | The production entry invokes the intended authority. |
| A2.2 | 5 | Normal success/allow behavior is implemented without a second authority. |
| A2.3 | 5 | Denial/failure behavior is implemented before forbidden side effects. |
| A2.4 | 5 | Repository, transaction and dependency failures fail closed. |
| A2.5 | 5 | Persistent replay and state lifecycle reach a bounded deterministic terminal result. |

### A3 Automated tests, negative matrix and regression proof — 25

| Check | Points | Canonical proposition |
|---|---:|---|
| A3.1 | 5 | Contract/type/schema positive and negative tests pass. |
| A3.2 | 5 | Focused unit tests pass. |
| A3.3 | 5 | Runtime integration and ordering tests pass. |
| A3.4 | 5 | Database, concurrency, replay or persistence tests applicable to the system pass. |
| A3.5 | 5 | Full regression, clean replay and no-skip/todo/only evidence pass. |

### A4 Cross-system causation, Evidence and zero side effects — 20

| Check | Points | Canonical proposition |
|---|---:|---|
| A4.1 | 5 | Security or runtime event starts one structured correlation chain. |
| A4.2 | 5 | Audit, Observability and Evaluation preserve parent/causation and classification identity. |
| A4.3 | 5 | Recovery is bounded and preserves the required `STATE_UNCHANGED` or equivalent result. |
| A4.4 | 5 | Forbidden Provider, duplicate consumption, remote mutation, sensitive Evidence and unexpected Domain writes remain zero. |

### A5 Reproducibility, identity freeze, rollback and governance — 15

| Check | Points | Canonical proposition |
|---|---:|---|
| A5.1 | 5 | Candidate, Tree, Parent, Exact path and artifact identities are immutable and verified. |
| A5.2 | 5 | Clean replay and deterministic artifact/test-result generation pass. |
| A5.3 | 5 | Human authority, rollback boundary, retained prohibitions and zero protected drift are recorded. |

## Capability 95 gate

A system reaches Capability 95 only when all of the following hold:

1. total score is at least 95;
2. A2 is at least 23/25;
3. A3 is at least 23/25;
4. A4 is at least 19/20;
5. no open P0/P1 Capability gap exists;
6. no critical check substitutes a Human declaration for machine evidence.

Joint Capability 95 additionally requires all four systems at 95 or above, the joint causation chain PASS and critical fail-closed negative validation PASS.

## Layer 2 — Phase 0–0.5 Product Integration Maturity

Layer 2 uses six dimensions, each with ten binary ten-point checks: Security Integration, Audit Integration, Evaluation Integration, Recovery Integration, Necessary UI/Core Completion and End-to-End Integration. Its canonical calculation is recorded in `Phase-0-0.5-Product-Integration-Maturity-Assessment.md`.

## Layer 3 — independent Release Readiness

Each category contains four five-point checks. `NOT EXECUTED` scores zero.

| Category | Checks | Maximum |
|---|---|---:|
| B1 Hosted GitHub CI | workflow execution, protected result, artifact publication, repeatability | 20 |
| B2 Zero-Secret Staging | deployment, health validation, recovery validation, retained cleanup evidence | 20 |
| B3 Non-production Secret and real Provider | Secret admission, Provider success, Provider negative paths, redacted operational evidence | 20 |
| B4 Exact 80 client migration | authorized Exact 80, client cutover, end-to-end test, artifact identity | 20 |
| B5 Release Operations and Human admission | operations runbook exercise, Kill Switch exercise, release rollback/incident drill, Human release decision | 20 |

Capability PASS does not authorize Closed Beta, Production, Final Freeze or M7 when Release Readiness remains below its separately approved gate.
