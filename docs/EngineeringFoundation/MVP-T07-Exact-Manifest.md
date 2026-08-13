# MVP-T07 Exact 57-Path Candidate Manifest

Status: **CONSTRUCTION AUTHORIZED — CONTRACT AUTHORITY RECONCILED**

No path outside the lists below is authorized for MVP-T07 construction.
Operation labels are proposed and must be confirmed against the clean admitted
parent before the first write. A path-state mismatch fails closed.

## Contract and Runtime — exactly 22 paths

1. `src/core/governance-audit-contract/types.ts` — ADD; sole semantic authority for fields, event types, actors, statuses and versions.
2. `src/core/governance-audit-contract/schema.json` — ADD; closed JSON Schema authority with unknown-field rejection.
3. `src/core/governance-audit-contract/validate.ts` — ADD; strict TypeScript authority validator and Human/AI/version rules.
4. `src/core/governance-audit-contract/fixtures/v1.json` — ADD; shared TypeScript/Schema/Swift parity fixture.
5. `mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift` — ADD; Swift mirror only; no independent Contract semantics.
6. `mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift` — ADD; sole validation, redaction and append orchestration boundary.
7. `mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift` — ADD; inject one audit Runtime without introducing a product entry.
8. `mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift` — ADD; append-only local adapter and read-only recovery query, never Domain persistence.
9. `mylifeos/mylifeos/Application/AI/ApplicationAICapability.swift` — MODIFY; Gate 1 Exception candidate for AI outcome metadata only; no Prompt/provider/output capture.
10. `mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift` — MODIFY; intent received and authorization outcome.
11. `mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift` — MODIFY; accepted/rejected/failed/cancelled coordination outcome.
12. `mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift` — MODIFY; Candidate and Human Decision intent metadata; no UI authority transfer.
13. `mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift` — MODIFY; one lifecycle-owned audit dependency.
14. `mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift` — MODIFY; Gate 3 Exception candidate for admitted legacy command rejection/outcome only.
15. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift` — MODIFY; Gate 2 Exception candidate for commit, failure, recovery and deletion disposition.
16. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift` — MODIFY; recovery/bootstrap result metadata.
17. `mylifeos/mylifeos/Application/AI/ApplicationAIComposition.swift` — MODIFY; inject the sole Governance Audit recorder into the Gate 1 AI boundary.
18. `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift` — MODIFY; map structured AI result to an existing safe error surface.
19. `mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift` — MODIFY; map verification AI audit failure without applying a result.
20. `mylifeos/mylifeos/Views/BlueprintPageLayout.swift` — MODIFY; map planning and expedition AI audit failure without mutating product state.
21. `mylifeos/mylifeos/Views/SOPDetailView.swift` — MODIFY; map streaming audit failure without Store access or crash.
22. `mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift` — MODIFY; map expedition audit failure without persisting generated state.

The eight new Contract/Runtime files do not exist at governance opening. The
fourteen modifications are exact integration ceilings, not permission to change
unrelated semantics. Files 9 and 17–22 require the confirmed Gate 1 Audit Error
Propagation Exception; file 14 requires the confirmed Gate 3 Frozen Exception;
files 15–16 require the reduced Gate 2 Frozen Exception.
Planning SwiftData Records, Schema, Codec and Legacy Migration are explicitly
outside this Candidate: Audit is not a second Domain persistence authority and
requires no business schema migration. If equivalently strong
coverage needs any other Runtime path, construction must stop for Human review.

## Tests — exactly 9 paths

1. `tests/kernel/mvp-t07-audit-contract.acceptance.test.ts` — ADD; exact fields, event classes and unknown-field rejection.
2. `tests/kernel/mvp-t07-audit-redaction.acceptance.test.ts` — ADD; Prompt, AI output, secrets and free-form payload prohibition.
3. `tests/kernel/mvp-t07-audit-append-only.acceptance.test.ts` — ADD; ordering, immutability, duplicate ID and version continuity.
4. `tests/kernel/mvp-t07-audit-application-entry.integration.test.ts` — ADD; intent and command lifecycle.
5. `tests/kernel/mvp-t07-audit-ai-boundary.integration.test.ts` — ADD; AI success/failure/cancellation without raw content.
6. `tests/kernel/mvp-t07-audit-persistence.integration.test.ts` — ADD; Version Commit and persistence failure.
7. `tests/kernel/mvp-t07-audit-recovery-deletion.integration.test.ts` — ADD; recovery and content-free deletion evidence.
8. `tests/kernel/mvp-t07-audit-frozen-regression.acceptance.test.ts` — ADD; Gate 1–3 Exception ceilings and M1–M6 protection.
9. `tests/kernel/mvp-t07-audit-runtime.integration.test.ts` — ADD; all nine events through the sole Runtime and failure isolation.

No tenth MVP-T07 test path is permitted.

## Governance and acceptance evidence — exactly 7 paths

1. `docs/EngineeringFoundation/MVP-T07-Task-Package.md` — MODIFY from governance-opened definition to final evidence only where necessary.
2. `docs/EngineeringFoundation/MVP-T07-Exact-Manifest.md` — MODIFY only to bind final modes/blobs without changing path membership.
3. `docs/EngineeringFoundation/MVP-T07-Construction-Authorization-Request.md` — ADD; one construction and result-acceptance ceiling.
4. `docs/EngineeringFoundation/MVP-T07-Audit-Authority-and-Privacy-Matrix.md` — ADD; source, owner, redaction, retention and query authority.
5. `docs/EngineeringFoundation/MVP-T07-Validation-Plan.md` — ADD; tests, profiles, Build, replay and anti-hiding.
6. `docs/EngineeringFoundation/MVP-T07-Architecture-Review.md` — ADD; boundary and Frozen review.
7. `docs/EngineeringFoundation/MVP-T07-Completion-and-Local-Acceptance-Report.md` — ADD; completion, six-part acceptance, Gate 4 pre-review and one Result request.

The governance-opening authorization and completion report are not Candidate
construction paths and must remain unchanged during MVP-T07 implementation.

## Validation Authority Exception — exactly 2 paths

1. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json` — MODIFY only to add the exact nine tests to the canonical universe.
2. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts` — MODIFY only to assert the new identity and exact nine-file delta.

These two paths may not alter P0–P3 selectors, execution logic, filters, timeout
or accepted result classification.

## P1 Swift Harness Dependency Exception — exactly 3 paths

1. `scripts/run-planning-swiftdata-repository-swiftc.sh` — MODIFY only to compile the four approved Governance Audit Swift sources required by the Repository integration harness.
2. `scripts/run-planning-swiftdata-history-swiftc.sh` — MODIFY only to compile the same four Governance Audit Swift sources required by the History integration harness.
3. `scripts/run-planning-swiftdata-bootstrap-swiftc.sh` — MODIFY only to compile the same four Governance Audit Swift sources required by the Bootstrap integration harness.

These scripts may not change assertions, timeout values, compiler strictness,
fixtures, Runtime behavior or test selection.

## P1 Validation Authority Reconciliation — exactly 14 paths

### Harness and compile validation — exactly 4 paths

1. `scripts/run-planning-legacy-migration-swiftc.sh` — MODIFY only to compile the four approved Governance Audit Swift sources required by the Legacy Migration harness.
2. `scripts/run-planning-swiftdata-coordinator-composition-tests.sh` — MODIFY only to compile the same four sources required by the coordinator composition harness.
3. `tests/kernel/ef0-a3-application-boundary/swift-boundary.test.ts` — MODIFY only to compile the four approved sources before exercising the existing Application boundary assertions.
4. `tests/kernel/ef0-a4-b-runtime-coordination/runtime-coordination.test.ts` — MODIFY only to compile the four approved sources before exercising the existing Runtime Coordination assertions.

### Frozen and Gate authority tests — exactly 10 paths

1. `tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts` — MODIFY only to recognize the approved Gate 2 Audit Exception and current formal Gate state.
2. `tests/kernel/mvp-t06-frozen-regression.acceptance.test.ts` — MODIFY only to recognize the approved Gate 1 and Gate 2 Audit Exceptions.
3. `tests/kernel/planning-swiftdata-cutover-source-audit.test.ts` — MODIFY only to recognize the current Dashboard construction entry.
4. `tests/kernel/product-architecture-v2-authority-hygiene.acceptance.test.ts` — MODIFY only to preserve historical CBP authority while enforcing the current unique Dashboard entry.
5. `tests/kernel/ef0-a3-b-boundary-integration/integration-boundary.test.ts` — MODIFY only to recognize approved Audit integration paths while retaining all unaffected byte freezes.
6. `tests/kernel/ef0-a4-a-application-composition/composition-boundary.test.ts` — MODIFY only to recognize approved Audit integration paths while retaining all unaffected byte freezes.
7. `tests/kernel/phase-0-closure-governance-state-migration/governance-state-migration.acceptance.test.ts` — MODIFY only to recognize the current Gate 4 authorization and unique Dashboard entry.
8. `tests/kernel/phase-0-closure-ai-boundary/ai-boundary-closure.acceptance.test.ts` — MODIFY only to recognize the approved Gate 1 Audit Exception and current formal Gate state.
9. `tests/kernel/ef0-a4-b-runtime-coordination/boundary-validation.test.ts` — MODIFY only to recognize the approved Audit integration paths while retaining all unaffected byte freezes.
10. `tests/kernel/ef0-a4-b-runtime-coordination/freeze-closure.acceptance.test.ts` — MODIFY only to recognize the approved Runtime Coordination Audit Exception while retaining all unaffected byte freezes.

These paths may not alter timeouts, remove or weaken business assertions, hide
failures, change product Runtime, or reinterpret any unapproved Frozen byte.

## Count and rollback

```text
Contract / Runtime             22
Tests                           9
Governance / acceptance         7
Validation Authority Exception  2
P1 Swift Harness Exception      3
P1 Authority Reconciliation    14
Total                          57
```

Rollback is a separately authorized revert of the single MVP-T07 Candidate.
Because the audit store is append-only, rollback may preserve audit bytes as
read-only evidence; it must not delete user data or silently erase audit
history. Any required schema migration or destructive rollback must be decided
separately before construction.
