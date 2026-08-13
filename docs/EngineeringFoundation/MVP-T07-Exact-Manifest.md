# MVP-T07 Exact 34-Path Candidate Manifest

Status: **FROZEN FOR CONSTRUCTION AUTHORIZATION REVIEW**

No path outside the four lists below is authorized for MVP-T07 construction.
Operation labels are proposed and must be confirmed against the clean admitted
parent before the first write. A path-state mismatch fails closed.

## Contract and Runtime — exactly 16 paths

1. `mylifeos/mylifeos/Application/Governance/GovernanceAuditContract.swift` — ADD; typed nine-event contract, actor, version, reason, outcome and redacted metadata.
2. `mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift` — ADD; sole validation, redaction and append orchestration boundary.
3. `mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift` — ADD; inject one audit Runtime without introducing a product entry.
4. `mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift` — ADD; append-only local adapter and read-only recovery query.
5. `mylifeos/mylifeos/Application/AI/ApplicationAICapability.swift` — MODIFY; Gate 1 Exception candidate for AI outcome metadata only; no Prompt/provider/output capture.
6. `mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift` — MODIFY; intent received and authorization outcome.
7. `mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift` — MODIFY; accepted/rejected/failed/cancelled coordination outcome.
8. `mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift` — MODIFY; Candidate and Human Decision intent metadata; no UI authority transfer.
9. `mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift` — MODIFY; one lifecycle-owned audit dependency.
10. `mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift` — MODIFY; Gate 3 Exception candidate for admitted legacy command rejection/outcome only.
11. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift` — MODIFY; Gate 2 Exception candidate for commit, failure, recovery and deletion disposition.
12. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift` — MODIFY; recovery/bootstrap result metadata.
13. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift` — MODIFY; migration and recovery classification metadata.
14. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift` — MODIFY; append-only audit persistence record.
15. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataSchema.swift` — MODIFY; schema membership only; no existing record semantic change.
16. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift` — MODIFY; deterministic audit record encoding and redaction parity.

The four new files do not exist at governance opening. The twelve modifications
are exact integration ceilings, not permission to change unrelated semantics.
Files 5 and 10 require explicit Frozen Exception confirmation during admission;
files 11–16 require Gate 2 Frozen Exception confirmation. If equivalently strong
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

## Count and rollback

```text
Contract / Runtime             16
Tests                           9
Governance / acceptance         7
Validation Authority Exception  2
Total                          34
```

Rollback is a separately authorized revert of the single MVP-T07 Candidate.
Because the audit store is append-only, rollback may preserve audit bytes as
read-only evidence; it must not delete user data or silently erase audit
history. Any required schema migration or destructive rollback must be decided
separately before construction.
